import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/format/web_address.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/boards/presentation/board_words.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/presentation/close_lead.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/snooze.dart';
import 'package:tapish/features/crm/presentation/task_tile.dart';
import 'package:tapish/features/crm/presentation/whatsapp_button.dart';
import 'package:tapish/features/mail/presentation/messages_panel.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/lead_notes.dart';
import 'package:tapish/features/my_leads/presentation/lead_words.dart';
import 'package:tapish/features/papers/presentation/papers_screen.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/scoring/presentation/score_words.dart';
import 'package:tapish/features/studio/presentation/read_with_ai.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/sync/presentation/conflicts.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/assigned.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// "Waiting to sync", on a record that has not been sent.
class WaitingTag extends StatelessWidget {
  const WaitingTag({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: TapishSpace.s1,
      children: [
        TapishIcon(
          TapishIcons.hourglass,
          size: TapishSize.iconSm,
          color: c.ink3,
        ),
        Flexible(
          child: Text(
            Strings.of(context).waitsToSync,
            style: TapishType.caption.copyWith(color: c.ink2),
          ),
        ),
      ],
    );
  }
}

/// LEAD-02 and SCORE-01: one lead of the signed-in person, and why it scored
/// so.
class MyLeadDetail extends ConsumerWidget {
  const MyLeadDetail({required this.lead, super.key, this.onBack});

  final MyLead lead;
  final VoidCallback? onBack;

