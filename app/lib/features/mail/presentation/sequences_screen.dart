import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/automation/presentation/automations_screen.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/mail_settings.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/studio/presentation/templates_screen.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';
import 'package:uuid/uuid.dart';

/// SEQ-01: the sequences of the workspace.
class SequencesScreen extends ConsumerWidget {
  const SequencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final found = ref.watch(sequencesProvider).value;
    final changes = ref.watch(mailChangesProvider);
    final all = [...?found]..sort((a, b) => a.name.compareTo(b.name));
    return AutomationFrame(
      tab: AutomationTab.followUps,
      children: [
        Text(
          s.seqText,
          style: TapishType.body.copyWith(color: context.colors.ink2),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishButton(
            label: s.newSequence,
            icon: TapishIcons.plus,
            onPressed: changes == null
                ? null
                : () => context.go(Routes.newSequence),
          ),
        ),
        if (found == null) ListSkeleton(label: s.startLoading),
        Column(
          children: [
            for (final q in all)
              MenuRow(
                label: q.name,
                icon: TapishIcons.automations,
                detail: [
                  if (!q.isOn) s.seqOffWord,
                  if (q.forLeads) s.seqForLeads else s.seqForClients,
                  s.seqSteps(
                    q.steps.where((s) => s.kind != StepKind.wait).length,
                  ),
                ].join(' · '),
                onPressed: () => context.go(Routes.sequence(q.id)),
              ),
          ],
        ),
      ],
    );
  }
}

/// A step while it is edited.
class _Draft {
  _Draft(SequenceStep step)
    : json = step.json,
      kind = step.kind,
      subject = TextEditingController(text: step.subject),
      body = TextEditingController(text: step.body),
      title = TextEditingController(text: step.title),
      days = TextEditingController(text: '${step.days}'),
      auto = step.auto;

  factory _Draft.made(StepKind kind) => _Draft(
    SequenceStep({
      'id': const Uuid().v4().substring(0, 8),
      'kind': kind.name,
      if (kind != StepKind.email) 'days': kind == StepKind.wait ? 3 : 0,
      if (kind == StepKind.email) ...{'subject': '', 'body': '', 'auto': false},
      if (kind == StepKind.task) 'title': '',
    }),
  );

  final Map<String, Object?> json;
  final StepKind kind;
  final TextEditingController subject;
  final TextEditingController body;
  final TextEditingController title;
  final TextEditingController days;
  bool auto;

  bool get mustAsk => SequenceStep.mustAsk(subject.text, body.text);
  bool get badDays {
    final n = int.tryParse(days.text.trim());
    return kind == StepKind.wait && (n == null || n < 1 || n > 365);
  }

  SequenceStep get step => SequenceStep({
    'id': json['id'],
    'kind': kind.name,
    if (kind == StepKind.wait) 'days': int.tryParse(days.text.trim()) ?? 0,
    if (kind == StepKind.email) ...{
      'subject': subject.text.trim(),
      'body': body.text.trimRight(),
      'auto': auto && !mustAsk,
    },
    if (kind == StepKind.task) ...{
      'title': title.text.trim(),
      'days': json['days'] ?? 0,
    },
  });

  void dispose() {
    subject.dispose();
    body.dispose();
    title.dispose();
    days.dispose();
  }
}

/// SEQ-02.
class SequenceEditor extends ConsumerStatefulWidget {
  const SequenceEditor({super.key, this.id});

  /// Null for a new one.
  final String? id;

  @override
  ConsumerState<SequenceEditor> createState() => _SequenceEditorState();
}

