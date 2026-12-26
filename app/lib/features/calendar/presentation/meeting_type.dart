import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/calendar/presentation/booking_settings.dart';
import 'package:tapish/features/calendar/presentation/calendar_words.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';
import 'package:uuid/uuid.dart';

/// BOOK-02.
class MeetingTypeEditor extends ConsumerWidget {
  const MeetingTypeEditor({super.key, this.id});

  /// Null for a new one.
  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return BookingFrame(
      title: id == null ? s.addType : s.meetingTypes,
      builder: (setup, page, set) {
        final type = id == null
            ? MeetingType({...MeetingType.usual, 'id': const Uuid().v4()})
            : page.types.where((t) => t.id == id).firstOrNull;
        return [
          if (type == null)
            StateMessage(icon: TapishIcons.calendar, title: s.typeGone)
          else
            _Form(
              // A new one keeps its state while the page is read again.
              key: ValueKey(id ?? 'new'),
              page: page,
              type: type,
              isNew: id == null,
              set: set,
            ),
        ];
      },
    );
  }
}

class _Question {
  _Question(Json fields)
    : label = TextEditingController(text: fields['label'] as String? ?? ''),
      options = TextEditingController(
        text: (fields['options'] as List? ?? const []).join('\n'),
      ),
      kind =
          QuestionKind.values.asNameMap()[fields['kind']] ?? QuestionKind.short,
      required = fields['required'] == true;

  final TextEditingController label;
  final TextEditingController options;
  QuestionKind kind;
  bool required;