  Future<void> _delete(BuildContext context, LeadChanges changes) async {
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    await changes.remove(lead.id);
    if (!context.mounted) return;
    showTapishSnack(
      context,
      s.leadDeleted,
      action: s.undo,
      onAction: () async {
        await changes.bringBack(lead.id);
        router.go(Routes.myLead(lead.id));
      },
    );
    router.go(Routes.myLeads);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = Strings.of(context);
    final f = Formats.of(context);
    final changes = ref.watch(leadChangesProvider);
    final crm = ref.watch(crmChangesProvider);
    final now = DateTime.now();
    final goesOn = lead.isNew || lead.stage.isOpen;
    final asleep = goesOn && (lead.snoozedUntil?.isAfter(now) ?? false);
    final client = (ref.watch(clientsProvider).value ?? const <Client>[])
        .where((c) => c.id == lead.clientId)
        .firstOrNull;
    // Why it ended, or what it was won for.
    final ending = [
      if (lead.lostReason case final reason?) lostReasonWords(s, reason),
      if (lead.wonValue case final value?) f.money(value),
      ?lead.closeNote,
    ].join(' · ');
    final age = f.age(s, DateTime.now().difference(lead.addedAt));
    final basis = ref.watch(scoreBasisProvider);
    final score =
        ref.watch(scoresProvider.select((all) => all[lead.id])) ??
        basis.score(lead);
    final words = ScoreWords(s, f, lead.facts, score, basis.rules);
    final budget = lead.budget;
    final signals = lead.client;
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    final holding = words.holdingBack;
    final site = Uri.tryParse(lead.link ?? '')?.host.replaceFirst('www.', '');
    void clearFlag(RedFlag flag, {required bool cleared}) =>
        changes!.edit(lead.id, {
          'cleared_flags': [
            for (final held in lead.clearedFlags)
              if (held != flag.name) held,
            if (cleared) flag.name,
          ],
        });
    // What is known of the client, in the words of the score.
    final history = signals.toJson().isEmpty
        ? null
        : words.full(score.parts[ScorePart.client.index]);
    final details = <(String, String?, String)>[
      (
        s.deadline,
        lead.deadline == null ? null : f.day(lead.deadline!),
        'deadline',
      ),
      (
        s.skillsNeeded,
        lead.skills.isEmpty ? null : lead.skills.join(', '),
        'skills',
      ),
      (s.howKnow, lead.relationship?.word(s), 'relationship'),
      if (lead.company case final company?)
        (s.company, company, 'client_company'),
      if (regions[lead.country] case (final name, _)?)
        (s.country, name, 'client_country'),
      if (history != null) (s.clientHistory, history, 'client_signals'),
      if (lead.email case final email?) (s.email, email, 'client_email'),
      if (lead.phone case final phone?) (s.phone, phone, 'client_phone'),
      if (lead.link case final link?) (s.linkField, link, 'link'),
      if (lead.tags.isNotEmpty) (s.tags, lead.tags.join(', '), 'tags'),
    ];
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [
            s.addedAgo(lead.source.word(s), age),
            ?lead.via,
            ?lead.clientName,
          ].join(' · '),
          style: TapishType.bodySm.copyWith(color: c.ink2),
        ),
        Semantics(
          header: true,
          child: Text(
            lead.title,
            style: TapishType.title.copyWith(color: c.ink),
          ),
        ),
        TabularText(
          budget == null ? s.valueUnknown : budgetWords(s, f, budget),
          style: TapishType.headingSm.copyWith(
            color: budget == null ? c.ink3 : c.ink,
          ),
        ),
        if (budget != null)
          _Mark(
            source: lead.fieldSources['value'],
            doubt: lead.doubts.contains('currency')
                ? s.currencyAssumed(budget.currency)
                : null,
          ),
        if (lead.waiting) ...[
          const SizedBox(height: TapishSpace.s1),
          const WaitingTag(),
        ],
      ],
    );
    return ColoredBox(
      color: c.bg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s1),
            child: Row(
              children: [
                if (onBack != null)
                  TapishIconButton(
                    icon: TapishIcons.chevronStart,
                    label: s.backToLeads,
                    onPressed: onBack,
                  ),
                const Spacer(),
                if (ref.watch(featureProvider(Feature.assistant)))
                  TapishIconButton(
                    icon: TapishIcons.assistant,
                    label: s.astAsk,
                    onPressed: () =>
                        context.go(Routes.askAbout('lead', lead.id)),
                  ),
                TapishIconButton(
                  icon: TapishIcons.edit,
                  label: s.editLead,
                  onPressed: () => context.go(Routes.editLead(lead.id)),
                ),
                TapishIconButton(
                  icon: TapishIcons.trash,
                  label: s.deleteLead,
                  onPressed: changes == null
                      ? null
                      : () => _delete(context, changes),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                TapishSpace.s4,
                TapishSpace.s2,
                TapishSpace.s4,
                MediaQuery.paddingOf(context).bottom + TapishSpace.s8,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: TapishLayout.readingWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (large) ...[
                        title,
                        ScoreMark(score.score),
                      ] else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: TapishSpace.s4,
                          children: [
                            Expanded(child: title),
                            ScoreMark(score.score, size: ScoreSize.hero),
                          ],
                        ),
                      const SizedBox(height: TapishSpace.s4),
                      ScoreScale(score.score),
                      const SizedBox(height: TapishSpace.s5),
                      ConflictBanner(leadId: lead.id),
                      if (lead.marketplace case final name?) ...[
                        TapishBanner(
                          icon: TapishIcons.lock,
                          title: s.marketplaceTitle,
                          text: s.marketplaceText(name),
                        ),
                        const SizedBox(height: TapishSpace.s5),
                      ],
                      if (lead.source == LeadSource.jobBoard) ...[
                        TapishBanner(
                          icon: TapishIcons.search,
                          title: lead.listingClosed
                              ? s.listingClosed
                              : s.listingFrom(lead.via ?? ''),
                          text: lead.listingClosed
                              ? s.listingClosedText(lead.via ?? '')
                              : null,
                          action: lead.link == null
                              ? null
                              : TapishButton(
                                  label: s.listingOpen,
                                  icon: TapishIcons.external,
                                  kind: ButtonKind.secondary,
                                  onPressed: () =>
                                      openListing(context, ref, lead.link!),
                                ),
                        ),
                        const SizedBox(height: TapishSpace.s5),
                      ],
                      if (lead.looksLike case final other?) ...[
                        TapishBanner(
                          icon: TapishIcons.copy,
                          title: s.looksLike,
                          action: Wrap(
                            spacing: TapishSpace.s2,
                            runSpacing: TapishSpace.s2,
                            children: [
                              TapishButton(
                                label: s.openExisting,
                                kind: ButtonKind.secondary,
                                onPressed: () =>
                                    context.go(Routes.myLead(other)),
                              ),
                              TapishButton(
                                label: s.looksNotSame,
                                kind: ButtonKind.ghost,
                                onPressed: () => changes?.edit(lead.id, {
                                  'looks_like': null,
                                }),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: TapishSpace.s5),
                      ],
                      if (lead.addressUnproven && lead.email != null) ...[
                        TapishBanner(
                          icon: TapishIcons.mail,
                          title: s.addressUnproven(lead.email!),
                          text: s.addressUnprovenText,
                          action: TapishButton(
                            label: s.addressRight,
                            kind: ButtonKind.secondary,
                            onPressed: () =>
                                changes?.edit(lead.id, {'address_state': null}),
                          ),
                        ),
                        const SizedBox(height: TapishSpace.s5),
                      ],
                      if (lead.needsDetails) ...[
                        TapishBanner(
                          title: s.needsDetails,
                          text:
                              lead.link != null &&
                                  (lead.captured ?? lead.link) == lead.link
                              ? s.linkNotOpened
                              : s.needsDetailsText,
                          action: TapishButton(
                            label: s.editLead,
                            kind: ButtonKind.secondary,
                            onPressed: () =>
                                context.go(Routes.editLead(lead.id)),
                          ),
                        ),
                        const SizedBox(height: TapishSpace.s5),
                      ],
                      if (asleep) ...[
                        TapishBanner(
                          icon: TapishIcons.snooze,
                          title: s.snoozedUntil(
                            momentWords(
                              s,
                              f,
                              lead.snoozedUntil!.toLocal(),
                              now,
                            ),
                          ),
                          action: TapishButton(
                            label: s.wakeUp,
                            kind: ButtonKind.secondary,
                            onPressed: crm == null
                                ? null
                                : () => crm.snooze(lead.id, null),
                          ),
                        ),
                        const SizedBox(height: TapishSpace.s5),
                      ],
                      StageStepper(lead.stage),
                      if (ending.isNotEmpty)
                        Text(
                          ending,
                          style: TapishType.bodySm.copyWith(color: c.ink2),
                        ),
                      if (ref.watch(teammatesProvider).isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: TapishSpace.s3),
                          child: AssignField(
                            value: lead.assignedTo,
                            onPicked: changes == null
                                ? null
                                : (id) => unawaited(
                                    changes.edit(lead.id, {'assigned_to': id}),
                                  ),
                          ),
                        ),
                      if (client != null)
                        MenuRow(
                          label: client.name,
                          detail: s.client,
                          icon: TapishIcons.clients,
                          onPressed: () => context.go(Routes.client(client.id)),
                        ),
                      const SizedBox(height: TapishSpace.s3),
                      Wrap(
                        spacing: TapishSpace.s2,
                        runSpacing: TapishSpace.s2,
                        children: [
                          TapishButton(
                            label: s.writeProposal,
                            icon: TapishIcons.nib,
                            onPressed: () =>
                                context.go(Routes.proposal(lead.id)),
                          ),
                          TapishButton(
                            label: s.moveTo,
                            kind: ButtonKind.secondary,
                            onPressed: changes == null
                                ? null
                                : () => chooseStage(context, ref, lead),
                          ),
                          if (goesOn && !asleep)
                            TapishButton(
                              label: s.snooze,
                              icon: TapishIcons.snooze,
                              kind: ButtonKind.ghost,
                              onPressed: changes == null
                                  ? null
                                  : () => snoozeLead(context, ref, lead),
                            ),
                        ],
                      ),
                      const SizedBox(height: TapishSpace.s6),
                      if (lead.marketplace == null) ...[
                        PapersPanel(leadId: lead.id),
                        const SizedBox(height: TapishSpace.s6),
                      ],
                      TasksPanel(lead: lead),
                      const SizedBox(height: TapishSpace.s6),
                      MessagesPanel(
                        name: clientOf(lead),
                        leadId: lead.id,
                        canEmail: lead.marketplace == null,
                        canFollowUp: goesOn,
                      ),
                      const SizedBox(height: TapishSpace.s6),
                      Ledger(
                        score: score.score,
                        entries: words.ledger(
                          onFlag: changes == null ? null : clearFlag,
                        ),
                      ),
                      if (score.flagsTotal > 0) ...[
                        const SizedBox(height: TapishSpace.s2),
                        Text(
                          s.sumFlags(score.partsTotal, score.flagsTotal),
                          style: TapishType.bodySm.copyWith(color: c.ink2),
                        ),
                      ],
                      const SizedBox(height: TapishSpace.s6),
                      Semantics(
                        header: true,
                        child: Overline(s.holdsBack, color: c.ink),
                      ),
                      const SizedBox(height: TapishSpace.s2),
                      if (holding.isEmpty)
                        Text(
                          s.nothingHoldsBack,
                          style: TapishType.body.copyWith(color: c.ink2),
                        ),
                      for (final line in holding)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: TapishSpace.s2,
                          ),
                          child: Text(
                            line,
                            style: TapishType.body.copyWith(color: c.ink),
                          ),
                        ),
                      if (ref.watch(myWorkspaceProvider).value?.manages ?? true)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TapishButton(
                            label: s.changeRules,
                            kind: ButtonKind.ghost,
                            onPressed: () => context.go(Routes.scoring),
                          ),
                        ),
                      const SizedBox(height: TapishSpace.s6),
                      Semantics(
                        header: true,
                        child: Overline(s.detailsTitle, color: c.ink),
                      ),
                      const SizedBox(height: TapishSpace.s2),
                      ReadWithAi(lead),
                      for (final (name, value, key) in details)
                        _Detail(
                          name: name,
                          value: value,
                          source: lead.fieldSources[key],
                          doubt: lead.doubts.contains(key) ? s.checkDate : null,
                          copies: const {
                            'client_email', 'client_phone', 'link', //
                          }.contains(key),
                        ),
                      if (whatsAppChat(lead.phone) case final chat?)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: WhatsAppButton(chat),
                        ),
                      if (site != null &&
                          site.isNotEmpty &&
                          WebAddress.isValid(lead.link!)) ...[
                        const SizedBox(height: TapishSpace.s3),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TapishButton(
                            label: s.openSite(lead.marketplace ?? site),
                            icon: TapishIcons.external,
                            kind: ButtonKind.secondary,
                            onPressed: () async {
                              final opened = await ref.read(openLinkProvider)(
                                Uri.parse(lead.link!),
                              );
                              if (!opened && context.mounted) {
                                showTapishSnack(context, s.linkNotShown);
                              }
                            },
                          ),
                        ),
                      ],
                      if (lead.description case final text?) ...[
                        const SizedBox(height: TapishSpace.s6),
                        Semantics(
                          header: true,
                          child: Overline(s.aboutLead, color: c.ink),
                        ),
                        const SizedBox(height: TapishSpace.s2),
                        SelectableText(
                          text,
                          style: TapishType.bodyLg.copyWith(color: c.ink),
                        ),
                      ],
                      if (lead.captured case final text?) ...[
                        const SizedBox(height: TapishSpace.s6),
                        OriginalText(text),
                      ],
                      const SizedBox(height: TapishSpace.s8),
                      LeadNotes(leadId: lead.id),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Who gave a value, when it was not a person, and whether to look at it.
