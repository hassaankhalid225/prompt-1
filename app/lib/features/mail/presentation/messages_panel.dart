import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/compose.dart';
import 'package:tapish/features/mail/presentation/mail_words.dart';
import 'package:tapish/features/mail/presentation/start_sequence.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// MAIL-01: what was said with a lead or a client, and the ways to go on.
class MessagesPanel extends ConsumerStatefulWidget {
  const MessagesPanel({
    required this.name,
    super.key,
    this.leadId,
    this.clientId,
    this.canEmail = true,
    this.canFollowUp = true,
  });

  final String name;
  final String? leadId;
  final String? clientId;

  /// Off for a marketplace, whose rules keep the talk there.
  final bool canEmail;

  /// Off when the lead or the client is closed.
  final bool canFollowUp;

  @override
  ConsumerState<MessagesPanel> createState() => _MessagesPanelState();
}

class _MessagesPanelState extends ConsumerState<MessagesPanel> {
  static const _few = 4;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final changes = ref.watch(mailChangesProvider);
    bool mine(String? lead, String? client) => widget.leadId == null
        ? client == widget.clientId
        : lead == widget.leadId;
    final messages = sortMessages([
      for (final m in ref.watch(messagesProvider).value ?? const <Message>[])
        if (mine(m.leadId, m.clientId)) m,
    ]);
    final enrolments = [
      for (final e
          in ref.watch(enrolmentsProvider).value ?? const <Enrolment>[])
        if (mine(e.leadId, e.clientId)) e,
    ]..sort((a, b) => b.changedAt.compareTo(a.changedAt));
    final going = enrolments.where((e) => e.isGoing).firstOrNull;
    final ended = enrolments.where((e) => !e.isGoing).firstOrNull;
    final shown = _all ? messages : messages.take(_few);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Overline(s.messages, color: c.ink)),
        const SizedBox(height: TapishSpace.s2),
        if (going != null) ...[
          _Going(going, messages: messages),
          const SizedBox(height: TapishSpace.s3),
        ],
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            if (widget.canEmail)
              TapishButton(
                label: s.writeEmail,
                icon: TapishIcons.mail,
                kind: ButtonKind.secondary,
                onPressed: changes == null
                    ? null
                    : () => showCompose(
                        context,
                        leadId: widget.leadId,
                        clientId: widget.clientId,
                      ),
              ),
            if (widget.canEmail && widget.canFollowUp && going == null)
              TapishButton(
                label: s.startFollowUps,
                icon: TapishIcons.automations,
                kind: ButtonKind.secondary,
                onPressed: changes == null
                    ? null
                    : () => showStartSequence(
                        context,
                        name: widget.name,
                        leadId: widget.leadId,
                        clientId: widget.clientId,
                      ),
              ),
            TapishButton(
              label: s.logMessage,
              icon: TapishIcons.plus,
              kind: ButtonKind.ghost,
              onPressed: changes == null
                  ? null
                  : () => showTapishDialog<void>(
                      context,
                      (_) => _LogDialog(
                        leadId: widget.leadId,
                        clientId: widget.clientId,
                        marketplace: !widget.canEmail,
                      ),
                    ),
            ),
          ],
        ),
        const SizedBox(height: TapishSpace.s2),
        if (going == null && ended != null)
          Padding(
            padding: const EdgeInsets.only(bottom: TapishSpace.s2),
            child: Text(
              s.seqEnded(
                ended.name,
                dayWords(s, f, ended.changedAt.toLocal(), DateTime.now()),
                endWords(s, ended),
              ),
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
          ),
        if (messages.isEmpty)
          Text(s.noMessages, style: TapishType.body.copyWith(color: c.ink2)),
        for (final message in shown)
          MessageRow(
            message,
            key: ValueKey(message.id),
            canEmail: widget.canEmail,
          ),
        if (!_all && messages.length > _few)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(
              label: s.showMore(messages.length - _few),
              kind: ButtonKind.ghost,
              onPressed: () => setState(() => _all = true),
            ),
          ),
      ],
    );
  }
}

/// Runs a call of the server and says when it failed.
Future<void> _try(
  BuildContext context,
  Future<bool> call, {
  required String done,
  String? late,
}) async {
  final s = Strings.of(context);
  var words = done;
  try {
    if (!await call) words = late ?? s.somethingWrong;
  } on NoConnection {
    words = s.needsConnection;
  } on SyncFailure {
    words = s.somethingWrong;
  }
  if (context.mounted) showTapishSnack(context, words);
}

