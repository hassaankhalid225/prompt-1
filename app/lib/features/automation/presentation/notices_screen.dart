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
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/automation/presentation/automation_words.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The bell with the number of unread notifications.
class NoticeBell extends ConsumerWidget {
  const NoticeBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final unread = ref.watch(unreadNoticesProvider);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        TapishIconButton(
          icon: TapishIcons.bell,
          label: unread == 0 ? s.notifications : s.notificationsUnread(unread),
          onPressed: () => context.go(Routes.notices),
        ),
        if (unread > 0)
          PositionedDirectional(
            top: TapishSpace.s1,
            end: TapishSpace.s1,
            child: IgnorePointer(child: CountBadge(unread)),
          ),
      ],
    );
  }
}

/// NOTIF-01, with the choices of NOTIF-02.
class NoticesScreen extends ConsumerWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final now = DateTime.now();
    final found = ref.watch(noticesProvider);
    final all = [...?found.value]..sort((a, b) => b.at.compareTo(a.at));
    final changes = ref.watch(automationChangesProvider);
    final person = ref.watch(myWorkspaceProvider).value?.person;
    ref.watch(papersProvider);
    final off = {...?(person?['notices_off'] as List?)?.cast<String>()};

    void open(Notice notice) {
      if (changes != null) unawaited(changes.markRead([notice]));
      // Notices about a paper name its number.
      final paper = (ref.read(papersProvider).value ?? const <Paper>[])
          .where(
            (p) =>
                p.number != null &&
                notice.words.split(RegExp('[ :]')).contains(p.number),
          )
          .firstOrNull;
      context.go(
        paper != null && const {'document', 'paid'}.contains(notice.kind)
            ? Routes.paper(paper)
            : notice.kind == 'lead' && notice.leadId == null
            ? switch (notice.words.split(':').first) {
                'held' || 'mails' => Routes.heldItems,
                'forms' => Routes.leadForms,
                _ => Routes.myLeads,
              }
            : notice.kind == 'plan'
            ? Routes.billing
            : notice.kind == 'support'
            ? switch (notice.words.split(':').first) {
                'answered' => Routes.help,
                'asked' || 'ended' => Routes.supportAccess,
                'exported' => Routes.auditLog,
                _ => Routes.settings,
              }
            : notice.kind == 'approval'
            ? Routes.today
            : notice.kind == 'team' && notice.words.startsWith('task:')
            ? Routes.tasks
            : notice.kind == 'team' &&
                  const {
                    'keyMade',
                    'keyGone',
                    'hookStopped',
                    'setupLeft',
                  }.contains(notice.words.split(':').first)
            ? Routes.api
            : notice.kind == 'team' && notice.leadId == null
            ? Routes.team
            : notice.leadId != null
            ? Routes.myLead(notice.leadId!)
            : notice.clientId != null
            ? Routes.client(notice.clientId!)
            : Routes.automations,
      );
    }

    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
      ),
      children: [
        ScreenHeader(title: s.notifications),
        Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TapishSpace.s4,
                children: [
                  if (!found.hasValue)
                    ListSkeleton(label: s.startLoading)
                  else if (all.isEmpty)
                    StateMessage(
                      icon: TapishIcons.bell,
                      title: s.noticesNone,
                      text: s.noticesNoneText,
                    ),
                  if (all.any((n) => !n.read))
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TapishButton(
                        label: s.noticesRead,
                        icon: TapishIcons.check,
                        kind: ButtonKind.secondary,
                        onPressed: changes == null
                            ? null
                            : () => unawaited(changes.markRead(all)),
                      ),
                    ),
                  Column(
                    children: [
                      for (final n in all.take(100))
                        MenuRow(
                          label: noticeWords(s, f, n),
                          icon: switch (n.kind) {
                            'replied' || 'bounced' => TapishIcons.mail,
                            'booked' => TapishIcons.calendar,
                            'lead' => TapishIcons.leads,
                            'approval' => TapishIcons.check,
                            'document' => TapishIcons.contracts,
                            'paid' || 'plan' => TapishIcons.money,
                            'automation' => TapishIcons.automations,
                            'team' => TapishIcons.clients,
                            _ => TapishIcons.bell,
                          },
                          detail: [
                            if (!n.read) s.noticeUnread,
                            momentWords(s, f, n.at, now),
                          ].join(' · '),
                          onPressed: () => open(n),
                        ),
                    ],
                  ),
                  if (person != null)
                    SettingsSection(
                      title: s.noticeKinds,
                      text: s.noticeKindsText,
                      children: [
                        for (final (kind, words) in [
                          ('lead', s.kindLead),
                          ('replied', s.kindReplied),
                          ('booked', s.kindBooked),
                          ('approval', s.kindApproval),
                          ('document', s.kindDocument),
                          ('paid', s.kindPaid),
                          ('words', s.kindWords),
                          ('bounced', s.kindBounced),
                          ('automation', s.kindAutomation),
                          ('team', s.noticeKindTeam),
                        ])
                          TapishCheck(
                            kind: CheckKind.toggle,
                            label: words,
                            value: !off.contains(kind),
                            onChanged: (on) => saveTap(
                              context,
                              ref.read(myWorkspaceProvider.notifier).setPerson({
                                'notices_off': on
                                    ? ([...off]..remove(kind))
                                    : [...off, kind],
                              }),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// SHELL-02: the places that have no room in the bar of a phone.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
      ),
      children: [
        ScreenHeader(title: s.more),
        for (final (name, line, icon, path) in [
          (s.clients, s.moreClients, TapishIcons.clients, Routes.clients),
          (
            s.documentsPlace,
            s.moreDocuments,
            TapishIcons.contracts,
            Routes.documents,
          ),
          (
            s.projectsPlace,
            s.moreProjects,
            TapishIcons.projects,
            Routes.projects,
          ),
          (s.calendar, s.moreCalendar, TapishIcons.calendar, Routes.calendar),
          (
            s.analytics,
            s.moreAnalytics,
            TapishIcons.analytics,
            Routes.analytics,
          ),
          (
            s.assistant,
            s.assistantLine,
            TapishIcons.assistant,
            Routes.assistant,
          ),
          (
            s.automations,
            s.automationsLine,
            TapishIcons.automations,
            Routes.automations,
          ),
          (s.settings, s.moreSettings, TapishIcons.settings, Routes.settings),
        ])
          if (path != Routes.assistant ||
              ref.watch(featureProvider(Feature.assistant)))
            MenuRow(
              label: name,
              detail: line,
              icon: icon,
              onPressed: () => context.go(path),
            ),
      ],
    );
  }
}