class _Mark extends StatelessWidget {
  const _Mark({required this.source, this.doubt});

  /// "rules", "ai" or a person.
  final Object? source;
  final String? doubt;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final words = [
      if (source == 'rules') s.readByRules,
      if (source == 'ai') s.readByAi,
      ?doubt,
    ];
    return words.isEmpty
        ? const SizedBox.shrink()
        : Text(
            words.join(' · '),
            style: TapishType.caption.copyWith(color: context.colors.ink3),
          );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({
    required this.name,
    required this.value,
    required this.source,
    required this.copies,
    this.doubt,
  });

  final String name;

  /// Null shows "Not stated".
  final String? value;
  final Object? source;
  final bool copies;
  final String? doubt;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final value = this.value;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.rule)),
      ),
      child: Row(
        spacing: TapishSpace.s3,
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: TapishType.caption.copyWith(color: c.ink2)),
                  Text(
                    value ?? s.notStated,
                    style: TapishType.body.copyWith(
                      color: value == null ? c.ink3 : c.ink,
                    ),
                  ),
                  _Mark(source: source, doubt: doubt),
                ],
              ),
            ),
          ),
          if (copies && value != null)
            TapishIconButton(
              icon: TapishIcons.copy,
              label: s.copyItem(name),
              onPressed: () => _copy(context, value),
            ),
        ],
      ),
    );
  }
}