/// The sequence that a lead or a client is in.
class _Going extends ConsumerWidget {
  const _Going(this.enrolment, {required this.messages});

  final Enrolment enrolment;
  final List<Message> messages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final changes = ref.watch(mailChangesProvider);
    final e = enrolment;
    final waiting = messages
        .where((m) => m.enrolmentId == e.id && m.status == MailStatus.review)
        .firstOrNull;
    return TapishBanner(
      icon: TapishIcons.automations,
      title: switch (e.state) {
        EnrolmentState.review => s.seqReview(e.name),
        EnrolmentState.paused => s.seqPaused(e.name),
        _ => s.seqRunning(e.name),
      },
      text: switch (e.nextAt?.toLocal()) {
        final next? when e.state == EnrolmentState.running => s.seqNext(
          e.done,
          e.count,
          momentWords(s, f, next, DateTime.now()),
        ),
        _ => s.seqProgress(e.done, e.count),
      },
      action: Wrap(
        spacing: TapishSpace.s2,
        runSpacing: TapishSpace.s1,
        children: [
          if (waiting != null && e.state == EnrolmentState.review)
            TapishButton(
              label: s.reviewIt,
              onPressed: () => showApproval(context, waiting),
            ),
          TapishButton(
            label: e.state == EnrolmentState.paused ? s.seqResume : s.seqPause,
            kind: ButtonKind.secondary,
            onPressed: changes == null
                ? null
                : () => _try(
                    context,
                    changes.change(
                      e.id,
                      e.state == EnrolmentState.paused ? 'resume' : 'pause',
                    ),
                    done: e.state == EnrolmentState.paused
                        ? s.seqRunning(e.name)
                        : s.seqPaused(e.name),
                  ),
          ),
          TapishButton(
            label: s.seqRemove,
            kind: ButtonKind.ghost,
            onPressed: changes == null
                ? null
                : () => _try(
                    context,
                    changes.change(e.id, 'remove'),
                    done: s.seqStopped,
                  ),
          ),
        ],
      ),
    );
  }
}

class MessageRow extends ConsumerStatefulWidget {
  const MessageRow(this.message, {super.key, this.canEmail = true});

  final Message message;
  final bool canEmail;

  @override
  ConsumerState<MessageRow> createState() => _MessageRowState();
}

class _MessageRowState extends ConsumerState<MessageRow> {
  static const _short = 220;
  bool _open = false;

