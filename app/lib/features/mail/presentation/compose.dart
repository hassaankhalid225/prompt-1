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
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/mail_words.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Somebody who can be written to.
typedef Receiver = ({String email, String name});

/// Who can be written to about a lead or a client, the likeliest first.
List<Receiver> receiversOf(WidgetRef ref, {String? leadId, String? clientId}) {
  final lead = (ref.watch(myLeadsProvider).value ?? const <MyLead>[])
      .where((l) => l.id == leadId)
      .firstOrNull;
  final client = clientId ?? lead?.clientId;
  final found = <String, Receiver>{};
  void add(String? email, String? name) {
    final clean = email?.trim().toLowerCase() ?? '';
    if (clean.isNotEmpty) {
      found.putIfAbsent(clean, () => (email: clean, name: name ?? ''));
    }
  }

  add(lead?.email, lead?.clientName);
  if (client != null) {
    for (final person in ref.watch(contactsOfProvider(client))) {
      add(person.email, person.name);
    }
  }
  return found.values.toList();
}

/// MAIL-02. Writes an email about a lead or a client.
Future<void> showCompose(
  BuildContext context, {
  String? leadId,
  String? clientId,
  Message? draft,
  Message? answers,
}) => showTapishDialog<void>(
  context,
  (_) => ComposeDialog(
    leadId: leadId ?? draft?.leadId ?? answers?.leadId,
    clientId: clientId ?? draft?.clientId ?? answers?.clientId,
    draft: draft,
    answers: answers,
  ),
);

enum _When { now, tomorrow, later }

class ComposeDialog extends ConsumerStatefulWidget {
  const ComposeDialog({
    super.key,
    this.leadId,
    this.clientId,
    this.draft,
    this.answers,
  });

  final String? leadId;
  final String? clientId;
  final Message? draft;

  /// The email that this one is an answer to.
  final Message? answers;

  @override
  ConsumerState<ComposeDialog> createState() => _ComposeDialogState();
}

class _ComposeDialogState extends ConsumerState<ComposeDialog> {
  late final _subject = TextEditingController(
    text: widget.draft?.subject ?? _answerSubject(),
  );
  late final _body = TextEditingController(text: widget.draft?.body);
  late final _other = TextEditingController(
    text: widget.draft?.email ?? widget.answers?.email,
  );
  late String? _id = widget.draft?.id;

  /// Null: the address that is typed.
  Receiver? _to;
  bool _typed = false;
  bool _started = false;
  _When _when = _When.now;
  DateTime? _day;
  int _minutes = 10 * 60;
  bool _busy = false;
  String? _error;
  bool _postal = false;
  WriteReason? _why;

  /// What the server wants the person to look at before the first email.
  MailAnswer? _review;

