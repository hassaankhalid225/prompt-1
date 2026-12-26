import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paper/paper.dart' show fileName;
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/papers/data/memory_papers.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/content_editor.dart';
import 'package:tapish/features/papers/presentation/paper_editor.dart';
import 'package:tapish/features/papers/presentation/paper_parts.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/papers/presentation/payment_dialog.dart';
import 'package:tapish/features/papers/presentation/send_paper.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/settings/presentation/data_screen.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum _More { copy, takeBack, cancel, linkOff, linkOn, linkReset, delete }

/// PROP-06, CON-05 and INV-05: one paper, what happened to it and what comes
/// next.
class PaperDetail extends ConsumerStatefulWidget {
  const PaperDetail(
    this.id, {
    required this.kind,
    super.key,
    this.send = false,
  });

  final String id;
  final PaperKind kind;

  /// Whether the way to send it opens at once.
  final bool send;

  @override
  ConsumerState<PaperDetail> createState() => _PaperDetailState();
}

class _PaperDetailState extends ConsumerState<PaperDetail> {
  bool _asked = false;
  bool _busy = false;

  /// Runs what needs the server and says what went wrong.
  Future<bool> _try(Future<String?> Function() work) async {
    final s = Strings.of(context);
    setState(() => _busy = true);
    String? error;
    try {
      final refused = await work();
      if (refused != null) error = paperRefused(s, refused) ?? s.somethingWrong;
    } on SyncFailure catch (failure) {
      error = failure is NoConnection ? s.sendOffline : s.somethingWrong;
    }
    if (!mounted) return false;
    setState(() => _busy = false);
    if (error != null) showTapishSnack(context, error);
    return error == null;
  }

  Future<void> _send(String id) async {
    final p = await ref.read(paperChangesProvider)?.read(id);
    if (p == null || !p.isDraft || !mounted) return;
    // A prepared contract gets its usual parts in the editor, where they are
    // read before anything is sent.
    if (p.kind == PaperKind.contract &&
        jsonList(p.content['sections']).isEmpty) {
      return context.go(Routes.editPaper(p));
    }
    await showTapishDialog<void>(context, (_) => SendPaper(p));
  }

  Future<String?> _address(Paper p) async {
    final site = papersSite(demo: ref.read(demoProvider));
    final key = await ref.read(paperChangesProvider)!.key(p.id);
    return site == null || key == null ? null : '$site/${pageOf(p.kind)}/$key';
  }

  Future<void> _copyLink(Paper p) => _try(() async {
    final s = Strings.of(context);
    final address = await _address(p);
    if (address == null) return 'site';
    await Clipboard.setData(ClipboardData(text: address));
    if (mounted) showTapishSnack(context, s.linkCopied);
    return null;
  });

  Future<void> _openPage(Paper p) => _try(() async {
    final address = await _address(p);
    if (address == null) return 'site';
    await ref.read(openLinkProvider)(Uri.parse(address));
    return null;
  });

  Json _look(Paper p, Client? client, MyLead? lead) =>
      p.frozen ??
      draftView(
        kind: p.kind,
        title: p.title,
        number: p.number,
        currency: p.currency,
        content: p.content,
        ends: p.endsOn,
        workspace: ref.read(myWorkspaceProvider).value?.workspace ?? const {},
        client: client?.fields,
        leadName: lead == null ? null : clientOf(lead),
      );

  Future<void> _pdf(Paper p, Json look) => _try(() async {
    final changes = ref.read(paperChangesProvider)!;
    // The copy with the signatures is the one that the server keeps.
    if (p.status == PaperStatus.complete) {
      final key = await changes.key(p.id);
      final copy = key == null ? null : changes.signedCopy(key);
      if (copy != null) {
        await ref.read(openLinkProvider)(copy);
        return null;
      }
    }
    final printer = await ref.read(paperPrinterProvider.future);
    final json = {
      ...look,
      if (p.status == PaperStatus.cancelled) 'mark': 'void',
    };
    final to = (look['to'] as Json?)?['name'] as String? ?? '';
    await ref.read(saveFileProvider)(
      fileName(p.number ?? p.kind.name, to, version: p.sentVersion),
      await printer.print(
        json,
        record: p.status == PaperStatus.complete ? changes.record(p.id) : null,
      ),
      'application/pdf',
    );
    return null;
  });

