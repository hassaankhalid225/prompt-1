import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/api/data/my_api.dart';
import 'package:tapish/features/api/domain/api.dart' show Endpoint;
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/automation/presentation/automation_words.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/studio/presentation/templates_screen.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';
import 'package:uuid/uuid.dart';

const _openStages = ['fresh', 'contacted', 'proposalSent', 'negotiating'];

bool _badDays(String text) {
  final n = int.tryParse(text.trim());
  return n == null || n < 1 || n > 90;
}

class _Condition {
  _Condition(this.field, Iterable<String> values)
    : values = values.toSet(),
      tags = TextEditingController(
        text: field == ConditionField.tag ? values.join(', ') : '',
      );

  ConditionField field;
  Set<String> values;
  final TextEditingController tags;

  Json get json => {
    'field': field.name,
    'in': field == ConditionField.tag
        ? [
            for (final tag in tags.text.split(','))
              if (tag.trim().isNotEmpty) tag.trim(),
          ]
        : values.toList(),
  };
  bool get isEmpty => (json['in']! as List).isEmpty;
}

class _Step {
  _Step(Json json)
    : id = '${json['id']}',
      kind = ActionKind.values.byName('${json['kind']}'),
      stage = '${json['to'] ?? json['stage'] ?? 'contacted'}',
      sequence = json['sequence'] as String?,
      endpoint = json['endpoint'] as String?,
      words = TextEditingController(
        text: '${json['title'] ?? json['text'] ?? json['tag'] ?? ''}',
      ),
      days = TextEditingController(text: '${json['days'] ?? 1}'),
      due = json['days'] as int? ?? 0;

  factory _Step.made(ActionKind kind) =>
      _Step({'id': const Uuid().v4().substring(0, 8), 'kind': kind.name});

  final String id;
  final ActionKind kind;
  String stage;
  String? sequence;
  String? endpoint;
  final int due;
  final TextEditingController words;
  final TextEditingController days;

  bool get isComplete => switch (kind) {
    ActionKind.wait => !_badDays(days.text),
    ActionKind.task ||
    ActionKind.notify ||
    ActionKind.tag => words.text.trim().isNotEmpty,
    ActionKind.sequence => sequence != null,
    ActionKind.webhook => endpoint != null,
    _ => true,
  };

  Json get json => {
    'id': id,
    'kind': kind.name,
    ...switch (kind) {
      ActionKind.wait => {'days': int.parse(days.text.trim())},
      ActionKind.task => {'title': words.text.trim(), 'days': due},
      ActionKind.notify => {'text': words.text.trim()},
      ActionKind.tag => {'tag': words.text.trim()},
      ActionKind.stage => {'to': stage},
      ActionKind.onlyIf => {'stage': stage},
      ActionKind.sequence => {'sequence': sequence},
      ActionKind.webhook => {'endpoint': endpoint},
      ActionKind.dismiss => const {},
    },
  };

  void dispose() {
    words.dispose();
    days.dispose();
  }
}

/// AUTO-02: "When this happens, do that".
class AutomationEditor extends ConsumerStatefulWidget {
  const AutomationEditor({super.key, this.id});

  /// Null for a new one.
  final String? id;

  @override
  ConsumerState<AutomationEditor> createState() => _AutomationEditorState();
}