  String? _answerSubject() {
    final subject = widget.answers?.subject;
    if (subject == null) return null;
    return RegExp('^re:', caseSensitive: false).hasMatch(subject)
        ? subject
        : 'Re: $subject';
  }

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    _other.dispose();
    super.dispose();
  }

  String get _name =>
      _to?.name ?? widget.draft?.name ?? widget.answers?.name ?? '';

  Map<String, Object?> get _fields => {
    'other_email': (_to?.email ?? _other.text).trim().toLowerCase(),
    'other_name': _name,
    'subject': _subject.text.trim(),
    'body': _body.text.trimRight(),
  };

  Future<String> _store(MailChanges changes) async {
    if (_id case final id?) {
      await changes.edit(id, _fields);
      return id;
    }
    return _id = await changes.add({
      'lead_id': ?widget.leadId,
      if (widget.leadId == null) 'client_id': ?widget.clientId,
      ..._fields,
    });
  }

  DateTime? _time() {
    final now = DateTime.now();
    return switch (_when) {
      _When.now => null,
      _When.tomorrow => DateTime(now.year, now.month, now.day + 1, 10),
      _When.later => switch (_day) {
        final day? => DateTime(
          day.year,
          day.month,
          day.day,
          _minutes ~/ 60,
          _minutes % 60,
        ),
        // The past is refused with the right words.
        null => DateTime(2000),
      },
    };
  }

  Future<void> _send({bool confirmed = false}) async {
    final changes = ref.read(mailChangesProvider);
    if (changes == null || _busy) return;
    final s = Strings.of(context);
    final f = Formats.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _postal = false;
    });
    final at = _time();
    late MailAnswer answer;
    try {
      final id = await _store(changes);
      answer = await changes.send(id, confirmed: confirmed, why: _why, at: at);
    } on NoConnection {
      answer = MailAnswer.refused('offline');
    } on SyncFailure {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = s.somethingWrong;
        });
      }
      return;
    }
    if (!mounted) return;
    final refused = answer.refused;
    if (refused == null) {
      final id = _id!;
      Navigator.pop(context);
      showTapishSnack(
        context,
        at == null
            ? s.mailGoing(_name.isEmpty ? '${_fields['other_email']}' : _name)
            : s.mailScheduled(momentWords(s, f, at, DateTime.now())),
        action: s.undo,
        onAction: () => unawaited(changes.stop(id)),
      );
      return;
    }
    setState(() {
      _busy = false;
      if (refused == 'review' || refused == 'why') {
        _review = answer;
      } else {
        _review = null;
        _error = refusedWords(s, f, answer);
        _postal = refused == 'noPostalAddress';
      }
    });
  }

  Future<void> _keep() async {
    final changes = ref.read(mailChangesProvider);
    if (changes == null) return;
    await _store(changes);
    if (!mounted) return;
    Navigator.pop(context);
    showTapishSnack(context, Strings.of(context).draftKept);
  }

  void _use(ReusableText template, String myName, String business) {
    String fill(String text) =>
        fillKnown(text, name: _name, myName: myName, business: business);
    setState(() {
      _typed = true;
      _subject.text = fill(template.subject);
      _body.text = fill(template.body);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final changes = ref.watch(mailChangesProvider);
    final people = receiversOf(
      ref,
      leadId: widget.leadId,
      clientId: widget.clientId,
    );
    if (!_started && ref.watch(myLeadsProvider).hasValue) {
      _started = true;
      final wanted = _other.text.trim().toLowerCase();
      _to = wanted.isEmpty
          ? people.firstOrNull
          : people.where((p) => p.email == wanted).firstOrNull;
    }
    if (_review case final review?) {
      return FirstReview(
        email: '${_fields['other_email']}',
        subject: _subject.text.trim(),
        body: _body.text.trimRight(),
        asksWhy: review.look.isFirst,
        why: _why,
        busy: _busy,
        onWhy: (why) => setState(() => _why = why),
        onBack: () => setState(() => _review = null),
        onSend: () => _send(confirmed: true),
      );
    }
    final templates = [
      for (final text
          in ref.watch(textsProvider).value ?? const <ReusableText>[])
        if (text.isEmail) text,
    ];
    final setup = ref.watch(studioNamesProvider);
    const other = '';
    final tomorrow = DateTime(2000, 1, 1, 10);
    final hasText = _subject.text.isNotEmpty || _body.text.isNotEmpty;
    return TapishDialog(
      title: _name.isEmpty ? s.composeNoName : s.composeTitle(_name),
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
        if (hasText && (_typed || _id == null))
          TapishButton(
            label: s.saveDraft,
            kind: ButtonKind.secondary,
            onPressed: _busy || changes == null ? null : _keep,
          ),
        TapishButton(
          label: _when == _When.now ? s.sendIt : s.scheduleIt,
          icon: TapishIcons.send,
          loading: _busy,
          loadingLabel: s.sendingWord,
          onPressed: _busy || changes == null ? null : _send,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          if (_error case final error?)
            Semantics(
              liveRegion: true,
              child: TapishBanner(
                kind: BannerKind.warning,
                title: error,
                action: _postal
                    ? TapishButton(
                        label: s.addPostal,
                        kind: ButtonKind.secondary,
                        onPressed: () async {
                          final router = GoRouter.of(context);
                          await _keep();
                          router.go(Routes.mail);
                        },
                      )
                    : null,
              ),
            ),
          if (people.isNotEmpty)
            ChoiceField<String>(
              label: s.mailTo,
              value: _to?.email ?? other,
              options: {
                for (final person in people)
                  person.email: person.name.isEmpty
                      ? person.email
                      : '${person.name} · ${person.email}',
                other: s.otherEmail,
              },
              onPicked: (email) => setState(() {
                _typed = true;
                _to = people.where((p) => p.email == email).firstOrNull;
              }),
            ),
          if (_to == null)
            TapishField(
              label: people.isEmpty ? s.mailTo : s.otherEmail,
              controller: _other,
              help: s.mailToHelp,
              keyboard: TextInputType.emailAddress,
              onChanged: (_) => setState(() => _typed = true),
            ),
          if (templates.isNotEmpty && widget.answers == null && !hasText)
            ChoiceField<String>(
              label: s.useTemplate,
              value: null,
              options: {for (final text in templates) text.id: text.name},
              onPicked: (id) => _use(
                templates.firstWhere((t) => t.id == id),
                setup.name,
                setup.business,
              ),
            ),
          TapishField(
            label: s.mailSubject,
            controller: _subject,
            inputFormatters: [
              FilteringTextInputFormatter.singleLineFormatter,
              LengthLimitingTextInputFormatter(200),
            ],
            onChanged: (_) => setState(() => _typed = true),
          ),
          TapishField(
            label: s.mailBody,
            controller: _body,
            lines: 9,
            inputFormatters: [LengthLimitingTextInputFormatter(20000)],
            onChanged: (_) => setState(() => _typed = true),
          ),
          ChoiceField<_When>(
            label: s.whenToSend,
            value: _when,
            options: {
              _When.now: s.sendNow,
              _When.tomorrow: s.sendTomorrow(f.time(tomorrow)),
              _When.later: s.sendLater,
            },
            onPicked: (when) => setState(() => _when = when),
          ),
          if (_when == _When.later) ...[
            DateField(
              label: s.dueDate,
              value: _day,
              onChanged: (day) => setState(() => _day = day),
            ),
            ChoiceField<int>(
              label: s.timeField,
              value: _minutes,
              options: timesOfDay(f),
              onPicked: (minutes) => setState(() => _minutes = minutes),
            ),
          ],
          Text(s.mailHow, style: TapishType.bodySm.copyWith(color: c.ink2)),
        ],
      ),
    );
  }
}

