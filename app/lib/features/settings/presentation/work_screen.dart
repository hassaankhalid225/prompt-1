import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/web_address.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PROF-02 (years), PROF-06 and PROF-07: what a proposal can prove.
class WorkScreen extends ConsumerWidget {
  const WorkScreen({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref, Fact fact) async {
    final s = Strings.of(context);
    try {
      final undo = await ref
          .read(myWorkspaceProvider.notifier)
          .removeFact(fact);
      if (!context.mounted) return;
      showTapishSnack(
        context,
        s.textDeleted(_title(fact)),
        action: s.undo,
        onAction: () => unawaited(undo()),
      );
    } on SyncFailure {
      if (context.mounted) showTapishSnack(context, s.notSaved);
    }
  }

  static String _title(Fact fact) =>
      fact.fields['title'] as String? ?? fact.name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final workspace = ref.watch(myWorkspaceProvider).value;
    if (workspace == null) {
      return SettingsPage(
        title: s.workProof,
        backTo: Routes.profile,
        children: [ListSkeleton(label: s.startLoading)],
      );
    }
    Widget list(FactKind kind, String empty, String add) {
      final facts = workspace.all(kind);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (facts.isEmpty)
            Text(
              empty,
              style: TapishType.body.copyWith(color: context.colors.ink2),
            ),
          for (final fact in facts)
            Row(
              children: [
                Expanded(
                  child: MenuRow(
                    label: _title(fact),
                    detail: kind == FactKind.client
                        ? _permission(s, fact)
                        : fact.numbers
                              .map((n) => '${n.$1}: ${n.$2}')
                              .join(' · '),
                    onPressed: () =>
                        context.go(Routes.workEntry(kind.name, fact.id)),
                  ),
                ),
                TapishIconButton(
                  icon: TapishIcons.trash,
                  label: s.removeItem(_title(fact)),
                  onPressed: () => _delete(context, ref, fact),
                ),
              ],
            ),
          const SizedBox(height: TapishSpace.s2),
          if (facts.length < kind.most)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: add,
                icon: TapishIcons.plus,
                kind: ButtonKind.secondary,
                onPressed: () => context.go(Routes.workEntry(kind.name, 'new')),
              ),
            ),
        ],
      );
    }

    final years = workspace.fact(FactKind.experience)?.fields['years'];
    return SettingsPage(
      title: s.workProof,
      text: s.workProofText,
      backTo: Routes.profile,
      children: [
        SavingField(
          label: s.yearsField,
          initial: years == null ? '' : '$years',
          longest: 2,
          keyboard: TextInputType.number,
          check: (text) {
            final value = int.tryParse(text);
            return value == null || value < 0 || value > 60
                ? s.yearsWrong
                : null;
          },
          save: (text) => ref
              .read(myWorkspaceProvider.notifier)
              .setFact(
                FactKind.experience,
                text.isEmpty ? null : {'years': int.parse(text)},
              ),
        ),
        SettingsSection(
          title: s.pastResults,
          text: s.resultsText,
          children: [list(FactKind.result, s.resultsEmpty, s.addResult)],
        ),
        SettingsSection(
          title: s.clientsToName,
          text: s.clientsText,
          children: [list(FactKind.client, s.clientsEmpty, s.addClient)],
        ),
      ],
    );
  }
}

String _permission(Strings s, Fact fact) => switch (fact.fields['permission']) {
  'name' => s.mayName,
  'describe' when fact.words.isEmpty => s.clientNeedsText,
  'describe' => s.mayDescribe,
  _ => s.mayNot,
};

/// One past result or one client.
class WorkEntryScreen extends ConsumerStatefulWidget {
  const WorkEntryScreen({required this.kind, required this.id, super.key});

  final FactKind kind;

  /// "new" for one that is not there yet.
  final String id;

  @override
  ConsumerState<WorkEntryScreen> createState() => _WorkEntryScreenState();
}

class _WorkEntryScreenState extends ConsumerState<WorkEntryScreen> {
  late final Fact? _held = ref
      .read(myWorkspaceProvider)
      .value
      ?.facts
      .where((fact) => fact.id == widget.id)
      .firstOrNull;
  TextEditingController _field(String name) =>
      TextEditingController(text: '${_held?.fields[name] ?? ''}');
  late final TextEditingController _title = _field(
    _isClient ? 'name' : 'title',
  );
  late final TextEditingController _text = _field(
    _isClient ? 'description' : 'text',
  );
  late final TextEditingController _year = _field('year');
  late final TextEditingController _link = _field('url');
  late final List<(TextEditingController, TextEditingController)> _numbers = [
    for (var i = 0; i < 3; i++)
      (
        TextEditingController(text: _held?.numbers.elementAtOrNull(i)?.$1),
        TextEditingController(text: _held?.numbers.elementAtOrNull(i)?.$2),
      ),
  ];
  late String _permission =
      _held?.fields['permission'] as String? ?? 'describe';
  bool _edited = false;
  bool _asked = false;
  bool _busy = false;