class _AutomationEditorState extends ConsumerState<AutomationEditor> {
  final _name = TextEditingController();
  final _days = TextEditingController(text: '3');
  StartKind _start = StartKind.leadCaptured;
  String _band = 'hot';
  String _stage = 'proposalSent';
  bool _on = true;
  final List<_Condition> _conditions = [];
  final List<_Step> _steps = [];
  Automation? _held;
  bool _filled = false;
  bool _edited = false;
  bool _asked = false;
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    _days.dispose();
    for (final condition in _conditions) {
      condition.tags.dispose();
    }
    for (final step in _steps) {
      step.dispose();
    }
    super.dispose();
  }

  void _fill(List<Automation> all) {
    if (_filled) return;
    _filled = true;
    final held = all
        .where((a) => a.id == widget.id && a.builtIn == null)
        .firstOrNull;
    if (held == null) return;
    _held = held;
    _name.text = held.name;
    _on = held.isOn;
    _start = held.start ?? _start;
    _days.text = '${held.trigger['days'] ?? 3}';
    _band = '${held.trigger['band'] ?? _band}';
    _stage = '${held.trigger['to'] ?? _stage}';
    for (final c in held.conditions) {
      final field = ConditionField.values.asNameMap()[c['field']];
      if (field == null) continue;
      _conditions.add(_Condition(field, (c['in']! as List).cast()));
    }
    _steps.addAll(held.steps.map(_Step.new));
  }

  void _touch([VoidCallback? change]) => setState(() {
    change?.call();
    _edited = true;
    _problem = null;
  });

  /// A text field goes away with its row, and lets go of its controller then.
  void _later(VoidCallback dispose) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => dispose());

  Future<void> _save(AutomationChanges changes) async {
    final s = Strings.of(context);
    final name = _name.text.trim();
    setState(() {
      _asked = true;
      _problem = _start.hasDays && _badDays(_days.text)
          ? s.startDaysBad
          : _conditions.any((c) => c.isEmpty)
          ? s.condEmpty
          : _steps.isEmpty
          ? s.autoNoSteps
          : _steps.any((step) => !step.isComplete)
          ? s.autoNotFinished
          : null;
    });
    if (name.isEmpty || _problem != null) return;
    final router = GoRouter.of(context);
    final fields = <String, Object?>{
      'name': name,
      'is_on': _on,
      'trigger': {
        'kind': _start.name,
        if (_start.hasDays) 'days': int.parse(_days.text.trim()),
        if (_start == StartKind.bandReached) 'band': _band,
        if (_start == StartKind.stageChanged) 'to': _stage,
      },
      'conditions': [for (final c in _conditions) c.json],
      'steps': [for (final step in _steps) step.json],
    };
    if (_held case final held?) {
      await changes.edit(held.id, fields);
    } else {
      await changes.add(fields);
    }
    if (!mounted) return;
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    showTapishSnack(context, s.saved);
    router.go(Routes.automations);
  }

  Future<void> _delete(AutomationChanges changes, Automation held) async {
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    final yes = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: s.autoDeleteTitle(held.name),
        text: s.autoDeleteText,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
          TapishButton(
            label: s.autoDelete,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (!(yes ?? false)) return;
    await changes.remove(held.id);
    if (!mounted) return;
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    showTapishSnack(context, s.autoDeleted(held.name));
    router.go(Routes.automations);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final all = ref.watch(automationsProvider).value;
    final changes = ref.watch(automationChangesProvider);
    if (all != null) _fill(all);
    if (all == null || (widget.id != null && _held == null)) {
      return SettingsPage(
        title: s.automations,
        backTo: Routes.automations,
        backLabel: s.autoBack,
        children: [
          if (all == null)
            ListSkeleton(label: s.startLoading)
          else
            Text(s.autoGone, style: TapishType.body.copyWith(color: c.ink)),
        ],
      );
    }
    final fields = {
      'client.first_name': s.fieldClientFirst,
      'client.name': s.fieldClientName,
      'lead.title': s.fieldLeadTitle,
    };
    final sequences = {
      for (final q in ref.watch(sequencesProvider).value ?? const <Sequence>[])
        if (q.isOn && q.forLeads) q.id: q.name,
    };
    final endpoints = {
      for (final e in ref.watch(apiProvider).value?.endpoints ?? <Endpoint>[])
        e.id: e.about.isEmpty ? e.address : e.about,
    };
    return UnsavedForm(
      changed: _edited,
      child: SettingsPage(
        title: _held == null ? s.autoNew : s.autoEdit,
        backTo: Routes.automations,
        backLabel: s.autoBack,
        children: [
          TapishField(
            label: s.nameWord,
            controller: _name,
            error: _asked && _name.text.trim().isEmpty ? s.nameMissing : null,
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
            onChanged: (_) => _touch(),
          ),
          _Part(
            title: s.autoWhen,
            icon: TapishIcons.automations,
            children: [
              ChoiceField<StartKind>(
                label: s.startEvent,
                value: _start,
                options: {
                  for (final kind in StartKind.choices) kind: kind.word(s),
                },
                onPicked: (kind) => _touch(() => _start = kind),
              ),
              if (_start == StartKind.bandReached)
                ChoiceField<String>(
                  label: s.startBand,
                  value: _band,
                  options: {
                    for (final band in ConditionField.band.options!)
                      band: bandWord(s, band),
                  },
                  onPicked: (band) => _touch(() => _band = band),
                ),
              if (_start == StartKind.stageChanged)
                ChoiceField<String>(
                  label: s.startStage,
                  value: _stage,
                  options: {
                    for (final stage in [..._openStages.skip(1), 'won', 'lost'])
                      stage: stageWord(s, stage),
                  },
                  onPicked: (stage) => _touch(() => _stage = stage),
                ),
              if (_start.hasDays)
                TapishField(
                  label: s.startDays,
                  controller: _days,
                  keyboard: TextInputType.number,
                  error: _asked && _badDays(_days.text) ? s.startDaysBad : null,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  onChanged: (_) => _touch(),
                ),
            ],
          ),
          const _Link(),
          _Part(
            title: s.autoOnlyIf,
            icon: TapishIcons.eye,
            children: [
              if (_conditions.isEmpty)
                Text(
                  s.autoAlways,
                  style: TapishType.bodySm.copyWith(color: c.ink2),
                ),
              for (final condition in _conditions)
                _ConditionRow(
                  key: ObjectKey(condition),
                  condition: condition,
                  onChanged: _touch,
                  onRemove: () {
                    _touch(() => _conditions.remove(condition));
                    _later(condition.tags.dispose);
                  },
                ),
              if (_conditions.length < 5)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TapishButton(
                    label: s.autoAddCondition,
                    icon: TapishIcons.plus,
                    kind: ButtonKind.ghost,
                    onPressed: () => _touch(
                      () => _conditions.add(
                        _Condition(ConditionField.direct, const ['yes']),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          for (final (i, step) in _steps.indexed) ...[
            const _Link(),
            _StepPart(
              key: ObjectKey(step),
              number: i + 1,
              step: step,
              asked: _asked,
              fields: fields,
              sequences: sequences,
              endpoints: endpoints,
              onChanged: _touch,
              onUp: i == 0
                  ? null
                  : () =>
                        _touch(() => _steps.insert(i - 1, _steps.removeAt(i))),
              onRemove: () {
                _touch(() => _steps.remove(step));
                _later(step.dispose);
              },
            ),
          ],
          const _Link(),
          Text(s.autoThen, style: TapishType.label.copyWith(color: c.ink)),
          if (_steps.length < 20)
            Wrap(
              spacing: TapishSpace.s2,
              runSpacing: TapishSpace.s2,
              children: [
                for (final kind in ActionKind.choices)
                  PickChip(
                    text: kind == ActionKind.onlyIf
                        ? s.autoOnlyIf
                        : kind.word(s),
                    spoken: s.addItem(kind.word(s)),
                    adds: true,
                    onPressed: () => _touch(() => _steps.add(_Step.made(kind))),
                  ),
              ],
            ),
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.autoOn,
            value: _on,
            onChanged: (on) => _touch(() => _on = on),
          ),
          if (_problem case final problem?)
            Semantics(
              liveRegion: true,
              child: TapishBanner(kind: BannerKind.warning, title: problem),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(
              label: s.saveChanges,
              large: true,
              onPressed: changes == null ? null : () => _save(changes),
            ),
          ),
          if (_held case final held?)
            TapishButton(
              label: s.autoDelete,
              icon: TapishIcons.trash,
              kind: ButtonKind.ghost,
              onPressed: changes == null ? null : () => _delete(changes, held),
            ),
        ],
      ),
    );
  }
}

/// The way from one part to the next.
class _Link extends StatelessWidget {
  const _Link();

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsetsDirectional.only(start: TapishSpace.s4),
      child: TapishIcon(TapishIcons.chevronDown, color: context.colors.ink2),
    ),
  );
}

class _Part extends StatelessWidget {
  const _Part({
    required this.title,
    required this.icon,
    required this.children,
    this.actions = const [],
  });

  final String title;
  final TapishIconData icon;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          Row(
            spacing: TapishSpace.s2,
            children: [
              TapishIcon(icon, color: c.ink),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TapishType.headingSm.copyWith(color: c.ink),
                  ),
                ),
              ),
              ...actions,
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

class _ConditionRow extends StatelessWidget {
  const _ConditionRow({
    required this.condition,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final _Condition condition;
  final void Function([VoidCallback? change]) onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final field = condition.field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: ChoiceField<ConditionField>(
                label: s.condField,
                value: field,
                options: {for (final f in ConditionField.values) f: f.word(s)},
                onPicked: (to) => onChanged(() {
                  condition
                    ..field = to
                    ..values = {};
                }),
              ),
            ),
            TapishIconButton(
              icon: TapishIcons.trash,
              label: s.removeItem(field.word(s)),
              onPressed: onRemove,
            ),
          ],
        ),
        if (field.options case final options?)
          Wrap(
            spacing: TapishSpace.s4,
            children: [
              for (final value in options)
                TapishCheck(
                  label: field.valueWord(s, value),
                  value: condition.values.contains(value),
                  onChanged: (on) => onChanged(
                    () => on
                        ? condition.values.add(value)
                        : condition.values.remove(value),
                  ),
                ),
            ],
          )
        else
          TapishField(
            label: s.condTag,
            controller: condition.tags,
            help: s.condTagHelp,
            inputFormatters: [LengthLimitingTextInputFormatter(200)],
            onChanged: (_) => onChanged(),
          ),
      ],
    );
  }
}