/// Puts the values that are known into a template. The others stay, and the
/// server does not send a text with one of them.
String fillKnown(
  String text, {
  required String name,
  required String myName,
  required String business,
}) {
  final values = {
    'client.name': name,
    'client.first_name': name.split(' ').first,
    'my.name': myName,
    'my.first_name': myName.split(' ').first,
    'my.business_name': business,
  };
  return text.replaceAllMapped(RegExp(r'\{\{\s*([a-z_.]+)\s*\}\}'), (match) {
    final value = values[match[1]] ?? '';
    return value.isEmpty ? match[0]! : value;
  });
}

/// The email as it will arrive.
class MailPreview extends StatelessWidget {
  const MailPreview({
    required this.subject,
    required this.body,
    super.key,
    this.ending = false,
  });

  final String subject;
  final String body;

  /// Whether the postal address and a stop link are added.
  final bool ending;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(TapishSpace.s4),
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        border: Border.all(color: c.rule),
        borderRadius: BorderRadius.circular(TapishRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: TapishSpace.s2,
        children: [
          Text(subject, style: TapishType.headingSm.copyWith(color: c.ink)),
          SelectableText(body, style: TapishType.body.copyWith(color: c.ink)),
          if (ending)
            Text(
              Strings.of(context).followUpEnd,
              style: TapishType.caption.copyWith(color: c.ink3),
            ),
        ],
      ),
    );
  }
}

/// MAIL-03: the whole email once more before somebody gets the first one.
class FirstReview extends StatelessWidget {
  const FirstReview({
    required this.email,
    required this.subject,
    required this.body,
    required this.asksWhy,
    required this.why,
    required this.busy,
    required this.onWhy,
    required this.onBack,
    required this.onSend,
    super.key,
  });

  final String email;
  final String subject;
  final String body;
  final bool asksWhy;
  final WriteReason? why;
  final bool busy;
  final ValueChanged<WriteReason> onWhy;
  final VoidCallback onBack;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return TapishDialog(
      title: s.firstReviewTitle,
      text: s.firstReviewText(email),
      actions: [
        TapishButton(
          label: s.backToWriting,
          kind: ButtonKind.ghost,
          onPressed: busy ? null : onBack,
        ),
        TapishButton(
          label: s.sendThis,
          icon: TapishIcons.send,
          loading: busy,
          loadingLabel: s.sendingWord,
          onPressed: busy || (asksWhy && why == null) ? null : onSend,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          MailPreview(subject: subject, body: body, ending: asksWhy),
          if (asksWhy) ...[
            Semantics(
              header: true,
              child: Text(
                s.whyWrite,
                style: TapishType.headingSm.copyWith(color: c.ink),
              ),
            ),
            for (final reason in WriteReason.values)
              TapishCheck(
                kind: CheckKind.radio,
                label: reason.word(s),
                value: why == reason,
                onChanged: busy ? null : (_) => onWhy(reason),
              ),
            Text(s.lawNote, style: TapishType.bodySm.copyWith(color: c.ink2)),
          ],
        ],
      ),
    );
  }
}