  Future<bool> _sure(String title, String text, String yes) async {
    final s = Strings.of(context);
    return await showTapishDialog<bool>(
          context,
          (context) => TapishDialog(
            title: title,
            text: text,
            actions: [
              TapishButton(
                label: s.cancel,
                kind: ButtonKind.ghost,
                onPressed: () => Navigator.pop(context, false),
              ),
              TapishButton(
                label: yes,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _more(Paper p) async {
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    final changes = ref.read(paperChangesProvider)!;
    final action = await showTapishDialog<_More>(
      context,
      (context) => TapishDialog(
        title: paperName(s, p),
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Column(
          children: [
            for (final (action, label, icon, shown) in [
              (_More.copy, s.makeCopy, TapishIcons.copy, true),
              (_More.takeBack, s.takeBack, TapishIcons.undo, p.canTakeBack),
              (_More.cancel, s.makeVoid, TapishIcons.reject, p.canVoid),
              (
                _More.linkOff,
                s.linkTurnOff,
                TapishIcons.lock,
                !p.isDraft && p.linkOn,
              ),
              (
                _More.linkOn,
                s.linkTurnOn,
                TapishIcons.link,
                !p.isDraft && !p.linkOn,
              ),
              (_More.linkReset, s.linkMakeNew, TapishIcons.retry, !p.isDraft),
              (_More.delete, s.deleteDraft, TapishIcons.trash, p.canDelete),
            ])
              if (shown)
                MenuRow(
                  label: label,
                  icon: icon,
                  onPressed: () => Navigator.pop(context, action),
                ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _More.copy:
        final id = await changes.add({
          'kind': p.kind.name,
          'title': p.title,
          'currency': p.currency,
          'content': {...p.content}
            ..remove('deducts')
            ..remove('is_deposit'),
          'client_id': ?p.clientId,
          'lead_id': ?p.leadId,
          'project_id': ?p.projectId,
          'days': ?p.days,
        });
        router.go(Routes.paperOf(p.kind, id));
        if (mounted) showTapishSnack(context, s.copyMade);
      case _More.takeBack:
        if (!await _sure(s.takeBackTitle, s.takeBackText, s.takeBack)) return;
        if (await _try(() => changes.change(p.id, PaperAction.takeBack))) {
          router.go(Routes.editPaper(p));
        }
      case _More.cancel:
        if (!await _sure(
          s.makeVoidTitle(p.number!),
          s.makeVoidText,
          s.makeVoid,
        )) {
          return;
        }
        await _try(() => changes.change(p.id, PaperAction.cancel));
      case _More.linkOff:
        await _try(() => changes.change(p.id, PaperAction.linkOff));
      case _More.linkOn:
        await _try(() => changes.change(p.id, PaperAction.linkOn));
      case _More.linkReset:
        if (!await _sure(s.linkNewTitle, s.linkNewText, s.linkMakeNew)) return;
        await _try(() => changes.change(p.id, PaperAction.linkReset));
      case _More.delete:
        await changes.remove(p.id);
        if (mounted) {
          showTapishSnack(
            context,
            s.draftDeleted,
            action: s.undo,
            onAction: () async {
              await changes.bringBack(p.id);
              router.go(Routes.paper(p));
            },
          );
        }
        router.go(Routes.papers(p.kind));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final all = ref.watch(papersProvider);
    final p = all.value?.where((p) => p.id == widget.id).firstOrNull;
    if (p == null) {
      return PaperPage(
        title: widget.kind.title(s),
        back: Routes.papers(widget.kind),
        main: [
          if (all.hasValue)
            StateMessage(icon: widget.kind.icon, title: s.paperGone)
          else if (all.hasError)
            StateMessage(
              icon: TapishIcons.error,
              title: s.couldNotLoad,
              action: s.tryAgain,
              onAction: () => ref.invalidate(papersProvider),
            )
          else
            ListSkeleton(label: s.startLoading),
        ],
      );
    }
    // Loaded before a button needs it.
    ref
      ..watch(paperSettingsProvider)
      ..watch(myWorkspaceProvider);
    final changes = ref.watch(paperChangesProvider);
    if (widget.send && !_asked && p.isDraft && changes != null) {
      _asked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_send(p.id));
      });
    }
    final client = (ref.watch(clientsProvider).value ?? const <Client>[])
        .where((c) => c.id == p.clientId)
        .firstOrNull;
    final lead = (ref.watch(myLeadsProvider).value ?? const <MyLead>[])
        .where((l) => l.id == p.leadId)
        .firstOrNull;
    final project = (ref.watch(projectsProvider).value ?? const <Project>[])
        .where((x) => x.id == p.projectId)
        .firstOrNull;
    final next = [
      for (final other in all.requireValue)
        if (other.fromId == p.id || other.id == p.fromId) other,
    ];
    final events = ref.watch(eventsOfProvider(p.id));
    final payments = ref.watch(paymentsOfProvider(p.id));
    final look = _look(p, client, lead);
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    final body = TapishType.body.copyWith(color: c.ink);
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final demo = ref.watch(demoProvider);
    final server = ref.watch(papersServerProvider);
    final ready = changes != null && !_busy;

    TapishButton button(
      String label,
      TapishIconData icon,
      VoidCallback work, {
      bool main = false,
    }) => TapishButton(
      label: label,
      icon: icon,
      kind: main ? ButtonKind.primary : ButtonKind.secondary,
      onPressed: ready ? work : null,
    );
    final view = PaperView(look);
    return PaperPage(
      title: p.title.isEmpty ? paperName(s, p) : p.title,
      back: Routes.papers(p.kind),
      actions: [
        if (ref.watch(featureProvider(Feature.assistant)))
          TapishIconButton(
            icon: TapishIcons.assistant,
            label: s.astAsk,
            onPressed: () => context.go(Routes.askAbout('paper', p.id)),
          ),
        TapishIconButton(
          icon: TapishIcons.more,
          label: s.moreFor(paperName(s, p)),
          onPressed: ready ? () => _more(p) : null,
        ),
      ],
      side: wide ? view : null,
      main: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s1,
          children: [
            Text(
              [
                paperName(s, p),
                ?client?.name ?? (lead == null ? null : clientOf(lead)),
              ].join(' · '),
              style: body,
            ),
            Text(
              f.money(p.amount),
              style: TapishType.titleLg.copyWith(color: c.ink),
            ),
            Wrap(
              spacing: TapishSpace.s3,
              runSpacing: TapishSpace.s1,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PaperTag(p.status),
                if (paperDay(s, f, p) case final day?) Text(day, style: small),
                if (p.takesPayment && p.paidMinor > 0 && p.balance.minor > 0)
                  Text(s.stillOpen(f.money(p.balance)), style: small),
              ],
            ),
          ],
        ),
        if (p.status == PaperStatus.signed)
          TapishBanner(
            icon: TapishIcons.signature,
            title: s.yourTurnTitle(p.toName),
            text: s.yourTurnText,
          ),
        if (!p.isDraft && !p.linkOn)
          TapishBanner(icon: TapishIcons.lock, title: s.linkIsOff),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            if (p.isDraft) ...[
              button(
                s.checkAndSend,
                TapishIcons.send,
                () => _send(p.id),
                main: true,
              ),
              button(
                s.changeIt,
                TapishIcons.edit,
                () => context.go(Routes.editPaper(p)),
              ),
            ],
            if (p.status == PaperStatus.signed)
              button(s.signIt, TapishIcons.signature, () async {
                final done = await showTapishDialog<bool>(
                  context,
                  (_) => SignDialog(p),
                );
                if ((done ?? false) && context.mounted) {
                  showTapishSnack(context, s.contractDone);
                }
              }, main: true),
            if (p.takesPayment)
              button(
                s.recordPayment,
                TapishIcons.money,
                () => showTapishDialog<void>(
                  context,
                  (_) => PaymentDialog(
                    p,
                    left: p.balance.minor,
                    method: client?.payMethod,
                  ),
                ),
                main: p.isOut,
              ),
            if (!p.isDraft &&
                p.linkOn &&
                p.status != PaperStatus.cancelled) ...[
              button(s.copyLink, TapishIcons.link, () => _copyLink(p)),
              if (!demo)
                button(s.openPage, TapishIcons.external, () => _openPage(p)),
            ],
            button(s.downloadPdf, TapishIcons.download, () => _pdf(p, look)),
          ],
        ),
        if (demo && server is MemoryPapers && !p.isDraft && !p.isOver)
          _PlayClient(
            p,
            onStep: (step) async {
              server.play(p.id, step);
              await ref.read(deviceProvider)?.engine.sync();
              if (!context.mounted) return;
              if (step == ClientStep.accept) {
                showTapishSnack(context, s.playedAccept);
              }
            },
          ),
        if (next.isNotEmpty || project != null || client != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DocHeading(s.belongsTogether),
              for (final other in next)
                MenuRow(
                  label: [other.kind.title(s), ?other.number].join(' '),
                  icon: other.kind.icon,
                  detail: '${other.status.word(s)} · ${f.money(other.amount)}',
                  onPressed: () => context.go(Routes.paper(other)),
                ),
              if (project != null)
                MenuRow(
                  label: project.name,
                  icon: TapishIcons.projects,
                  detail: s.projectWord,
                  onPressed: () => context.go(Routes.project(project.id)),
                ),
              if (client != null)
                MenuRow(
                  label: client.name,
                  icon: TapishIcons.clients,
                  detail: s.client,
                  onPressed: () => context.go(Routes.client(client.id)),
                ),
            ],
          ),
        if (payments.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DocHeading(s.paymentsTitle),
              for (final pay in payments)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [
                          switch (pay.kind) {
                            PaymentKind.payment => s.payKindPayment,
                            PaymentKind.refund => s.payKindRefund,
                            PaymentKind.writeOff => s.payKindWriteOff,
                          },
                          f.money(Money(pay.minor, p.currency)),
                          f.day(pay.paidOn),
                          ?pay.method?.word(s),
                          if (pay.note.isNotEmpty) pay.note,
                        ].join(' · '),
                        style: body,
                      ),
                    ),
                    TapishIconButton(
                      icon: TapishIcons.trash,
                      label: s.removePayment(
                        f.money(Money(pay.minor, p.currency)),
                      ),
                      onPressed: changes == null
                          ? null
                          : () async {
                              await changes.removePayment(pay.id);
                              if (!context.mounted) return;
                              showTapishSnack(
                                context,
                                s.paymentRemoved,
                                action: s.undo,
                                onAction: () =>
                                    changes.bringPaymentBack(pay.id),
                              );
                            },
                    ),
                  ],
                ),
            ],
          ),
        if (events.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DocHeading(s.history),
              for (final event in events)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: TapishSpace.s1),
                  // The time goes below where both don't fit.
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: TapishSpace.s3,
                    children: [
                      Text(eventWords(s, f, event, p), style: body),
                      Text(
                        momentWords(s, f, event.at.toLocal(), DateTime.now()),
                        style: small,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (!wide) ...[DocHeading(s.previewWord), view],
      ],
    );
  }
}

