import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/compose.dart';
import 'package:tapish/features/mail/presentation/mail_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SEQ-03: shows every text of a sequence with its day before it starts.
Future<void> showStartSequence(
  BuildContext context, {
  required String name,
  String? leadId,
  String? clientId,
  String? sequenceId,
  VoidCallback? onRefuse,
}) => showTapishDialog<void>(
  context,
  (_) => StartSequence(
    name: name,
    leadId: leadId,
    clientId: clientId,
    sequenceId: sequenceId,
    onRefuse: onRefuse,
  ),
);

class StartSequence extends ConsumerStatefulWidget {
  const StartSequence({
    required this.name,
    super.key,
    this.leadId,
    this.clientId,
    this.sequenceId,
    this.onRefuse,
  });

  final String name;
  final String? leadId;
  final String? clientId;

  /// The one an automation asks about, and what a no does.
  final String? sequenceId;
  final VoidCallback? onRefuse;

  @override
  ConsumerState<StartSequence> createState() => _StartSequenceState();
}

class _StartSequenceState extends ConsumerState<StartSequence> {
  final _other = TextEditingController();
  String? _sequence;
  Receiver? _to;
  bool _filled = false;
  bool _busy = false;
  final Map<String, Map<String, String>> _changes = {};
  SequencePlan? _plan;
  String? _error;
  int _asked = 0;

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  SequenceStart _start(MailChanges changes) => SequenceStart(
    workspaceId: changes.workspaceId,
    sequenceId: _sequence!,
    leadId: widget.leadId,
    clientId: widget.clientId,
    email: _to?.email ?? _other.text.trim(),
    name: _to?.name ?? '',
    changes: _changes,
  );

  Future<void> _preview() async {
    final changes = ref.read(mailChangesProvider);
    if (changes == null || _sequence == null) return;
    if (_to == null && _other.text.trim().isEmpty) {
      return setState(() => _plan = null);
    }
    final s = Strings.of(context);
    final mine = ++_asked;
    SequencePlan? plan;
    String? error;
    try {
      plan = await changes.preview(_start(changes));
    } on NoConnection {
      error = s.needsConnection;
    } on SyncFailure {
      error = s.somethingWrong;
    }
    // An answer to an older question says nothing about this one.
    if (!mounted || mine != _asked) return;
    setState(() {
      _plan = plan;
      _error = error;
    });
  }

  Future<void> _go() async {
    final changes = ref.read(mailChangesProvider);
    if (changes == null || _busy) return;
    final s = Strings.of(context);
    final f = Formats.of(context);
    setState(() => _busy = true);
    String? error;
    try {
      final answer = await changes.start(_start(changes));
      if (answer.refused != null) error = refusedWords(s, f, answer);
    } on NoConnection {
      error = s.needsConnection;
    } on SyncFailure {
      error = s.somethingWrong;
    }
    if (!mounted) return;
    if (error != null) {
      return setState(() {
        _busy = false;
        _error = error;
      });
    }
    final enrolments = ref.read(enrolmentsProvider).value ?? const [];
    final made = enrolments
        .where(
          (e) =>
              e.isGoing &&
              (widget.leadId == null
                  ? e.clientId == widget.clientId
                  : e.leadId == widget.leadId),
        )
        .firstOrNull;
    Navigator.pop(context);
    showTapishSnack(
      context,
      s.seqStarted,
      action: made == null ? null : s.undo,
      onAction: made == null
          ? null
          : () => unawaited(changes.change(made.id, 'remove')),
    );
  }