  List<String> get choices => [
    for (final line in options.text.split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];
  bool get good =>
      label.text.trim().isNotEmpty &&
      (kind != QuestionKind.choice ||
          (choices.length >= 2 && choices.length <= 20));
  Json toJson() => {
    'kind': kind.name,
    'label': label.text.trim(),
    'required': required,
    if (kind == QuestionKind.choice) 'options': choices,
  };
  void dispose() {
    label.dispose();
    options.dispose();
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({
    required this.page,
    required this.type,
    required this.isNew,
    required this.set,
    super.key,
  });

  final BookingPage page;
  final MeetingType type;
  final bool isNew;
  final Future<void> Function(Json fields) set;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final Json _before = widget.type.fields;
  late Json _now = {..._before};
  late final _name = TextEditingController(text: widget.type.name);
  late final _about = TextEditingController(text: '${_before['about']}');
  late final _where = TextEditingController(text: '${_before['where']}');
  late final _note = TextEditingController(text: '${_before['note']}');
  late final List<_Question> _questions = [
    for (final q in (_before['questions']! as List).cast<Json>()) _Question(q),
  ];
  bool _tried = false;
  bool _saving = false;
  bool _saved = false;
  String? _failed;

  MeetingPlace get _place => MeetingPlace.values.byName('${_now['place']}');

  @override
  void dispose() {
    for (final c in [_name, _about, _where, _note]) {
      c.dispose();
    }
    for (final q in _questions) {
      q.dispose();
    }
    super.dispose();
  }

  Json get _values => {
    ..._now,
    'name': _name.text.trim(),
    'about': _about.text.trim(),
    'where': switch (_place) {
      MeetingPlace.video || MeetingPlace.person => _where.text.trim(),
      _ => '',
    },
    'note': _note.text.trim(),
    'questions': [for (final q in _questions) q.toJson()],
  };

  /// The part of its address. It stays when the name changes, so links that
  /// were given away keep working.
  String _slug(String name) {
    if (!widget.isNew) return widget.type.slug;
    final taken = {for (final t in widget.page.types) t.slug, 'manage', ''};
    final base = slugOf(name);
    var slug = base.isEmpty ? 'meeting' : base;
    for (var n = 2; taken.contains(slug); n++) {
      slug = '${base.isEmpty ? 'meeting' : base}-$n';
    }
    return slug;
  }

  bool get _never =>
      (_now['notice']! as int) >= (_now['ahead']! as int) * 24 + 24;
  String? get _whereProblem => switch (_place) {
    MeetingPlace.video when !goodLink(_where.text.trim()) => Strings.of(
      context,
    ).httpsBad,
    MeetingPlace.person when _where.text.trim().isEmpty => Strings.of(
      context,
    ).typeAddressMissing,
    _ => null,
  };

  Future<void> _store(List<Json> types, {String? ifRefused}) async {
    final s = Strings.of(context);
    setState(() {
      _saving = true;
      _failed = null;
    });
    try {
      await widget.set({'types': types});
      if (!mounted) return;
      ref.read(unsavedProvider.notifier).set(unsaved: false);
      setState(() => _saved = true);
      context.go(Routes.bookingPage);
    } on ValueRefused {
      if (mounted) setState(() => _failed = ifRefused ?? s.somethingWrong);
    } on SyncFailure {
      if (mounted) setState(() => _failed = s.somethingWrong);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    final s = Strings.of(context);
    setState(() => _tried = true);
    final values = _values;
    if (values['name'] == '' ||
        _whereProblem != null ||
        _never ||
        _questions.any((q) => !q.good)) {
      return;
    }
    final made = {...values, 'slug': _slug('${values['name']}')};
    final others = widget.page.types.where((t) => t.id != widget.type.id);
    await _store(
      [
        for (final t in widget.page.types)
          if (t.id == widget.type.id) made else t.fields,
        if (widget.isNew) made,
      ],
      ifRefused: made['on'] == true && others.any((t) => t.on)
          ? s.typePlan
          : null,
    );
  }

  Future<void> _delete() async {
    final s = Strings.of(context);
    final now = DateTime.now();
    final coming = (ref.read(bookingsProvider).value ?? const <Booking>[])
        .where(
          (b) =>
              b.confirmed &&
              b.typeId == widget.type.id &&
              b.starts.isAfter(now),
        )
        .length;
    final sure = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: s.deleteTypeAsk,
        text: s.deleteTypeText(coming),
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
          TapishButton(
            label: s.deleteType,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await _store([
      for (final t in widget.page.types)
        if (t.id != widget.type.id) t.fields,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    // Kept, so that a delete can count them.
    ref.watch(bookingsProvider);
    Widget choice(String label, String field, Map<int, String> options) {
      final value = _now[field]! as int;
      return ChoiceField<int>(
        label: label,
        value: value,
        options: {
          for (final n in {...options.keys, value}.toList()..sort())
            n: options[n] ?? '$n',
        },
        onPicked: (n) => setState(() => _now = {..._now, field: n}),
      );
    }

    Map<int, String> minutes(List<int> list) => {
      for (final n in list) n: s.minutesLong(n),
    };
    String hours(int h) =>
        h >= 24 && h % 24 == 0 ? s.daysLong(h ~/ 24) : s.hoursLong(h);
    void typed([String? _]) => setState(() {});

    return UnsavedForm(
      changed: !_saved && jsonEncode(_values) != jsonEncode(_before),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(
            label: s.typeName,
            controller: _name,
            error: _tried && _name.text.trim().isEmpty
                ? s.typeNameMissing
                : null,
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
            onChanged: typed,
          ),
          TapishField(
            label: s.typeAbout,
            controller: _about,
            lines: 3,
            inputFormatters: [LengthLimitingTextInputFormatter(300)],
            onChanged: typed,
          ),
          choice(
            s.typeLength,
            'minutes',
            minutes(const [15, 20, 30, 45, 60, 90, 120, 180, 240, 480]),
          ),
          ChoiceField<MeetingPlace>(
            label: s.typeWhere,
            value: _place,
            options: {for (final p in MeetingPlace.values) p: p.word(s)},
            help: _place == MeetingPlace.phone ? s.typePhoneHelp : null,
            onPicked: (p) => setState(() {
              _now = {..._now, 'place': p.name};
              _where.clear();
            }),
          ),
          if (_place == MeetingPlace.video || _place == MeetingPlace.person)
            TapishField(
              label: _place == MeetingPlace.video ? s.typeVideo : s.typeAddress,
              controller: _where,
              error: _tried ? _whereProblem : null,
              keyboard: _place == MeetingPlace.video
                  ? TextInputType.url
                  : TextInputType.streetAddress,
              inputFormatters: [LengthLimitingTextInputFormatter(300)],
              onChanged: typed,
            ),
          choice(
            s.typeBeforeGap,
            'before',
            minutes(const [0, 5, 10, 15, 30, 60]),
          ),
          choice(
            s.typeAfterGap,
            'after',
            minutes(const [0, 5, 10, 15, 30, 60]),
          ),
          choice(s.typeNotice, 'notice', {
            for (final h in const [0, 1, 2, 4, 8, 12, 24, 48, 72, 168, 336])
              h: hours(h),
          }),
          choice(s.typeAhead, 'ahead', {
            for (final d in const [7, 14, 30, 60, 90, 180]) d: s.daysLong(d),
          }),
          if (_never) TapishBanner(kind: BannerKind.error, title: s.typeNever),
          choice(s.typeMost, 'most', {for (var n = 1; n <= 20; n++) n: '$n'}),
          choice(s.typeEvery, 'every', minutes(const [15, 30, 60])),
          choice(s.typeRemind, 'remind', {
            24: s.remindDay,
            1: s.remindHour,
            0: s.remindNone,
          }),
          TapishField(
            label: s.typeNote,
            controller: _note,
            lines: 3,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
            onChanged: typed,
          ),
          SettingsSection(
            title: s.typeQuestions,
            text: s.typeQuestionsText,
            children: [
              for (final (i, q) in _questions.indexed)
                TapishCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: TapishSpace.s3,
                    children: [
                      TapishField(
                        label: s.question,
                        controller: q.label,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(120),
                        ],
                        onChanged: typed,
                      ),
                      ChoiceField<QuestionKind>(
                        label: s.questionKind,
                        value: q.kind,
                        options: {
                          for (final k in QuestionKind.values) k: k.word(s),
                        },
                        onPicked: (k) => setState(() => q.kind = k),
                      ),
                      if (q.kind == QuestionKind.choice)
                        TapishField(
                          label: s.questionOptions,
                          controller: q.options,
                          lines: 4,
                          onChanged: typed,
                        ),
                      TapishCheck(
                        label: s.questionRequired,
                        value: q.required,
                        onChanged: (on) => setState(() => q.required = on),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TapishButton(
                          label: s.removeQuestion(i + 1),
                          icon: TapishIcons.trash,
                          kind: ButtonKind.ghost,
                          onPressed: () => setState(() {
                            final gone = _questions.removeAt(i);
                            // Its fields are still shown in this frame.
                            WidgetsBinding.instance.addPostFrameCallback(
                              (_) => gone.dispose(),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_tried && _questions.any((q) => !q.good))
                TapishBanner(kind: BannerKind.error, title: s.questionMissing),
              if (_questions.length < 5)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TapishButton(
                    label: s.addQuestion,
                    icon: TapishIcons.plus,
                    kind: ButtonKind.secondary,
                    onPressed: () =>
                        setState(() => _questions.add(_Question(const {}))),
                  ),
                ),
            ],
          ),
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.typeOn,
            value: _now['on'] == true,
            onChanged: (on) => setState(() => _now = {..._now, 'on': on}),
          ),
          if (_failed case final failed?)
            TapishBanner(kind: BannerKind.error, title: failed),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              TapishButton(
                label: widget.isNew ? s.addType : s.saveChanges,
                loading: _saving,
                loadingLabel: s.working,
                onPressed: _save,
              ),
              if (!widget.isNew)
                TapishButton(
                  label: s.deleteType,
                  icon: TapishIcons.trash,
                  kind: ButtonKind.ghost,
                  onPressed: _saving ? null : _delete,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