class _StepPart extends StatelessWidget {
  const _StepPart({
    required this.number,
    required this.step,
    required this.asked,
    required this.fields,
    required this.sequences,
    required this.endpoints,
    required this.onChanged,
    required this.onUp,
    required this.onRemove,
    super.key,
  });

  final int number;
  final _Step step;
  final bool asked;
  final Map<String, String> fields;
  final Map<String, String> sequences;
  final Map<String, String> endpoints;
  final void Function([VoidCallback? change]) onChanged;
  final VoidCallback? onUp;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final heading = s.seqNumber(number, step.kind.word(s));
    TapishField words(String label, int longest) => TapishField(
      label: label,
      controller: step.words,
      error: asked && step.words.text.trim().isEmpty ? s.nameMissing : null,
      inputFormatters: [
        FilteringTextInputFormatter.singleLineFormatter,
        LengthLimitingTextInputFormatter(longest),
      ],
      onChanged: (_) => onChanged(),
    );
    final chips = FieldChips(
      fields: fields,
      onAdd: (field) => onChanged(() => insertField(step.words, field)),
    );
    return _Part(
      title: heading,
      icon: step.kind.icon,
      actions: [
        if (onUp != null)
          TapishIconButton(
            icon: TapishIcons.chevronUp,
            label: s.moveUp(heading),
            onPressed: onUp,
          ),
        TapishIconButton(
          icon: TapishIcons.trash,
          label: s.removeItem(heading),
          onPressed: onRemove,
        ),
      ],
      children: switch (step.kind) {
        ActionKind.wait => [
          TapishField(
            label: s.seqDays,
            controller: step.days,
            keyboard: TextInputType.number,
            error: asked && _badDays(step.days.text) ? s.startDaysBad : null,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            onChanged: (_) => onChanged(),
          ),
        ],
        ActionKind.task => [words(s.seqTaskTitle, 200), chips],
        ActionKind.notify => [words(s.doNotifyText, 200), chips],
        ActionKind.tag => [words(s.doTagName, 40)],
        ActionKind.stage || ActionKind.onlyIf => [
          ChoiceField<String>(
            label: s.startStage,
            value: step.stage,
            options: {
              for (final stage
                  in step.kind == ActionKind.stage
                      ? _openStages.skip(1)
                      : _openStages)
                stage: stageWord(s, stage),
            },
            onPicked: (stage) => onChanged(() => step.stage = stage),
          ),
        ],
        ActionKind.sequence => [
          if (sequences.isEmpty)
            Text(s.doSequenceNone)
          else
            ChoiceField<String>(
              label: s.doSequenceWhich,
              value: step.sequence,
              options: sequences,
              help: s.doSequenceHelp,
              onPicked: (id) => onChanged(() => step.sequence = id),
            ),
        ],
        ActionKind.webhook => [
          if (endpoints.isEmpty && step.endpoint == null)
            Text(s.doHookNone)
          else
            ChoiceField<String>(
              label: s.doHookWhich,
              value: step.endpoint,
              options: {
                ...endpoints,
                if (step.endpoint case final id? when endpoints[id] == null)
                  id: s.doHookGone,
              },
              onPicked: (id) => onChanged(() => step.endpoint = id),
            ),
        ],
        ActionKind.dismiss => const [],
      },
    );
  }
}
