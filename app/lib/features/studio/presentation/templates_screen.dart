import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/components/word_list.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/domain/fill_fields.dart';
import 'package:tapish/features/studio/presentation/studio_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// How many of each kind a workspace holds.
const _most = 200;

/// TPL-01: the reply templates or the snippets.
class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key, this.snippets = false});

  final bool snippets;

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  final _search = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _restore(TextChanges changes) async {
    final s = Strings.of(context);
    setState(() => _busy = true);
    var text = s.startersRestored;
    try {
      await changes.restoreStarters();
    } on SyncFailure {
      text = s.notSaved;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    showTapishSnack(context, text);
  }

  Future<void> _copy(TextChanges changes, ReusableText text) => changes.add({
    'kind': text.isSnippet ? 'snippet' : 'reply',
    'name': Strings.of(context)
        .copyOf(text.name.characters.take(70).toString()),
    'body': text.body,
    if (!text.isSnippet) 'length': text.length.name,
    'tags': text.tags,
  });

  Future<void> _delete(TextChanges changes, ReusableText text) async {
    final s = Strings.of(context);
    await changes.remove(text.id);
    if (!mounted) return;
    showTapishSnack(
      context,
      s.textDeleted(text.name),
      action: s.undo,
      onAction: () => unawaited(changes.bringBack(text.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final all = ref.watch(textsProvider).value;
    final changes = ref.watch(textChangesProvider);
    final online = ref.watch(onlineProvider).value ?? true;
    final snippets = widget.snippets;
    final typed = _search.text.trim().toLowerCase();
    final mine = [
      for (final text in all ?? const <ReusableText>[])
        if (text.isSnippet == snippets) text,
    ];
    final shown = [
      for (final text in mine)
        if ('${text.name} ${text.body} ${text.tags.join(' ')}'
            .toLowerCase()
            .contains(typed))
          text,
    ];
    return SettingsPage(
      title: s.templates,
      text: s.templatesText,
      children: [
        TapishSegmented<bool>(
          options: {false: s.replyTemplates, true: s.panelSnippets},
          value: snippets,
          onChanged: (snippets) =>
              context.go(snippets ? Routes.snippets : Routes.templates),
        ),
        if (all == null)
          ListSkeleton(label: s.startLoading)
        else ...[
          if (mine.length >= _most)
            TapishBanner(title: s.textsFull(_most))
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: snippets ? s.newSnippet : s.newTemplate,
                icon: TapishIcons.plus,
                onPressed: changes == null
                    ? null
                    : () => context.go(
                        snippets ? Routes.newSnippet : Routes.newTemplate,
                      ),
              ),
            ),
          if (mine.length > 5)
            TapishField(
              label: s.searchTexts,
              hint: s.searchTexts,
              showLabel: false,
              icon: TapishIcons.search,
              controller: _search,
              onChanged: (_) => setState(() {}),
            ),
          if (mine.isEmpty)
            Text(
              snippets ? s.snippetsEmpty : s.noTemplates,
              style: TapishType.body.copyWith(color: c.ink2),
            )
          else if (shown.isEmpty)
            Text(
              s.nothingMatches(_search.text.trim()),
              style: TapishType.body.copyWith(color: c.ink2),
            ),
          Column(
            children: [
              for (final text in shown)
                Row(
                  children: [
                    Expanded(
                      child: MenuRow(
                        label: text.name,
                        icon: snippets
                            ? TapishIcons.bookmark
                            : TapishIcons.proposals,
                        detail: [
                          if (!snippets) text.length.word(s),
                          if (text.isStarter) s.starterWord,
                          ...text.tags,
                        ].join(' · '),
                        onPressed: () =>
                            context.go(Routes.reusableText(text.id)),
                      ),
                    ),
                    TapishIconButton(
                      icon: TapishIcons.copy,
                      label: s.duplicateItem(text.name),
                      onPressed: changes == null || mine.length >= _most
                          ? null
                          : () => _copy(changes, text),
                    ),
                    TapishIconButton(
                      icon: TapishIcons.trash,
                      label: s.removeItem(text.name),
                      onPressed: changes == null
                          ? null
                          : () => _delete(changes, text),
                    ),
                  ],
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s1,
            children: [
              TapishButton(
                label: s.restoreStarters,
                kind: ButtonKind.secondary,
                loading: _busy,
                loadingLabel: s.savingWord,
                onPressed: changes == null || !online || _busy
                    ? null
                    : () => _restore(changes),
              ),
              Text(
                s.restoreStartersText,
                style: TapishType.bodySm.copyWith(color: c.ink2),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// TPL-02 for reply templates, TPL-05 for snippets, with the field picker of
/// TPL-07.
class TextEditor extends ConsumerStatefulWidget {
  const TextEditor({super.key, this.id, this.snippet = false, this.body});

  /// Null for a new one.
  final String? id;
  final bool snippet;

  /// What a new one starts with.
  final String? body;

  @override
  ConsumerState<TextEditor> createState() => _TextEditorState();
}

class _TextEditorState extends ConsumerState<TextEditor> {
  final _name = TextEditingController();
  late final _body = TextEditingController(text: widget.body);
  DraftLength _length = DraftLength.short;
  List<String> _tags = const [];
  ReusableText? _held;
  bool _filled = false;
  bool _edited = false;
  bool _asked = false;

  bool get _isSnippet => _held?.isSnippet ?? widget.snippet;

  @override
  void dispose() {
    _name.dispose();
    _body.dispose();
    super.dispose();
  }

  void _fill(List<ReusableText> all) {
    if (_filled) return;
    _filled = true;
    final held = all.where((text) => text.id == widget.id).firstOrNull;
    if (held == null) return;
    _held = held;
    _name.text = held.name;
    _body.text = held.body;
    _length = held.length;
    _tags = held.tags;
  }

  void _touch() => setState(() => _edited = true);

  Future<void> _save(TextChanges changes) async {
    final s = Strings.of(context);
    setState(() => _asked = true);
    final name = _name.text.trim();
    final body = _body.text.trim();
    if (name.isEmpty || body.isEmpty) return;
    final router = GoRouter.of(context);
    final fields = {
      'name': name,
      'body': body,
      if (!_isSnippet) 'length': _length.name,
      'tags': _tags,
    };
    if (_held case final held?) {
      await changes.edit(held.id, fields);
    } else {
      await changes.add({'kind': _isSnippet ? 'snippet' : 'reply', ...fields});
    }
    if (!mounted) return;
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    showTapishSnack(context, s.saved);
    router.go(_isSnippet ? Routes.snippets : Routes.templates);
  }

  void _insert(String field) {
    final piece = '{{$field}}';
    final held = _body.selection;
    final (start, end) = held.isValid
        ? (held.start, held.end)
        : (_body.text.length, _body.text.length);
    _body.value = TextEditingValue(
      text: _body.text.replaceRange(start, end, piece),
      selection: TextSelection.collapsed(offset: start + piece.length),
    );
    _touch();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final all = ref.watch(textsProvider).value;
    final changes = ref.watch(textChangesProvider);
    final back = widget.snippet ? Routes.snippets : Routes.templates;
    if (all == null) {
      return SettingsPage(
        title: s.templates,
        backTo: back,
        backLabel: s.backToTemplates,
        children: [ListSkeleton(label: s.startLoading)],
      );
    }
    _fill(all);
    if (widget.id != null && _held == null) {
      return SettingsPage(
        title: s.templates,
        backTo: back,
        backLabel: s.backToTemplates,
        children: [Text(s.textGone, style: TapishType.body)],
      );
    }
    final names = {
      'my.name': s.fieldMyName,
      'my.business_name': s.fieldBusiness,
      'client.name': s.fieldClientName,
      'client.first_name': s.fieldClientFirst,
      'client.company': s.fieldClientCompany,
      'lead.title': s.fieldLeadTitle,
      'today': s.fieldToday,
    };
    return UnsavedForm(
      changed: _edited,
      child: SettingsPage(
        title: _held == null
            ? (_isSnippet ? s.newSnippet : s.newTemplate)
            : (_isSnippet ? s.editSnippet : s.editTemplate),
        backTo: _isSnippet ? Routes.snippets : Routes.templates,
        backLabel: s.backToTemplates,
        children: [
          TapishField(
            label: s.nameWord,
            controller: _name,
            error: _asked && _name.text.trim().isEmpty ? s.nameMissing : null,
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
            onChanged: (_) => _touch(),
          ),
          if (!_isSnippet)
            ChoiceField<DraftLength>(
              label: s.briefLength,
              value: _length,
              options: {
                for (final length in DraftLength.values) length: length.word(s),
              },
              onPicked: (length) {
                _length = length;
                _touch();
              },
            ),
          TapishField(
            label: s.textWord,
            controller: _body,
            lines: 10,
            help: s.blanksHelp,
            error: _asked && _body.text.trim().isEmpty
                ? (_isSnippet ? s.snippetNeedsText : s.templateNeedsText)
                : null,
            inputFormatters: [
              LengthLimitingTextInputFormatter(
                _isSnippet ? 2000 : Draft.longest,
              ),
            ],
            onChanged: (_) => _touch(),
          ),
          SettingsSection(
            title: s.addField,
            text: s.addFieldText,
            children: [
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  for (final field in Fields.all)
                    PickChip(
                      text: names[field]!,
                      adds: true,
                      spoken: s.addItem(names[field]!),
                      onPressed: () => _insert(field),
                    ),
                ],
              ),
            ],
          ),
          if (_isSnippet)
            WordList(
              title: s.tags,
              addLabel: s.addTag,
              words: _tags,
              most: 5,
              longest: 20,
              onChanged: (tags) {
                _tags = tags;
                _touch();
              },
            ),
          if (_held?.isStarter ?? false)
            Text(
              s.starterEdit,
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
          TapishButton(
            label: s.saveChanges,
            large: true,
            onPressed: changes == null ? null : () => _save(changes),
          ),
        ],
      ),
    );
  }
}
