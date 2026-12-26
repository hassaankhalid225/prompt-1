import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/components/word_list.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/arrivals/presentation/form_preview.dart';
import 'package:tapish/features/arrivals/presentation/forms_screen.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';
import 'package:uuid/uuid.dart';

/// The words of a form that the person writes, with their longest length.
const Map<String, int> _texts = {
  'heading': 120,
  'intro': 1000,
  'button': 40,
  'note': 200,
  'news': 200,
  'privacy': 500,
  'thanks_title': 120,
  'thanks': 600,
  'link': 500,
  'link_label': 40,
};

/// FORM-02. A draft is worked on; visitors see it after "Publish".
class FormEditor extends ConsumerStatefulWidget {
  const FormEditor(this.id, {super.key});

  final String id;

  @override
  ConsumerState<FormEditor> createState() => _FormEditorState();
}

class _FormEditorState extends ConsumerState<FormEditor> {
  final _name = TextEditingController();
  final Map<String, TextEditingController> _text = {
    for (final key in _texts.keys) key: TextEditingController(),
  };
  List<AskedField> _fields = [];
  List<String> _tags = [];
  List<String> _tell = [];
  bool _byEmail = false;
  bool _filled = false;
  bool _edited = false;
  bool _busy = false;
  bool _asked = false;

  /// The field whose settings are open.
  String? _open;

  @override
  void dispose() {
    _name.dispose();
    for (final text in _text.values) {
      text.dispose();
    }
    super.dispose();
  }

  void _fill(LeadForm form) {
    _filled = true;
    _name.text = form.name;
    for (final MapEntry(:key, :value) in _text.entries) {
      value.text = form.text(key);
    }
    _fields = form.fields;
    _tags = form.tags;
    _tell = form.tell;
    _byEmail = form.byEmail;
  }

  void _touch([VoidCallback? change]) => setState(() {
    change?.call();
    _edited = true;
  });

  void _set(AskedField field) => _touch(() {
    _fields = [
      for (final held in _fields)
        if (held.id == field.id) field else held,
    ];
  });

  void _move(int from, int by) => _touch(() {
    final all = [..._fields];
    all.insert(from + by, all.removeAt(from));
    _fields = all;
  });

  static final _address = RegExp(
    r'^https?://[^\s"<>]{3,500}$',
    caseSensitive: false,
  );

  String _of(String key) => _text[key]!.text.trim();

  /// What stands in the way of publishing, at each place.
  String? _wrong(Strings s, String key) {
    final text = _of(key);
    return switch (key) {
      'heading' ||
      'button' ||
      'thanks_title' => text.isEmpty ? s.cannotBeEmpty : null,
      'privacy' ||
      'link' => text.isNotEmpty && !_address.hasMatch(text) ? s.httpsBad : null,
      'link_label' =>
        text.isEmpty && _of('link').isNotEmpty ? s.cannotBeEmpty : null,
      _ => null,
    };
  }

  String? _wrongField(Strings s, AskedField field) => field.label.trim().isEmpty
      ? s.fieldNoName
      : field.kind == FieldKind.budget
      ? (field.ranges.length < 2 ? s.fieldTwoChoices : null)
      : field.kind.hasOptions && field.options.length < 2
      ? s.fieldTwoChoices
      : null;

  Json _draft(Strings s, Formats f) => {
    for (final key in _texts.keys)
      if (_of(key).isNotEmpty) key: _of(key),
    'fields': [
      for (final field in _fields)
        field.json((range, currency) => budgetRange(s, f, range, currency)),
    ],
  };

