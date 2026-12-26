import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/presentation/assistant_words.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/task_tile.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/presentation/compose.dart';
import 'package:tapish/features/mail/presentation/start_sequence.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/presentation/my_leads_screen.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/paper_parts.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/sync/presentation/conflicts.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/assigned.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String greeting(Strings s, String name, int hour) => switch (hour) {
  >= 5 && < 12 when name.isEmpty => s.greetingMorningPlain,
  >= 12 && < 17 when name.isEmpty => s.greetingAfternoonPlain,
  _ when name.isEmpty => s.greetingEveningPlain,
  >= 5 && < 12 => s.greetingMorning(name),
  >= 12 && < 17 => s.greetingAfternoon(name),
  _ => s.greetingEvening(name),
};

/// TODAY-01: what needs the person now.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final now = DateTime.now();
    final workspace = ref.watch(myWorkspaceProvider);
    final leads = ref.watch(myLeadsProvider);
    final tasks = ref.watch(tasksProvider);
    if ((workspace.hasError && !workspace.isLoading) || leads.hasError) {
      return StateMessage(
        icon: TapishIcons.error,
        title: s.couldNotLoad,
        action: s.tryAgain,
        onAction: () => ref
          ..invalidate(myWorkspaceProvider)
          ..invalidate(deviceProvider),
      );
    }
    if (!leads.hasValue || !tasks.hasValue) {
      return SingleChildScrollView(child: ListSkeleton(label: s.startLoading));
    }
    final basis = ref.watch(scoreBasisProvider);
    final scores = ref.watch(scoresProvider);
    final mine = ref.watch(shownToMeProvider);
    final deals = [
      for (final deal in ref.watch(dealsProvider))
        if (mine(deal.lead.assignedTo)) deal,
    ];
    final open =
        tasks.requireValue.where((t) => t.open && mine(t.assignedTo)).toList()
          ..sort(Task.byDue);
    final overdue = open.where((t) => t.isOverdue(now)).toList();
    final today = open.where((t) => t.group(now) == TaskGroup.today).toList();
    final fresh = [
      for (final deal in deals)
        if (deal.lead.isNew && !deal.isSnoozed(now)) deal,
    ];
    final hot = [
      for (final deal in fresh)
        if (HeatBand.of(deal.score) == HeatBand.hot) deal,
    ]..sort((a, b) => b.score - a.score);
    final week = now.subtract(const Duration(days: 7));
    final back = [
      for (final deal in deals)
        if (deal.lead.snoozedUntil case final until?
            when !until.isAfter(now) &&
                until.isAfter(week) &&
                (deal.lead.isNew || deal.lead.stage.isOpen) &&
                !hot.contains(deal))
          deal,
    ]..sort((a, b) => b.lead.snoozedUntil!.compareTo(a.lead.snoozedUntil!));
    final name = (workspace.value?.accountName ?? '').split(' ').first;
    final demo = ref.watch(demoProvider);
    final introSeen = ref.watch(demoSettingsProvider).introSeen;
    final rest = fresh.length - hot.length;
    final going = deals.where((d) => d.lead.stage.isOpen).length;

    Widget row(Deal deal) => LeadRow(
      lead: deal.lead,
      score: scores[deal.lead.id] ?? basis.score(deal.lead),
      rules: basis.rules,
      selected: false,
    );
    final approvals = ref.watch(approvalsProvider);
    final questions = ref.watch(questionsProvider);
    final automation = ref.watch(automationChangesProvider);
    String about(Approval a) =>
        deals.where((d) => d.lead.id == a.leadId).firstOrNull?.lead.title ??
        ref
            .watch(clientsProvider)
            .value
            ?.where((c) => c.id == a.clientId)
            .firstOrNull
            ?.name ??
        '';
    final clientNames = {
      for (final c in ref.watch(clientsProvider).value ?? const <Client>[])
        c.id: c.name,
    };
    final cards = ref.watch(waitingCardsProvider);
    final toSign = [
      for (final p in ref.watch(papersProvider).value ?? const <Paper>[])
        if (p.status == PaperStatus.signed) p,
    ];
    final late = [
      for (final p in ref.watch(papersProvider).value ?? const <Paper>[])
        if (p.status == PaperStatus.overdue) p,
    ]..sort((a, b) => (a.endsOn ?? now).compareTo(b.endsOn ?? now));
    final work = <Widget>[
      _Group(
        title: s.approvals,
        count:
            approvals.length + questions.length + toSign.length + cards.length,
        rows: [
          for (final p in toSign)
            MenuRow(
              label: s.yourTurnTitle(clientNames[p.clientId] ?? p.toName),
              icon: TapishIcons.signature,
              detail: '${p.number} · ${p.title}',
              onPressed: () => context.go(Routes.paper(p)),
            ),
          for (final a in questions)
            if (PaperKind.values.asNameMap()[a.kind] case final kind?)
              MenuRow(
                label: s.questionPaper(kind.word(s), about(a)),
                icon: kind.icon,
                detail: a.title,
                onPressed: () =>
                    context.go(Routes.paperOf(kind, a.subjectId ?? '')),
              )
            else
              MenuRow(
                label: s.questionStart(a.title, about(a)),
                icon: TapishIcons.automations,
                detail: a.madeBy,
                onPressed: () => showStartSequence(
                  context,
                  name: about(a),
                  leadId: a.leadId,
                  clientId: a.clientId,
                  sequenceId: a.subjectId,
                  onRefuse: () =>
                      unawaited(automation?.decide(a.id, 'skipped')),
                ),
              ),
          for (final m in approvals)
            MenuRow(
              label: s.approvalLine(m.who, m.subject),
              icon: TapishIcons.mail,
              detail: m.sequenceName,
              onPressed: () => showApproval(context, m),
            ),
          for (final card in cards)
            MenuRow(
              label: cardTitle(s, Formats.of(context), card),
              icon: TapishIcons.assistant,
              detail: s.cardsWaiting,
              onPressed: () => context.go(Routes.chat(card.chatId)),
            ),
        ],
      ),
      _Group(
        title: s.latePapers,
        count: late.length,
        onAll: late.length > 5 ? () => context.go(Routes.money) : null,
        rows: [
          for (final p in late.take(5))
            PaperRow(
              p,
              key: ValueKey(p.id),
              who: clientNames[p.clientId] ?? p.toName,
            ),
        ],
      ),
      _Group(
        title: s.overdue,
        count: overdue.length,
        padded: true,
        onAll: overdue.length > 5 ? () => context.go(Routes.tasks) : null,
        rows: [
          for (final t in overdue.take(5)) TaskTile(t, key: ValueKey(t.id)),
        ],
      ),
      _Group(
        title: s.dueToday,
        count: today.length,
        padded: true,
        onAll: today.length > 5 ? () => context.go(Routes.tasks) : null,
        rows: [for (final t in today.take(5)) TaskTile(t, key: ValueKey(t.id))],
      ),
    ];
    final found = <Widget>[
      _Group(
        title: s.hotLeads,
        count: hot.length,
        onAll: hot.length > 5 ? () => context.go(Routes.myLeads) : null,
        rows: [
          for (final deal in hot.take(5)) ...[
            row(deal),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TapishSpace.s4,
                TapishSpace.s2,
                TapishSpace.s4,
                TapishSpace.s2,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: s.draftProposal,
                  icon: TapishIcons.nib,
                  kind: ButtonKind.secondary,
                  onPressed: () => context.go(Routes.proposal(deal.lead.id)),
                ),
              ),
            ),
          ],
        ],
      ),
      _Group(
        title: s.backFromSnooze,
        count: back.length,
        rows: [for (final deal in back.take(5)) row(deal)],
      ),
    ];
    final toDo =
        approvals.length +
        questions.length +
        toSign.length +
        cards.length +
        late.length +
        overdue.length +
        today.length;
    final needs = toDo + hot.length + back.length;
    return LayoutBuilder(
      builder: (context, box) {
        final both = toDo > 0 && hot.length + back.length > 0;
        final wide = box.maxWidth >= 760 && both;
        return ListView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s6,
          ),
          children: [
            ScreenHeader(
              title: greeting(s, name, now.hour),
              subtitle: s.thingsNeedYou(needs),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s3,
                children: [
                  if (ref.watch(teamProvider).value?.welcomeBy != null)
                    const WelcomeCard(),
                  if (ref.watch(teammatesProvider).isNotEmpty)
                    const MineSwitch(),
                  if (demo && !introSeen)
                    TapishBanner(
                      title: s.demoIntroTitle,
                      text: s.demoIntro,
                      action: TapishButton(
                        label: s.gotIt,
                        kind: ButtonKind.secondary,
                        onPressed: ref
                            .read(demoSettingsProvider.notifier)
                            .closeIntro,
                      ),
                    ),
                  const ConflictsLine(),
                  Wrap(
                    spacing: TapishSpace.s2,
                    children: [
                      WordChip(
                        text: s.allTasks,
                        icon: TapishIcons.check,
                        onPressed: () => context.go(Routes.tasks),
                      ),
                      if (rest > 0)
                        WordChip(
                          text: s.inboxMore(rest),
                          icon: TapishIcons.leads,
                          onPressed: () => context.go(Routes.myLeads),
                        ),
                      if (going > 0)
                        WordChip(
                          text: s.pipelineOpen(going),
                          icon: TapishIcons.pipeline,
                          onPressed: () => context.go(Routes.pipeline),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (needs == 0)
              StateMessage(
                icon: TapishIcons.today,
                title: leads.requireValue.isEmpty
                    ? s.noLeadsTitle
                    : s.quietTitle,
                text: leads.requireValue.isEmpty ? s.noLeadsText : s.quietText,
                action: s.goToLeads,
                onAction: () => context.go(Routes.myLeads),
              )
            else if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Column(children: work)),
                  Expanded(child: Column(children: found)),
                ],
              )
            else ...[
              ...work,
              ...found,
            ],
          ],
        );
      },
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.count,
    required this.rows,
    this.padded = false,
    this.onAll,
  });

  final String title;
  final int count;
  final bool padded;
  final List<Widget> rows;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) {
    // A group with nothing in it is not shown.
    if (rows.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    const inset = EdgeInsets.symmetric(horizontal: TapishSpace.s4);
    return Padding(
      padding: const EdgeInsets.only(top: TapishSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: inset,
            child: Semantics(
              header: true,
              child: Row(
                spacing: TapishSpace.s2,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: TapishType.heading.copyWith(color: c.ink),
                    ),
                  ),
                  CountBadge(count),
                ],
              ),
            ),
          ),
          const SizedBox(height: TapishSpace.s2),
          Container(
            height: TapishStroke.emphasis,
            margin: inset,
            color: c.ruleInk,
          ),
          if (padded)
            Padding(
              padding: inset,
              child: Column(children: rows),
            )
          else
            ...rows,
          if (onAll != null)
            Padding(
              padding: inset,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: Strings.of(context).showAllCount(count),
                  kind: ButtonKind.ghost,
                  onPressed: onAll,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