  bool get _isClient => widget.kind == FactKind.client;

  @override
  void dispose() {
    for (final field in [_title, _text, _year, _link]) {
      field.dispose();
    }
    for (final (label, value) in _numbers) {
      label.dispose();
      value.dispose();
    }
    super.dispose();
  }

  void _touch() => setState(() => _edited = true);

  bool get _yearWrong {
    final typed = _year.text.trim();
    final year = int.tryParse(typed);
    return typed.isNotEmpty &&
        (year == null || year < 1950 || year > DateTime.now().year);
  }

  bool get _linkWrong =>
      _link.text.trim().isNotEmpty && !WebAddress.isValid(_link.text.trim());

  Future<void> _save() async {
    setState(() => _asked = true);
    final title = _title.text.trim();
    if (title.isEmpty || (!_isClient && (_yearWrong || _linkWrong))) return;
    final text = _text.text.trim();
    final year = int.tryParse(_year.text.trim());
    final link = _link.text.trim();
    final fields = _isClient
        ? {'name': title, 'description': text, 'permission': _permission}
        : {
            'title': title,
            'text': text,
            'numbers': [
              for (final (label, value) in _numbers)
                if (label.text.trim().isNotEmpty &&
                    value.text.trim().isNotEmpty)
                  {'label': label.text.trim(), 'value': value.text.trim()},
            ],
            'year': ?year,
            if (link.isNotEmpty) 'url': link,
          };
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    final change = ref.read(myWorkspaceProvider.notifier);
    setState(() => _busy = true);
    try {
      if (_held case final held?) {
        await change.editFact(held, fields);
      } else {
        await change.addFact(widget.kind, fields);
      }
      if (!mounted) return;
      ref.read(unsavedProvider.notifier).set(unsaved: false);
      showTapishSnack(context, s.saved);
      router.go(Routes.profilePart('work'));
    } on SyncFailure {
      if (!mounted) return;
      setState(() => _busy = false);
      showTapishSnack(context, s.notSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    Widget field(
      String label,
      TextEditingController controller,
      int longest, {
      int lines = 1,
      String? error,
      String? help,
      TextInputType? keyboard,
    }) => TapishField(
      label: label,
      controller: controller,
      lines: lines,
      error: error,
      help: help,
      keyboard: keyboard,
      inputFormatters: [LengthLimitingTextInputFormatter(longest)],
      onChanged: (_) => _touch(),
    );
    final missing = _asked && _title.text.trim().isEmpty;
    return UnsavedForm(
      changed: _edited,
      child: SettingsPage(
        title: _isClient
            ? (_held == null ? s.addClient : s.editClient)
            : (_held == null ? s.addResult : s.editResult),
        text: _isClient ? s.clientsText : s.resultsText,
        backTo: Routes.profilePart('work'),
        backLabel: s.backToWork,
        children: [
          if (_isClient) ...[
            field(
              s.clientNameField,
              _title,
              80,
              error: missing ? s.nameMissing : null,
            ),
            field(s.clientDescribe, _text, 80, help: s.clientDescribeHelp),
            for (final (value, words) in [
              ('name', s.mayName),
              ('describe', s.mayDescribe),
              ('none', s.mayNot),
            ])
              TapishCheck(
                kind: CheckKind.radio,
                label: words,
                value: _permission == value,
                onChanged: (_) {
                  _permission = value;
                  _touch();
                },
              ),
            if (_permission == 'describe' && _text.text.trim().isEmpty)
              Text(
                s.clientNeedsText,
                style: TapishType.bodySm.copyWith(color: c.ink2),
              ),
          ] else ...[
            field(
              s.titleWord,
              _title,
              80,
              help: s.resultTitleHelp,
              error: missing ? s.titleMissing : null,
            ),
            field(s.whatYouDid, _text, 600, lines: 4),
            Text(
              s.resultNumbers,
              style: TapishType.label.copyWith(color: c.ink),
            ),
            for (final (i, (label, value)) in _numbers.indexed)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s2,
                children: [
                  Expanded(
                    flex: 3,
                    child: field(s.numberLabel(i + 1), label, 40),
                  ),
                  Expanded(
                    flex: 2,
                    child: field(s.numberValue(i + 1), value, 20),
                  ),
                ],
              ),
            field(
              s.yearOptional,
              _year,
              4,
              keyboard: TextInputType.number,
              error: _asked && _yearWrong
                  ? s.yearWrong('${DateTime.now().year}')
                  : null,
            ),
            field(
              s.linkOptional,
              _link,
              500,
              keyboard: TextInputType.url,
              error: _asked && _linkWrong ? s.linkInvalid : null,
            ),
          ],
          TapishButton(
            label: s.saveChanges,
            large: true,
            loading: _busy,
            loadingLabel: s.savingWord,
            onPressed: _busy ? null : _save,
          ),
        ],
      ),
    );
  }
}