  Future<void> _save({required bool publish}) async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    if (publish) {
      final bad =
          _texts.keys.any((key) => _wrong(s, key) != null) ||
          _fields.any((field) => _wrongField(s, field) != null);
      setState(() {
        _asked = true;
        _open =
            _fields
                .where((field) => _wrongField(s, field) != null)
                .firstOrNull
                ?.id ??
            _open;
      });
      if (bad) {
        showTapishSnack(context, s.formFix);
        return;
      }
    }
    setState(() => _busy = true);
    final ways = ref.read(waysProvider.notifier);
    try {
      await ways.form(
        'save',
        id: widget.id,
        data: {
          'name': _name.text.trim(),
          'draft': _draft(s, f),
          'tags': _tags,
          'tell': _tell,
          'by_email': _byEmail,
        },
      );
      if (mounted) setState(() => _edited = false);
      if (publish) await ways.form('publish', id: widget.id);
      if (mounted) {
        showTapishSnack(context, publish ? s.formPublished : s.formDraftSaved);
      }
    } on SyncFailure catch (failure) {
      if (mounted) showTapishSnack(context, wayProblem(s, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _discard() async {
    if (!await tryWay(
      context,
      ref.read(waysProvider.notifier).form('discard', id: widget.id),
    )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _filled = false;
      _edited = false;
    });
  }

  Future<void> _copy() async {
    LeadForm? made;
    final done = await tryWay(
      context,
      ref
          .read(waysProvider.notifier)
          .form('copy', id: widget.id)
          .then((form) => made = form),
    );
    if (done && mounted) context.go(Routes.leadForm(made!.id));
  }

  Future<void> _delete() async {
    final s = Strings.of(context);
    final ways = ref.read(waysProvider.notifier);
    final messenger = Navigator.of(context, rootNavigator: true).context;
    final router = GoRouter.of(context);
    if (!await tryWay(context, ways.form('delete', id: widget.id))) return;
    if (!mounted) return;
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    showTapishSnack(
      context,
      s.formDeleted,
      action: s.undo,
      onAction: () => tryWay(messenger, ways.form('restore', id: widget.id)),
    );
    router.go(Routes.leadForms);
  }

  void _add(FieldKind kind) {
    final s = Strings.of(context);
    final currency = ref.read(myWorkspaceProvider).requireValue.currency;
    _touch(() {
      final id = const Uuid().v4().substring(0, 8);
      _fields = [
        ..._fields,
        AskedField(
          id: id,
          kind: kind,
          label: kind.once ? fieldKindWord(s, kind) : '',
          options: kind == FieldKind.timeline
              ? [s.timelineSoon, s.timelineMonth, s.timelineLater]
              : const [],
          currency: kind == FieldKind.budget ? currency : null,
        ),
      ];
      _open = id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final workspace = ref.watch(myWorkspaceProvider).value;
    return UnsavedForm(
      changed: _edited,
      child: WayPage(
        title: s.formEdit,
        backTo: Routes.leadForms,
        backLabel: s.formBack,
        maxWidth: 1040,
        builder: (ways) {
          final form = ways.forms.where((f) => f.id == widget.id).firstOrNull;
          if (form == null) return [Text(s.formGone)];
          if (!_filled) _fill(form);
          final address = formAddress(ref, form);
          final settings = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapishSpace.s4,
            children: [
              Text(
                [
                  formStateWord(s, form.state),
                  if (_edited)
                    s.formNotSaved
                  else if (form.changed)
                    s.formUnpublished,
                ].join(' · '),
                style: TapishType.body.copyWith(color: c.ink2),
              ),
              _line(s, _name, s.formName, 60),
              _questions(s),
              _words(s),
              _afterwards(s),
              if (form.published && address != null) _share(s, address),
              _telling(s, workspace?.manages ?? true),
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  if (form.changed)
                    TapishButton(
                      label: s.formDiscard,
                      kind: ButtonKind.ghost,
                      onPressed: _discard,
                    ),
                  TapishButton(
                    label: s.formCopy,
                    icon: TapishIcons.copy,
                    kind: ButtonKind.ghost,
                    onPressed: _edited ? null : _copy,
                  ),
                  TapishButton(
                    label: s.formDelete,
                    icon: TapishIcons.trash,
                    kind: ButtonKind.ghost,
                    onPressed: _delete,
                  ),
                ],
              ),
            ],
          );
          final look = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapishSpace.s3,
            children: [
              Text(
                s.formPreview,
                style: TapishType.headingSm.copyWith(color: c.ink),
              ),
              FormPreview(
                text: _of,
                fields: _fields,
                business: workspace?.name ?? '',
                ai: workspace?.aiHelp ?? true,
              ),
            ],
          );
          final buttons = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapishSpace.s2,
            children: [
              OnlineButton(
                label: s.formPublish,
                busy: _busy,
                onPressed: () => _save(publish: true),
              ),
              TapishButton(
                label: s.formSaveDraft,
                kind: ButtonKind.secondary,
                expand: true,
                onPressed: _busy || !_edited
                    ? null
                    : () => _save(publish: false),
              ),
            ],
          );
          return [
            LayoutBuilder(
              builder: (context, size) => size.maxWidth < 760
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: TapishSpace.s6,
                      children: [settings, look, buttons],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: TapishSpace.s8,
                      children: [
                        Expanded(child: settings),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: TapishSpace.s4,
                            children: [buttons, look],
                          ),
                        ),
                      ],
                    ),
            ),
          ];
        },
      ),
    );
  }

  Widget _line(
    Strings s,
    TextEditingController controller,
    String label,
    int most, {
    int lines = 1,
    String? help,
    String? error,
    TextInputType? keyboard,
  }) => TapishField(
    label: label,
    controller: controller,
    lines: lines,
    help: help,
    error: _asked ? error : null,
    keyboard: keyboard,
    inputFormatters: [LengthLimitingTextInputFormatter(most)],
    onChanged: (_) => _touch(),
  );

  Widget _written(
    Strings s,
    String key,
    String label, {
    int lines = 1,
    String? help,
  }) => _line(
    s,
    _text[key]!,
    label,
    _texts[key]!,
    lines: lines,
    help: help,
    error: _wrong(s, key),
    keyboard: key == 'privacy' || key == 'link' ? TextInputType.url : null,
  );

  Widget _questions(Strings s) {
    final free = [
      for (final kind in FieldKind.values)
        if (!kind.fixed &&
            (!kind.once || !_fields.any((field) => field.kind == kind)))
          kind,
    ];
    return SettingsSection(
      title: s.formFields,
      text: s.formFieldsText,
      children: [
        for (final (i, field) in _fields.indexed)
          _FieldCard(
            key: ValueKey(field.id),
            field: field,
            error: _asked ? _wrongField(s, field) : null,
            open: _open == field.id,
            onOpen: () =>
                setState(() => _open = _open == field.id ? null : field.id),
            onChanged: _set,
            onUp: i == 0 ? null : () => _move(i, -1),
            onDown: i == _fields.length - 1 ? null : () => _move(i, 1),
            onRemove: field.kind.fixed
                ? null
                : () => _touch(
                    () => _fields = [
                      for (final held in _fields)
                        if (held.id != field.id) held,
                    ],
                  ),
          ),
        if (_fields.length < 15)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(
              label: s.fieldAdd,
              icon: TapishIcons.plus,
              kind: ButtonKind.secondary,
              onPressed: () async {
                final kind = await showTapishDialog<FieldKind>(
                  context,
                  (_) => ChoiceDialog(
                    title: s.fieldAdd,
                    options: {
                      for (final kind in free) kind: fieldKindWord(s, kind),
                    },
                  ),
                );
                if (kind != null && mounted) _add(kind);
              },
            ),
          )
        else
          Text(s.fieldsFull),
      ],
    );
  }

  Widget _words(Strings s) => SettingsSection(
    title: s.formWords,
    children: [
      _written(s, 'heading', s.formHeading),
      _written(s, 'intro', s.formIntro, lines: 3),
      _written(s, 'button', s.formButton),
      _written(s, 'note', s.formNote, help: s.formNoteHelp),
      _written(s, 'privacy', s.formPrivacy, help: s.canBeEmpty),
      _written(s, 'news', s.formNews, help: s.formNewsHelp),
    ],
  );

  Widget _afterwards(Strings s) => SettingsSection(
    title: s.formAfter,
    children: [
      _written(s, 'thanks_title', s.formThanksTitle),
      _written(s, 'thanks', s.formThanksText, lines: 3),
      _written(s, 'link', s.formLinkTo, help: s.formLinkToHelp),
      if (_of('link').isNotEmpty) _written(s, 'link_label', s.formLinkLabel),
    ],
  );

  Widget _share(Strings s, String address) {
    final site = Uri.parse(address).origin;
    final key = Uri.parse(address).pathSegments.last;
    return SettingsSection(
      title: s.formShare,
      children: [
        CopyLine(label: s.formLink, text: address),
        CopyLine(
          label: s.formEmbed,
          text:
              '<script src="$site/public/embed.js" data-form="$key" '
              'async></script>',
        ),
        Text(
          s.formEmbedHelp,
          style: TapishType.bodySm.copyWith(color: context.colors.ink2),
        ),
      ],
    );
  }

  Widget _telling(Strings s, bool manages) {
    final people = ref.watch(teammatesProvider);
    return SettingsSection(
      title: s.formEntry,
      children: [
        for (final person in people)
          if (!person.paused)
            TapishCheck(
              label: s.formTell(person.name),
              value: _tell.contains(person.id),
              onChanged: (on) => _touch(
                () => _tell = [
                  for (final id in _tell)
                    if (id != person.id) id,
                  if (on) person.id,
                ],
              ),
            ),
        TapishCheck(
          kind: CheckKind.toggle,
          label: s.formByEmail,
          value: _byEmail,
          onChanged: (on) => _touch(() => _byEmail = on),
        ),
        WordList(
          title: s.formTags,
          addLabel: s.formTagAdd,
          words: _tags,
          longest: 30,
          most: 20,
          onChanged: (tags) => _touch(() => _tags = tags),
        ),
      ],
    );
  }
}