/// A text of a sequence that waits: send it, change it or leave it out.
Future<void> showApproval(BuildContext context, Message message) =>
    showTapishDialog<void>(context, (_) => _Approval(message));

class _Approval extends ConsumerStatefulWidget {
  const _Approval(this.message);

  final Message message;

  @override
  ConsumerState<_Approval> createState() => _ApprovalState();
}

class _ApprovalState extends ConsumerState<_Approval> {
  late final _subject = TextEditingController(text: widget.message.subject);
  late final _body = TextEditingController(text: widget.message.body);
  WriteReason? _why;
  bool _asksWhy = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _do(Future<String?> Function(MailChanges changes) work) async {
    final changes = ref.read(mailChangesProvider);
    if (changes == null || _busy) return;
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      error = await work(changes);
    } on NoConnection {
      error = s.errOffline;
    } on SyncFailure {
      error = s.somethingWrong;
    }
    if (!mounted) return;
    if (error == null) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  Future<String?> _send(MailChanges changes) async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final m = widget.message;
    final subject = _subject.text.trim();
    final body = _body.text.trimRight();
    if (subject != m.subject || body != m.body) {
      await changes.edit(m.id, {'subject': subject, 'body': body});
    }
    // The person reads the whole email here, which is the review.
    final answer = await changes.send(m.id, confirmed: true, why: _why);
    if (!mounted) return null;
    if (answer.refused == 'why') {
      setState(() => _asksWhy = true);
      return s.whyWrite;
    }
    if (answer.refused != null) return refusedWords(s, f, answer);
    Navigator.pop(context);
    showTapishSnack(
      context,
      s.mailGoing(m.who),
      action: s.undo,
      onAction: () => unawaited(changes.stop(m.id)),
    );
    return null;
  }

  Future<String?> _skip(MailChanges changes) async {
    final s = Strings.of(context);
    await changes.skip(widget.message.id);
    if (!mounted) return null;
    Navigator.pop(context);
    showTapishSnack(context, s.approveSkipped);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final m = widget.message;
    return TapishDialog(
      title: s.approveTitle,
      text: [
        '${s.mailTo}: ${m.name.isEmpty ? m.email : '${m.name} · ${m.email}'}',
        if (m.sequenceName case final name?) s.mailBySequence(name),
        if (m.asks != null) asksWords(s, m.asks),
      ].join('\n'),
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.approveSkip,
          icon: TapishIcons.skip,
          kind: ButtonKind.secondary,
          onPressed: _busy ? null : () => _do(_skip),
        ),
        TapishButton(
          label: s.approveYes,
          icon: TapishIcons.send,
          loading: _busy,
          loadingLabel: s.sendingWord,
          onPressed: _busy || (_asksWhy && _why == null)
              ? null
              : () => _do(_send),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          if (_error case final error?)
            Semantics(
              liveRegion: true,
              child: TapishBanner(kind: BannerKind.warning, title: error),
            ),
          TapishField(
            label: s.mailSubject,
            controller: _subject,
            inputFormatters: [
              FilteringTextInputFormatter.singleLineFormatter,
              LengthLimitingTextInputFormatter(200),
            ],
          ),
          TapishField(
            label: s.mailBody,
            controller: _body,
            lines: 10,
            inputFormatters: [LengthLimitingTextInputFormatter(20000)],
          ),
          if (_asksWhy)
            for (final reason in WriteReason.values)
              TapishCheck(
                kind: CheckKind.radio,
                label: reason.word(s),
                value: _why == reason,
                onChanged: (_) => setState(() => _why = reason),
              ),
          Text(s.followUpEnd, style: TapishType.bodySm.copyWith(color: c.ink2)),
        ],
      ),
    );
  }
}