  Future<void> _edit(PlannedStep step) async {
    final changed = await showTapishDialog<Map<String, String>>(
      context,
      (_) => _EditStep(step),
    );
    if (changed == null || !mounted) return;
    _changes[step.id] = changed;
    await _preview();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final sequences = [
      for (final q in ref.watch(sequencesProvider).value ?? const <Sequence>[])
        if (q.isOn && q.forLeads == (widget.leadId != null)) q,
    ]..sort((a, b) => a.name.compareTo(b.name));
    final people = receiversOf(
      ref,
      leadId: widget.leadId,
      clientId: widget.clientId,
    );
    if (!_filled && ref.watch(sequencesProvider).hasValue) {
      _filled = true;
      _sequence = sequences.any((q) => q.id == widget.sequenceId)
          ? widget.sequenceId
          : sequences.firstOrNull?.id;
      _to = people.firstOrNull;
      unawaited(Future(_preview));
    }
    final plan = _plan;
    final refused = plan?.refused;
    final title = s.startTitle(widget.name);
    if (_filled && sequences.isEmpty) {
      return TapishDialog(
        title: title,
        text: s.startNone,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
          TapishButton(
            label: s.newSequence,
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.pop(context);
              router.go(Routes.sequences);
            },
          ),
        ],
      );
    }
    final warning =
        _error ?? (refused == null ? null : refusedWords(s, f, plan!));
    return TapishDialog(
      title: title,
      actions: [
        TapishButton(
          label: widget.onRefuse == null ? s.cancel : s.questionNo,
          kind: ButtonKind.ghost,
          onPressed: _busy
              ? null
              : () {
                  widget.onRefuse?.call();
                  Navigator.pop(context);
                },
        ),
        TapishButton(
          label: s.startYes,
          loading: _busy,
          loadingLabel: s.working,
          onPressed: _busy || plan == null || refused != null ? null : _go,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          ChoiceField<String>(
            label: s.startWhich,
            value: _sequence,
            options: {for (final q in sequences) q.id: q.name},
            onPicked: (id) {
              setState(() {
                _sequence = id;
                _changes.clear();
              });
              unawaited(_preview());
            },
          ),
          if (people.isNotEmpty)
            ChoiceField<String>(
              label: s.mailTo,
              value: _to?.email ?? '',
              options: {
                for (final person in people)
                  person.email: person.name.isEmpty
                      ? person.email
                      : '${person.name} · ${person.email}',
                '': s.otherEmail,
              },
              onPicked: (email) {
                setState(
                  () => _to = people.where((p) => p.email == email).firstOrNull,
                );
                unawaited(_preview());
              },
            ),
          if (_to == null)
            TapishField(
              label: people.isEmpty ? s.mailTo : s.otherEmail,
              controller: _other,
              keyboard: TextInputType.emailAddress,
              onChanged: (_) => unawaited(_preview()),
            ),
          if (warning != null)
            Semantics(
              liveRegion: true,
              child: TapishBanner(
                kind: BannerKind.warning,
                title: warning,
                action: switch (switch (refused) {
                  'noPostalAddress' => (s.addPostal, Routes.mail),
                  'plan' => (s.planSee, Routes.plans),
                  _ => null,
                }) {
                  (final label, final place) => TapishButton(
                    label: label,
                    kind: ButtonKind.secondary,
                    onPressed: () {
                      final router = GoRouter.of(context);
                      Navigator.pop(context);
                      router.go(place);
                    },
                  ),
                  _ => null,
                },
              ),
            ),
          if (plan != null && refused == null) ...[
            if (plan.running case final running?)
              Text(
                s.startReplaces(running),
                style: TapishType.body.copyWith(color: c.ink),
              ),
            Semantics(
              header: true,
              child: Text(
                s.startPlan,
                style: TapishType.headingSm.copyWith(color: c.ink),
              ),
            ),
            for (final step in plan.steps)
              if (step.kind != StepKind.wait)
                _Planned(
                  step,
                  onEdit: step.kind == StepKind.email
                      ? () => _edit(step)
                      : null,
                ),
            Text(s.startNote, style: TapishType.bodySm.copyWith(color: c.ink2)),
          ],
        ],
      ),
    );
  }
}

class _Planned extends StatelessWidget {
  const _Planned(this.step, {this.onEdit});

  final PlannedStep step;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final day = step.day ?? DateTime.now();
    final email = step.kind == StepKind.email;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s1,
      children: [
        Text(
          s.startStep(
            dayWords(s, f, day, DateTime.now()),
            email ? s.stepEmail : s.stepTask,
          ),
          style: TapishType.label.copyWith(color: c.ink),
        ),
        if (email) ...[
          MailPreview(subject: step.subject, body: step.body),
          Row(
            children: [
              Expanded(
                child: Text(
                  asksWords(s, step.asks),
                  style: TapishType.bodySm.copyWith(color: c.ink2),
                ),
              ),
              TapishButton(
                label: s.stepChange,
                icon: TapishIcons.edit,
                kind: ButtonKind.ghost,
                onPressed: onEdit,
              ),
            ],
          ),
        ] else
          Text(step.title, style: TapishType.body.copyWith(color: c.ink2)),
      ],
    );
  }
}

class _EditStep extends StatefulWidget {
  const _EditStep(this.step);

  final PlannedStep step;

  @override
  State<_EditStep> createState() => _EditStepState();
}

class _EditStepState extends State<_EditStep> {
  late final _subject = TextEditingController(text: widget.step.subject);
  late final _body = TextEditingController(text: widget.step.body);

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final ready =
        _subject.text.trim().isNotEmpty && _body.text.trim().isNotEmpty;
    return TapishDialog(
      title: s.stepChange,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.saveChanges,
          onPressed: ready
              ? () => Navigator.pop(context, {
                  'subject': _subject.text.trim(),
                  'body': _body.text.trimRight(),
                })
              : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(
            label: s.mailSubject,
            controller: _subject,
            inputFormatters: [
              FilteringTextInputFormatter.singleLineFormatter,
              LengthLimitingTextInputFormatter(200),
            ],
            onChanged: (_) => setState(() {}),
          ),
          TapishField(
            label: s.mailBody,
            controller: _body,
            lines: 10,
            inputFormatters: [LengthLimitingTextInputFormatter(20000)],
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    );
  }
}
