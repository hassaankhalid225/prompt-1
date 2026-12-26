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
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/compose.dart';
import 'package:tapish/features/mail/presentation/mail_words.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Where the pages of the clients are. Null in an app without an address.
const _first = '{{client.first_name}}';
const _link = '{{paper.link}}';
const _me = '{{my.name}}';

String? papersSite({required bool demo}) =>
    demo ? 'https://demo.example' : siteAddress();

/// PROP-05, CON-04 and INV-04: who gets it, with which words, and once more
/// what it comes to.
class SendPaper extends ConsumerStatefulWidget {
  const SendPaper(this.paper, {super.key});

  final Paper paper;

  @override
  ConsumerState<SendPaper> createState() => _SendPaperState();
}

class _SendPaperState extends ConsumerState<SendPaper> {
  late final Paper _paper = widget.paper;
  final _subject = TextEditingController();
  final _body = TextEditingController();
  late final _other = TextEditingController(text: _paper.toEmail);
  final _signature = TextEditingController();
  Receiver? _to;
  bool _byEmail = true;
  bool _sign = true;
  bool _reminders = true;
  bool _ready = false;
  bool _busy = false;
  WriteReason? _why;
  MailAnswer? _review;
  String? _error;

  @override
  void dispose() {
    for (final text in [_subject, _body, _other, _signature]) {
      text.dispose();
    }
    super.dispose();
  }

  String get _email => (_to?.email ?? _other.text).trim().toLowerCase();

  void _start(List<Receiver> people, PaperSettings settings) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final names = ref.read(studioNamesProvider);
    final wanted = _paper.toEmail;
    final contacts = ref.read(contactsProvider).value ?? const <Contact>[];
    final invoices = contacts
        .where((p) => p.clientId == _paper.clientId && p.getsInvoices)
        .firstOrNull
        ?.email;
    _to =
        people.where((p) => p.email == wanted).firstOrNull ??
        (_paper.kind == PaperKind.invoice
            ? people.where((p) => p.email == invoices).firstOrNull
            : null) ??
        people.firstOrNull;
    if (wanted != null && _to?.email != wanted && people.isNotEmpty) _to = null;
    final now = DateTime.now();
    final due =
        _paper.endsOn ??
        DateTime(now.year, now.month, now.day + (_paper.days ?? settings.days));
    String fill(String text) => fillKnown(
      text
          .replaceAll('{{paper.balance}}', f.money(_paper.amount))
          .replaceAll('{{paper.due}}', f.day(due))
          .replaceAll('{{paper.title}}', _paper.title),
      name: _to?.name.isNotEmpty ?? false ? _to!.name : _paper.toName,
      myName: names.name,
      business: names.business,
    );
    final (subject, body) = switch (_paper.kind) {
      PaperKind.proposal => (
        s.mailProposalSubject('{{paper.title}}'),
        s.mailProposalBody(_first, _link, _me),
      ),
      PaperKind.contract => (
        s.mailContractSubject('{{paper.title}}'),
        s.mailContractBody(_first, _link, _me),
      ),
      PaperKind.invoice => (settings.invoiceSubject, settings.invoiceBody),
    };
    _subject.text = fill(subject);
    _body.text = fill(body);
    _signature.text = names.name;
  }

  Future<void> _send({bool confirmed = false}) async {
    final changes = ref.read(paperChangesProvider);
    if (changes == null || _busy) return;
    final s = Strings.of(context);
    final f = Formats.of(context);
    final contract = _paper.kind == PaperKind.contract;
    setState(() {
      _busy = true;
      _error = null;
    });
    late SentPaper answer;
    try {
      answer = await changes.send(_paper.id, {
        'how': _byEmail ? 'email' : 'link',
        if (_byEmail || contract) 'email': _email,
        'name': _to?.name ?? _paper.toName,
        'subject': _subject.text.trim(),
        'body': _body.text.trimRight(),
        'site': papersSite(demo: ref.read(demoProvider)) ?? '',
        'total': _paper.amount.minor,
        'confirmed': confirmed,
        'why': ?_why?.name,
        if (contract && _sign)
          'signature': {
            'name': _signature.text.trim(),
            'typed': _signature.text.trim(),
          },
        'reminders': _reminders && _paper.kind == PaperKind.invoice,
      });
    } on SyncFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failure is NoConnection ? s.sendOffline : s.somethingWrong;
      });
      return;
    }
    if (!mounted) return;
    final refused = answer.refused;
    if (refused == null) {
      final host = Navigator.of(context).context;
      Navigator.pop(context, answer);
      if (_byEmail) {
        final id = answer.messageId;
        final mail = ref.read(mailChangesProvider);
        if (!host.mounted) return;
        showTapishSnack(
          host,
          s.paperGoing(answer.number, _email),
          action: id == null || mail == null ? null : s.undo,
          onAction: () => unawaited(_stop(host, mail!, changes, id!)),
        );
      } else {
        await Clipboard.setData(ClipboardData(text: answer.link));
        if (host.mounted) {
          showTapishSnack(host, s.paperLinkReady(answer.number));
        }
      }
      return;
    }
    setState(() {
      _busy = false;
      if (refused == 'review' || refused == 'why') {
        _review = answer.mail;
      } else {
        _review = null;
        _error = paperRefused(s, refused) ?? refusedWords(s, f, answer.mail);
      }
    });
  }

  /// Takes the email back, and the paper too where its number allows it.
  Future<void> _stop(
    BuildContext host,
    MailChanges mail,
    PaperChanges changes,
    String id,
  ) async {
    if (!await mail.stop(id)) return;
    if (_paper.kind != PaperKind.invoice) {
      await changes.change(_paper.id, PaperAction.takeBack);
    } else if (host.mounted) {
      showTapishSnack(host, Strings.of(host).invoiceMailStopped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final kind = _paper.kind;
    final people = receiversOf(
      ref,
      leadId: _paper.leadId,
      clientId: _paper.clientId,
    );
    final settings = ref.watch(paperSettingsProvider).value;
    final client = (ref.watch(clientsProvider).value ?? const <Client>[])
        .where((c) => c.id == _paper.clientId)
        .firstOrNull;
    final lead = (ref.watch(myLeadsProvider).value ?? const <MyLead>[])
        .where((l) => l.id == _paper.leadId)
        .firstOrNull;
    if (!_ready && ref.watch(contactsProvider).hasValue) {
      _ready = true;
      _start(people, settings ?? const PaperSettings({}));
    }
    final stops = notReady(_paper, marketplace: client?.marketplace != null);
    if (stops != null) {
      return TapishDialog(
        title: s.notReadyTitle,
        text: paperRefused(s, stops),
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
          TapishButton(
            label: s.changeIt,
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.pop(context);
              router.go(Routes.editPaper(_paper));
            },
          ),
        ],
      );
    }
    if (_review case final review?) {
      return FirstReview(
        email: _email,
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
    const other = '';
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    return TapishDialog(
      title: s.sendPaperTitle(kind.word(s)),
      text: s.sendPaperText(
        client?.name ?? (lead == null ? _paper.toName : clientOf(lead)),
        f.money(_paper.amount),
      ),
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
        TapishButton(
          label: _byEmail ? s.sendIt : s.makeLink,
          icon: _byEmail ? TapishIcons.send : TapishIcons.link,
          loading: _busy,
          loadingLabel: s.sendingWord,
          onPressed: _busy ? null : _send,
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
          TapishSegmented<bool>(
            options: {true: s.byEmail, false: s.byLink},
            value: _byEmail,
            onChanged: (byEmail) => setState(() => _byEmail = byEmail),
          ),
          if (!_byEmail) Text(s.byLinkText, style: small),
          if (_byEmail || kind == PaperKind.contract) ...[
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
                  _to = people.where((p) => p.email == email).firstOrNull;
                }),
              ),
            if (_to == null)
              TapishField(
                label: people.isEmpty ? s.mailTo : s.otherEmail,
                controller: _other,
                keyboard: TextInputType.emailAddress,
              ),
            if (kind == PaperKind.contract) Text(s.signCodeNote, style: small),
          ],
          if (_byEmail) ...[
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
              lines: 9,
              help: s.paperWordsHelp,
              inputFormatters: [LengthLimitingTextInputFormatter(19000)],
            ),
          ],
          if (kind == PaperKind.contract) ...[
            TapishCheck(
              label: s.signNow,
              value: _sign,
              onChanged: (on) => setState(() => _sign = on),
            ),
            if (_sign)
              TapishField(
                label: s.signatureLabel,
                controller: _signature,
                help: s.typedHelp,
                style: TapishType.title.copyWith(color: c.ink),
                inputFormatters: [LengthLimitingTextInputFormatter(120)],
              ),
          ],
          if (kind == PaperKind.invoice && _byEmail)
            TapishCheck(
              label: s.remindLabel,
              value: _reminders,
              onChanged: (on) => setState(() => _reminders = on),
            ),
        ],
      ),
    );
  }
}