class _FieldCard extends StatefulWidget {
  const _FieldCard({
    required this.field,
    required this.error,
    required this.open,
    required this.onOpen,
    required this.onChanged,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
    super.key,
  });

  final AskedField field;
  final String? error;
  final bool open;
  final VoidCallback onOpen;
  final ValueChanged<AskedField> onChanged;
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final VoidCallback? onRemove;

  @override
  State<_FieldCard> createState() => _FieldCardState();
}

class _FieldCardState extends State<_FieldCard> {
  late final _label = TextEditingController(text: widget.field.label);
  late final _help = TextEditingController(text: widget.field.help);

  @override
  void dispose() {
    _label.dispose();
    _help.dispose();
    super.dispose();
  }

  Future<void> _addRange() async {
    final field = widget.field;
    final range = await showTapishDialog<BudgetRange>(
      context,
      (_) => _RangeDialog(field.currency!),
    );
    if (range != null) {
      widget.onChanged(field.copyWith(ranges: [...field.ranges, range]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final field = widget.field;
    final kind = fieldKindWord(s, field.kind);
    final name = field.label.isEmpty ? kind : field.label;
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          Row(
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: TapishType.body.copyWith(color: c.ink)),
                      if (name != kind || field.required)
                        Text(
                          [
                            if (name != kind) kind,
                            if (field.required) s.fieldRequired,
                          ].join(' · '),
                          style: TapishType.caption.copyWith(color: c.ink2),
                        ),
                      if (widget.error case final error?)
                        Text(
                          error,
                          style: TapishType.caption.copyWith(color: c.crimson),
                        ),
                    ],
                  ),
                ),
              ),
              TapishIconButton(
                icon: TapishIcons.chevronUp,
                label: s.moveUp(name),
                onPressed: widget.onUp,
              ),
              TapishIconButton(
                icon: TapishIcons.chevronDown,
                label: s.moveDown(name),
                onPressed: widget.onDown,
              ),
              TapishIconButton(
                icon: widget.open ? TapishIcons.close : TapishIcons.edit,
                label: widget.open ? s.close : s.editNamed(name),
                onPressed: widget.onOpen,
              ),
            ],
          ),
          if (widget.open) ...[
            TapishField(
              label: s.fieldLabel,
              controller: _label,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              onChanged: (text) =>
                  widget.onChanged(field.copyWith(label: text)),
            ),
            TapishField(
              label: s.fieldHelp,
              controller: _help,
              help: s.canBeEmpty,
              inputFormatters: [LengthLimitingTextInputFormatter(300)],
              onChanged: (text) => widget.onChanged(field.copyWith(help: text)),
            ),
            if (field.kind == FieldKind.budget) ...[
              ChoiceField<String>(
                label: s.currency,
                value: field.currency,
                options: CurrencyDialog.options(s),
                searchLabel: s.searchCurrencies,
                nothing: s.noCurrency,
                // An amount in another currency is another amount.
                onPicked: (code) => widget.onChanged(
                  field.copyWith(currency: code, ranges: const []),
                ),
              ),
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  for (final range in field.ranges)
                    PickChip(
                      text: budgetRange(s, f, range, field.currency!),
                      removes: true,
                      onPressed: () => widget.onChanged(
                        field.copyWith(
                          ranges: [
                            for (final held in field.ranges)
                              if (!identical(held, range)) held,
                          ],
                        ),
                      ),
                    ),
                  if (field.ranges.length < 20)
                    PickChip(
                      text: s.rangeAdd,
                      adds: true,
                      onPressed: _addRange,
                    ),
                ],
              ),
            ] else if (field.kind.hasOptions)
              WordList(
                title: s.fieldOptions,
                addLabel: s.fieldOptionAdd,
                words: field.options,
                longest: 100,
                most: 20,
                onChanged: (options) =>
                    widget.onChanged(field.copyWith(options: options)),
              ),
            if (!field.kind.fixed)
              TapishCheck(
                kind: CheckKind.toggle,
                label: s.fieldRequired,
                value: field.required,
                onChanged: (on) =>
                    widget.onChanged(field.copyWith(required: on)),
              ),
            if (widget.onRemove != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: s.fieldRemove,
                  icon: TapishIcons.trash,
                  kind: ButtonKind.ghost,
                  onPressed: widget.onRemove,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RangeDialog extends StatefulWidget {
  const _RangeDialog(this.currency);

  final String currency;

  @override
  State<_RangeDialog> createState() => _RangeDialogState();
}

class _RangeDialogState extends State<_RangeDialog> {
  final _from = TextEditingController();
  final _to = TextEditingController();
  bool _bad = false;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _done() {
    final f = Formats.of(context);
    int? amount(TextEditingController of) => of.text.trim().isEmpty
        ? null
        : f.parseMoney(of.text.trim(), widget.currency).minor;
    try {
      final range = BudgetRange(amount(_from), amount(_to));
      if (range.good) {
        Navigator.pop(context, range);
        return;
      }
    } on AmountProblem {
      // Said below.
    }
    setState(() => _bad = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.rangeAdd,
      text: s.rangeHelp(widget.currency),
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(label: s.rangeAdd, onPressed: _done),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          TapishField(
            label: s.rangeFrom,
            controller: _from,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          TapishField(
            label: s.rangeTo,
            controller: _to,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            error: _bad ? s.rangeBad : null,
          ),
        ],
      ),
    );
  }
}