  Future<void> _delete(MailChanges changes) async {
    final s = Strings.of(context);
    final id = widget.message.id;
    await changes.remove(id);
    if (!mounted) return;
    showTapishSnack(
      context,
      s.messageDeleted,
      action: s.undo,
      onAction: () => unawaited(changes.bringBack(id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final m = widget.message;
    final now = DateTime.now();
    final changes = ref.watch(mailChangesProvider);
    final demo = ref.watch(demoProvider);
    final small = TapishType.caption.copyWith(color: c.ink3);
    final long = m.body.characters.length > _short;
    final body = _open || !long
        ? m.body
        : '${m.body.characters.take(_short).toString().trimRight()}…';
    final trouble = switch (m.status) {
      MailStatus.bounced || MailStatus.complained || MailStatus.notSent => true,
      _ => false,
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: TapishSpace.s1,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s2,
            children: [
              Expanded(
                child: Text(
                  m.isTheirs
                      ? s.mailToYou(m.who)
                      : m.isOpen ||
                            m.status == MailStatus.queued ||
                            m.status == MailStatus.cancelled
                      ? s.mailUnsentTo(m.who)
                      : s.mailFromYou(m.who),
                  style: TapishType.label.copyWith(color: c.ink),
                ),
              ),
              Text(f.age(s, now.difference(m.at)), style: small),
            ],
          ),
          if (m.subject.isNotEmpty)
            Text(m.subject, style: TapishType.body.copyWith(color: c.ink)),
          if (body.isNotEmpty)
            SelectableText(
              body,
              style: TapishType.body.copyWith(color: c.ink2),
            ),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s1,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (statusWords(s, f, m, now) case final words?)
                Text(
                  words,
                  style: small.copyWith(color: trouble ? c.crimson : c.ink2),
                ),
              if (m.sequenceName case final name?)
                Text(s.mailBySequence(name), style: small),
              if (m.status == MailStatus.queued)
                if (heldWords(s, m.held) case final words?)
                  Text(words, style: small),
              if (m.simulated)
                Text(demo ? s.mailDemo : s.mailSimulated, style: small),
              if (m.automaticReply)
                ReasonTag(s.automaticReply, sign: ReasonSign.minus),
              if (m.junk) ReasonTag(s.junkMail, sign: ReasonSign.flag),
              if (m.unproven)
                ReasonTag(s.unprovenSender, sign: ReasonSign.flag),
              if (m.newAddress) Text(s.otherAddress(m.email), style: small),
              if (m.waiting) const WaitingTag(),
            ],
          ),
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              if (long)
                TapishButton(
                  label: _open ? s.showLess : s.readAll,
                  kind: ButtonKind.ghost,
                  onPressed: () => setState(() => _open = !_open),
                ),
              if (changes != null) ...[
                if (m.status == MailStatus.received && widget.canEmail)
                  TapishButton(
                    label: s.answerIt,
                    icon: TapishIcons.arrowStart,
                    kind: ButtonKind.secondary,
                    onPressed: () => showCompose(context, answers: m),
                  ),
                if (m.status == MailStatus.review)
                  TapishButton(
                    label: s.reviewIt,
                    onPressed: () => showApproval(context, m),
                  ),
                if (m.status == MailStatus.draft ||
                    m.status == MailStatus.notSent)
                  TapishButton(
                    label: s.openDraft,
                    icon: TapishIcons.edit,
                    kind: ButtonKind.secondary,
                    onPressed: () => showCompose(context, draft: m),
                  ),
                if (m.status == MailStatus.queued)
                  TapishButton(
                    label: s.stopSending,
                    icon: TapishIcons.stop,
                    kind: ButtonKind.secondary,
                    onPressed: () => _try(
                      context,
                      changes.stop(m.id),
                      done: s.mailStopped,
                      late: s.mailTooLate,
                    ),
                  ),
                if (m.status == MailStatus.draft ||
                    m.status == MailStatus.logged)
                  TapishIconButton(
                    icon: TapishIcons.trash,
                    label: s.deleteMessage,
                    onPressed: () => _delete(changes),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// MAIL-05: a call, a chat or a marketplace message, noted by hand.
class _LogDialog extends ConsumerStatefulWidget {
  const _LogDialog({
    required this.leadId,
    required this.clientId,
    required this.marketplace,
  });

  final String? leadId;
  final String? clientId;
  final bool marketplace;

  @override
  ConsumerState<_LogDialog> createState() => _LogDialogState();
}

class _LogDialogState extends ConsumerState<_LogDialog> {
  final _body = TextEditingController();
  bool _theirs = true;
  late Channel _channel = widget.marketplace
      ? Channel.marketplace
      : Channel.phone;
  DateTime _day = dayOf(DateTime.now());

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _save(Receiver? person) async {
    final changes = ref.read(mailChangesProvider);
    if (changes == null) return;
    final s = Strings.of(context);
    final now = DateTime.now();
    final at = _day == dayOf(now)
        ? now
        : DateTime(_day.year, _day.month, _day.day, 12);
    await changes.add({
      'lead_id': ?widget.leadId,
      if (widget.leadId == null) 'client_id': ?widget.clientId,
      'direction': _theirs ? 'loggedIn' : 'loggedOut',
      'status': 'logged',
      'channel': _channel.name,
      'other_email': ?person?.email,
      'other_name': person?.name ?? '',
      'body': _body.text.trim(),
      'happened_at': at.toUtc().toIso8601String(),
    });
    if (!mounted) return;
    Navigator.pop(context);
    showTapishSnack(context, s.messageLogged);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final person = receiversOf(
      ref,
      leadId: widget.leadId,
      clientId: widget.clientId,
    ).firstOrNull;
    return TapishDialog(
      title: s.logTitle,
      text: s.logText,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(label: s.logSave, onPressed: () => _save(person)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          for (final theirs in [true, false])
            TapishCheck(
              kind: CheckKind.radio,
              label: theirs ? s.theyWrote : s.iWrote,
              value: _theirs == theirs,
              onChanged: (_) => setState(() => _theirs = theirs),
            ),
          ChoiceField<Channel>(
            label: s.logChannel,
            value: _channel,
            options: {
              for (final channel in Channel.values) channel: channel.word(s),
            },
            onPicked: (channel) => setState(() => _channel = channel),
          ),
          DateField(
            label: s.logWhen,
            value: _day,
            onChanged: (day) => setState(() {
              final today = dayOf(DateTime.now());
              _day = day == null || day.isAfter(today) ? today : day;
            }),
          ),
          TapishField(
            label: s.logWhat,
            controller: _body,
            lines: 4,
            inputFormatters: [LengthLimitingTextInputFormatter(5000)],
          ),
        ],
      ),
    );
  }
}