/// Nobody else is in the demo, so the person plays the client too.
class _PlayClient extends StatelessWidget {
  const _PlayClient(this.paper, {required this.onStep});

  final Paper paper;
  final ValueChanged<ClientStep> onStep;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final open = {PaperStatus.sent, PaperStatus.viewed}.contains(paper.status);
    final steps = [
      (ClientStep.open, s.playOpen, paper.viewedAt == null),
      (
        ClientStep.accept,
        s.playAccept,
        open && paper.kind == PaperKind.proposal,
      ),
      (ClientStep.sign, s.playSign, open && paper.kind == PaperKind.contract),
      (ClientStep.saysPaid, s.playPaid, paper.takesPayment),
      (ClientStep.ask, s.playAsk, open),
      (
        ClientStep.decline,
        s.playDecline,
        open && paper.kind != PaperKind.invoice,
      ),
    ].where((step) => step.$3);
    if (steps.isEmpty) return const SizedBox.shrink();
    return TapishBanner(
      icon: TapishIcons.user,
      title: s.playTitle,
      text: s.playText,
      action: Wrap(
        spacing: TapishSpace.s2,
        runSpacing: TapishSpace.s2,
        children: [
          for (final (step, label, _) in steps)
            TapishButton(
              label: label,
              kind: ButtonKind.secondary,
              onPressed: () => onStep(step),
            ),
        ],
      ),
    );
  }
}