/// CON-06: our signature under a contract that the client signed.
class SignDialog extends ConsumerStatefulWidget {
  const SignDialog(this.paper, {super.key});

  final Paper paper;

  @override
  ConsumerState<SignDialog> createState() => _SignDialogState();
}

class _SignDialogState extends ConsumerState<SignDialog> {
  late final _name = TextEditingController(
    text: ref.read(studioNamesProvider).name,
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _sign() async {
    final s = Strings.of(context);
    final changes = ref.read(paperChangesProvider);
    if (changes == null || _busy) return;
    setState(() => _busy = true);
    String? error;
    try {
      final name = _name.text.trim();
      final refused = await changes.change(widget.paper.id, PaperAction.sign, {
        'name': name,
        'typed': name,
      });
      if (refused != null) error = paperRefused(s, refused) ?? s.somethingWrong;
    } on SyncFailure catch (failure) {
      error = failure is NoConnection ? s.sendOffline : s.somethingWrong;
    }
    if (!mounted) return;
    if (error == null) return Navigator.pop(context, true);
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.signTitle(widget.paper.number ?? ''),
      text: s.signText,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.signIt,
          icon: TapishIcons.signature,
          loading: _busy,
          loadingLabel: s.working,
          onPressed: _busy ? null : _sign,
        ),
      ],
      child: TapishField(
        label: s.signatureLabel,
        controller: _name,
        help: s.typedHelp,
        error: _error,
        style: TapishType.title.copyWith(color: context.colors.ink),
        inputFormatters: [LengthLimitingTextInputFormatter(120)],
      ),
    );
  }
}