Future<void> _copy(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showTapishSnack(context, Strings.of(context).copied);
}

/// The words exactly as they came in. Addresses in them are not links.
class OriginalText extends StatefulWidget {
  const OriginalText(this.text, {super.key});

  final String text;

  @override
  State<OriginalText> createState() => _OriginalTextState();
}

class _OriginalTextState extends State<OriginalText> {
  /// About what twelve lines hold.
  static const _short = 900;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final lines = widget.text.split('\n');
    final start = lines.take(12).join('\n').characters.take(_short).toString();
    final long = start.length < widget.text.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Overline(s.originalText, color: c.ink)),
        Text(s.originalHelp, style: TapishType.caption.copyWith(color: c.ink3)),
        const SizedBox(height: TapishSpace.s2),
        SelectableText(
          _all || !long ? widget.text : '$start…',
          style: TapishType.bodyLg.copyWith(color: c.ink),
        ),
        const SizedBox(height: TapishSpace.s2),
        Wrap(
          spacing: TapishSpace.s2,
          children: [
            if (long)
              TapishButton(
                label: _all ? s.showLess : s.showAll,
                kind: ButtonKind.secondary,
                onPressed: () => setState(() => _all = !_all),
              ),
            TapishButton(
              label: s.copyText,
              icon: TapishIcons.copy,
              kind: ButtonKind.ghost,
              onPressed: () => _copy(context, widget.text),
            ),
          ],
        ),
      ],
    );
  }
}