class _SequenceEditorState extends ConsumerState<SequenceEditor> {
  final _name = TextEditingController();
  bool _forLeads = true;
  bool _on = false;
  int _minutes = 10 * 60;
  final List<_Draft> _steps = [];
  Sequence? _held;
  bool _filled = false;
  bool _edited = false;
  bool _asked = false;
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    for (final step in _steps) {
      step.dispose();
    }
    super.dispose();
  }

  void _fill(List<Sequence> all) {
    if (_filled) return;
    _filled = true;
    final held = all.where((q) => q.id == widget.id).firstOrNull;
    if (held == null) return;
    _held = held;
    _name.text = held.name;
    _forLeads = held.forLeads;
    _on = held.isOn;
    _minutes = minutesOf(held.sendAt);
    _steps.addAll(held.steps.map(_Draft.new));
  }

  void _touch([VoidCallback? change]) => setState(() {
    change?.call();
    _edited = true;
    _problem = null;
  });

  Future<void> _save(MailChanges changes, List<Sequence> all) async {
    final s = Strings.of(context);
    final name = _name.text.trim();
    final steps = [for (final step in _steps) step.step];
    setState(() {
      _asked = true;
      _problem = _steps.any((step) => step.badDays)
          ? s.seqDaysBad
          : _on && steps.isEmpty
          ? s.seqNoSteps
          : _on && steps.any((step) => !step.isComplete)
          ? s.seqNotFinished
          : all.any(
              (q) =>
                  q.id != _held?.id &&
                  q.name.toLowerCase() == name.toLowerCase(),
            )
          ? s.nameTaken
          : null;
    });
    if (name.isEmpty || _problem != null) return;
    final router = GoRouter.of(context);
    final fields = {
      'name': name,
      'is_on': _on,
      'send_at': clockText(_minutes),
      'steps': [for (final step in steps) step.json],
    };
    if (_held case final held?) {
      await changes.editSequence(held.id, fields);
    } else {
      await changes.addSequence({
        ...fields,
        'target': _forLeads ? 'leads' : 'clients',
      });
    }
    if (!mounted) return;
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    showTapishSnack(context, s.saved);
    router.go(Routes.sequences);
  }

  Future<void> _delete(MailChanges changes, Sequence held) async {
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    final yes = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: s.deleteSequenceTitle(held.name),
        text: s.deleteSequenceText,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
          TapishButton(
            label: s.deleteSequence,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (!(yes ?? false)) return;
    await changes.removeSequence(held.id);
    if (!mounted) return;
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    showTapishSnack(context, s.seqDeleted(held.name));
    router.go(Routes.sequences);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final all = ref.watch(sequencesProvider).value;
    final changes = ref.watch(mailChangesProvider);
    if (all != null) _fill(all);
    if (all == null || (widget.id != null && _held == null)) {
      return SettingsPage(
        title: s.seqTitle,
        backTo: Routes.sequences,
        backLabel: s.backToSequences,
        children: [
          if (all == null)
            ListSkeleton(label: s.startLoading)
          else
            Text(s.seqGone, style: TapishType.body.copyWith(color: c.ink)),
        ],
      );
    }
    final inIt = (ref.watch(enrolmentsProvider).value ?? const <Enrolment>[])
        .where((e) => e.isGoing && e.sequenceId == widget.id)
        .length;
    final names = {
      'client.first_name': s.fieldClientFirst,
      'client.name': s.fieldClientName,
      'client.company': s.fieldClientCompany,
      'my.first_name': s.fieldMyFirst,
      'my.business_name': s.fieldBusiness,
    };
    return UnsavedForm(
      changed: _edited,
      child: SettingsPage(
        title: _held == null ? s.newSequence : s.editSequence,
        backTo: Routes.sequences,
        backLabel: s.backToSequences,
        children: [
          if (_held != null)
            Text(
              s.seqRunningIn(inIt),
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
          TapishField(
            label: s.nameWord,
            controller: _name,
            error: _asked && _name.text.trim().isEmpty ? s.nameMissing : null,
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
            onChanged: (_) => _touch(),
          ),
          if (_held == null)
            ChoiceField<bool>(
              label: s.seqTarget,
              value: _forLeads,
              options: {true: s.seqForLeads, false: s.seqForClients},
              onPicked: (leads) => _touch(() => _forLeads = leads),
            ),
          ChoiceField<int>(
            label: s.seqTime,
            value: _minutes,
            options: timesOfDay(f, also: _minutes),
            help: s.seqTimeHelp,
            onPicked: (at) => _touch(() => _minutes = at),
          ),
          for (final (i, step) in _steps.indexed)
            _StepCard(
              key: ObjectKey(step),
              number: i + 1,
              step: step,
              asked: _asked,
              fields: names,
              onChanged: _touch,
              onUp: i == 0
                  ? null
                  : () =>
                        _touch(() => _steps.insert(i - 1, _steps.removeAt(i))),
              onRemove: () => _touch(() {
                final gone = _steps.removeAt(i);
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => gone.dispose(),
                );
              }),
            ),
          if (_steps.length < 20)
            Wrap(
              spacing: TapishSpace.s2,
              runSpacing: TapishSpace.s2,
              children: [
                for (final (kind, words) in [
                  (StepKind.wait, s.seqAddWait),
                  (StepKind.email, s.seqAddEmail),
                  (StepKind.task, s.seqAddTask),
                ])
                  TapishButton(
                    label: words,
                    icon: TapishIcons.plus,
                    kind: ButtonKind.secondary,
                    onPressed: () =>
                        _touch(() => _steps.add(_Draft.made(kind))),
                  ),
              ],
            ),
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.seqOn,
            value: _on,
            onChanged: (on) => _touch(() => _on = on),
          ),
          if (_problem case final problem?)
            Semantics(
              liveRegion: true,
              child: TapishBanner(kind: BannerKind.warning, title: problem),
            ),
          TapishButton(
            label: s.saveChanges,
            large: true,
            onPressed: changes == null ? null : () => _save(changes, all),
          ),
          if (_held case final held?)
            TapishButton(
              label: s.deleteSequence,
              icon: TapishIcons.trash,
              kind: ButtonKind.ghost,
              onPressed: changes == null ? null : () => _delete(changes, held),
            ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.number,
    required this.step,
    required this.asked,
    required this.fields,
    required this.onChanged,
    required this.onUp,
    required this.onRemove,
    super.key,
  });

  final int number;
  final _Draft step;
  final bool asked;
  final Map<String, String> fields;
  final void Function([VoidCallback? change]) onChanged;
  final VoidCallback? onUp;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final name = switch (step.kind) {
      StepKind.wait => s.stepWait(int.tryParse(step.days.text.trim()) ?? 0),
      StepKind.email => s.stepEmail,
      StepKind.task => s.stepTask,
    };
    final heading = s.seqNumber(number, name);
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    heading,
                    style: TapishType.headingSm.copyWith(color: c.ink),
                  ),
                ),
              ),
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
          ),
          switch (step.kind) {
            StepKind.wait => TapishField(
              label: s.seqDays,
              controller: step.days,
              keyboard: TextInputType.number,
              error: asked && step.badDays ? s.seqDaysBad : null,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              onChanged: (_) => onChanged(),
            ),
            StepKind.task => TapishField(
              label: s.seqTaskTitle,
              controller: step.title,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              onChanged: (_) => onChanged(),
            ),
            StepKind.email => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s3,
              children: [
                TapishField(
                  label: s.mailSubject,
                  controller: step.subject,
                  inputFormatters: [
                    FilteringTextInputFormatter.singleLineFormatter,
                    LengthLimitingTextInputFormatter(200),
                  ],
                  onChanged: (_) => onChanged(),
                ),
                TapishField(
                  label: s.mailBody,
                  controller: step.body,
                  lines: 7,
                  inputFormatters: [LengthLimitingTextInputFormatter(20000)],
                  onChanged: (_) => onChanged(),
                ),
                FieldChips(
                  fields: fields,
                  onAdd: (field) =>
                      onChanged(() => insertField(step.body, field)),
                ),
                TapishCheck(
                  kind: CheckKind.toggle,
                  label: s.seqAuto,
                  value: step.auto && !step.mustAsk,
                  onChanged: step.mustAsk
                      ? null
                      : (on) => onChanged(() => step.auto = on),
                ),
                if (step.mustAsk)
                  Text(
                    s.seqAutoOff,
                    style: TapishType.bodySm.copyWith(color: c.ink2),
                  ),
              ],
            ),
          },
        ],
      ),
    );
  }
}
