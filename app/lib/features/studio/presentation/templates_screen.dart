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

/// The kinds of reusable texts. The names are the ones of the database.
enum TextKind {
  reply(Routes.templates, Routes.newTemplate),
  snippet(Routes.snippets, Routes.newSnippet),
  email(Routes.emailTemplates, Routes.newEmailTemplate);

  const TextKind(this.path, this.newPath);

  final String path;
  final String newPath;

  static TextKind of(ReusableText text) => text.isSnippet
      ? snippet
      : text.isEmail
      ? email
      : reply;
}

/// TPL-01: the texts of one kind.
class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key, this.kind = TextKind.reply});

  final TextKind kind;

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
    'kind': TextKind.of(text).name,
    if (text.isEmail) 'subject': text.subject,
    'name': Strings.of(context)
        .copyOf(text.name.characters.take(70).toString()),
    'body': text.body,
    if (TextKind.of(text) == TextKind.reply) 'length': text.length.name,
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
    final kind = widget.kind;
    final typed = _search.text.trim().toLowerCase();
    final mine = [
      for (final text in all ?? const <ReusableText>[])
        if (TextKind.of(text) == kind) text,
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
        TapishSegmented<TextKind>(
          options: {
            TextKind.reply: s.replyTemplates,
            TextKind.snippet: s.panelSnippets,
            TextKind.email: s.emailTemplates,
          },
          value: kind,
          onChanged: (kind) => context.go(kind.path),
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
                label: switch (kind) {
                  TextKind.reply => s.newTemplate,
                  TextKind.snippet => s.newSnippet,
                  TextKind.email => s.newEmailTemplate,
                },
                icon: TapishIcons.plus,
                onPressed: changes == null
                    ? null
                    : () => context.go(kind.newPath),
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
            Text(switch (kind) {
              TextKind.reply => s.noTemplates,
              TextKind.snippet => s.snippetsEmpty,
              TextKind.email => s.noEmailTemplates,
            }, style: TapishType.body.copyWith(color: c.ink2))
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
                        icon: switch (kind) {
                          TextKind.reply => TapishIcons.proposals,
                          TextKind.snippet => TapishIcons.bookmark,
                          TextKind.email => TapishIcons.mail,
                        },
                        detail: [
                          if (kind == TextKind.reply) text.length.word(s),
                          if (kind == TextKind.email) text.subject,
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
  const TextEditor({super.key, this.id, this.kind = TextKind.reply, this.body});

  /// Null for a new one.
  final String? id;
  final TextKind kind;

  /// What a new one starts with.
  final String? body;

  @override
  ConsumerState<TextEditor> createState() => _TextEditorState();
}

class _TextEditorState extends ConsumerState<TextEditor> {
  final _name = TextEditingController();
  final _subject = TextEditingController();
  late final _body = TextEditingController(text: widget.body);
  DraftLength _length = DraftLength.short;
  List<String> _tags = const [];
  ReusableText? _held;
  bool _filled = false;
  bool _edited = false;
  bool _asked = false;

  TextKind get _kind => switch (_held) {
    final held? => TextKind.of(held),
    null => widget.kind,
  };
  bool get _isSnippet => _kind == TextKind.snippet;
  bool get _isEmail => _kind == TextKind.email;

  @override
  void dispose() {
    _name.dispose();
    _subject.dispose();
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
    _subject.text = held.subject;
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
    final subject = _subject.text.trim();
    if (name.isEmpty || body.isEmpty || (_isEmail && subject.isEmpty)) return;
    final router = GoRouter.of(context);
    final fields = {
      'name': name,
      'body': body,
      if (_kind == TextKind.reply) 'length': _length.name,
      if (_isEmail) 'subject': subject,
      'tags': _tags,
    };
    if (_held case final held?) {
      await changes.edit(held.id, fields);
    } else {
      await changes.add({'kind': _kind.name, ...fields});
    }
    if (!mounted) return;
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    showTapishSnack(context, s.saved);
    router.go(_kind.path);
  }

  void _insert(String field) {
    insertField(_body, field);
    _touch();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final all = ref.watch(textsProvider).value;
    final changes = ref.watch(textChangesProvider);
    final back = widget.kind.path;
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
            ? switch (_kind) {
                TextKind.reply => s.newTemplate,
                TextKind.snippet => s.newSnippet,
                TextKind.email => s.newEmailTemplate,
              }
            : switch (_kind) {
                TextKind.reply => s.editTemplate,
                TextKind.snippet => s.editSnippet,
                TextKind.email => s.editEmailTemplate,
              },
        backTo: _kind.path,
        backLabel: s.backToTemplates,
        children: [
          TapishField(
            label: s.nameWord,
            controller: _name,
            error: _asked && _name.text.trim().isEmpty ? s.nameMissing : null,
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
            onChanged: (_) => _touch(),
          ),
          if (_isEmail)
            TapishField(
              label: s.mailSubject,
              controller: _subject,
              error: _asked && _subject.text.trim().isEmpty
                  ? s.errNoSubject
                  : null,
              inputFormatters: [
                FilteringTextInputFormatter.singleLineFormatter,
                LengthLimitingTextInputFormatter(200),
              ],
              onChanged: (_) => _touch(),
            ),
          if (_kind == TextKind.reply)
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
              FieldChips(
                fields: {
                  for (final field in Fields.all)
                    // The server fills the fields of an email, and it knows
                    // no words for a day.
                    if (!_isEmail || field != 'today') field: names[field]!,
                },
                onAdd: _insert,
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

/// Puts a field where the cursor is, or at the end.
void insertField(TextEditingController text, String field) {
  final piece = '{{$field}}';
  final held = text.selection;
  final (start, end) = held.isValid
      ? (held.start, held.end)
      : (text.text.length, text.text.length);
  text.value = TextEditingValue(
    text: text.text.replaceRange(start, end, piece),
    selection: TextSelection.collapsed(offset: start + piece.length),
  );
}

/// The fields that a text can use, to press.
class FieldChips extends StatelessWidget {
  const FieldChips({required this.fields, required this.onAdd, super.key});

  /// Their names by what stands in the text.
  final Map<String, String> fields;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: TapishSpace.s2,
    runSpacing: TapishSpace.s2,
    children: [
      for (final MapEntry(key: field, value: name) in fields.entries)
        PickChip(
          text: name,
          adds: true,
          spoken: Strings.of(context).addItem(name),
          onPressed: () => onAdd(field),
        ),
    ],
  );
}
