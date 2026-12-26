import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/platform/app_version.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/billing/presentation/billing_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/settings/presentation/account_settings.dart';
import 'package:tapish/features/settings/presentation/profile_screen.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/sync/presentation/sign_out.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/features/team/presentation/workspaces.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Puts the list of settings beside the open screen on wide windows. Without
/// a screen it shows the list, or the first screen beside it.
class SettingsFrame extends ConsumerWidget {
  const SettingsFrame({required this.path, super.key, this.child});

  final String path;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(demoProvider);
    if (!WindowSize.of(context).twoPane) return child ?? const SettingsHome();
    return Row(
      children: [
        SizedBox(
          width: TapishLayout.thirdPaneWidth,
          child: SettingsHome(
            open: child != null
                ? path
                : demo
                ? Routes.profile
                : Routes.account,
          ),
        ),
        VerticalDivider(width: 1, color: context.colors.rule),
        Expanded(
          child:
              child ?? (demo ? const ProfileScreen() : const AccountSettings()),
        ),
      ],
    );
  }
}

/// SET-01.
class SettingsHome extends ConsumerWidget {
  const SettingsHome({super.key, this.open});

  /// The address of the screen shown beside the list.
  final String? open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final helped = ref.watch(supportServerProvider) != null;
    final supportUntil = ref.watch(roomProvider.select((r) => r.supportUntil));
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final account = ref.watch(accountProvider);
    // The demo has no account, no server and nothing to take away.
    final demo = ref.watch(demoProvider);
    final workspace = ref.watch(myWorkspaceProvider).value;
    final manages = workspace?.manages ?? true;
    final team = ref.watch(teamProvider).value;
    final plan = ref.watch(billingProvider).value;
    final theme = ref.watch(demoSettingsProvider.select((s) => s.theme));

    Widget row(String label, TapishIconData icon, String path, [String? now]) {
      final selected = open?.startsWith(path) ?? false;
      return Semantics(
        selected: open == null ? null : selected,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? c.selectedWash : null,
            borderRadius: BorderRadius.circular(TapishRadius.sm),
          ),
          child: MenuRow(
            label: label,
            icon: icon,
            detail: now,
            onPressed: () => context.go(path),
          ),
        ),
      );
    }

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(
        TapishSpace.s3,
        TapishSpace.s4,
        TapishSpace.s3,
        TapishSpace.s1,
      ),
      child: Semantics(header: true, child: Overline(text, color: c.ink)),
    );

    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
      ),
      children: [
        ScreenHeader(
          title: s.settings,
          subtitle: demo
              ? s.demoSettings
              : account == null
              ? null
              : s.signedInAs(account.email),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (workspace?.unfinishedStep case final step?)
                Padding(
                  padding: const EdgeInsets.all(TapishSpace.s3),
                  child: TapishButton(
                    label: s.finishSetup,
                    large: true,
                    expand: true,
                    onPressed: () => context.go(Routes.setup(step)),
                  ),
                ),
              heading(s.settingsYou),
              if (!demo)
                row(
                  s.account,
                  TapishIcons.user,
                  Routes.account,
                  [
                    if (workspace?.accountName case final name?
                        when name.isNotEmpty)
                      name,
                    ?account?.email,
                  ].join(' · '),
                ),
              if (!demo)
                row(
                  s.security,
                  TapishIcons.lock,
                  Routes.security,
                  s.securityLine,
                ),
              row(
                s.regionFormats,
                TapishIcons.globe,
                Routes.region,
                workspace == null
                    ? null
                    : [
                        ?regions[workspace.region]?.$1,
                        f.day(DateTime.now()),
                        f.decimalSample,
                      ].join(' · '),
              ),
              row(
                s.appearance,
                TapishIcons.eye,
                Routes.appearance,
                switch (theme) {
                  ThemeMode.system => s.followsDevice,
                  ThemeMode.light => s.themeLight,
                  ThemeMode.dark => s.themeDark,
                },
              ),
              row(
                s.notifications,
                TapishIcons.bell,
                Routes.alerts,
                s.alertsLine,
              ),
              if (!demo) row(s.sync, TapishIcons.sync, Routes.sync),
              heading(s.settingsWork),
              row(
                s.profile,
                TapishIcons.briefcase,
                Routes.profile,
                workspace == null
                    ? null
                    : s.profileLine(
                        workspace.all(FactKind.skill).length,
                        workspace.all(FactKind.service).length,
                      ),
              ),
              if (manages)
                row(
                  s.scoringRules,
                  TapishIcons.leads,
                  Routes.scoring,
                  s.rulesLine,
                ),
              if (manages)
                row(
                  s.pipelineSettings,
                  TapishIcons.pipeline,
                  Routes.pipelineSettings,
                  s.pipelineSettingsLine,
                ),
              row(s.waysTitle, TapishIcons.capture, Routes.capture, s.waysLine),
              if (manages)
                row(s.apiTitle, TapishIcons.link, Routes.api, s.apiLine),
              row(
                s.mailSettings,
                TapishIcons.mail,
                Routes.mail,
                s.mailSettingsLine,
              ),
              if (manages)
                row(
                  s.paperSettings,
                  TapishIcons.receipt,
                  Routes.paperSettings,
                  s.paperSettingsLine,
                ),
              row(
                s.calendars,
                TapishIcons.calendar,
                Routes.calendars,
                s.calendarsLine,
              ),
              row(
                s.bookingSettings,
                TapishIcons.calendar,
                Routes.bookingPage,
                s.moreBooking,
              ),
              row(
                s.templates,
                TapishIcons.proposals,
                Routes.templates,
                s.templatesLine,
              ),
              row(
                s.aiSettings,
                TapishIcons.assistant,
                Routes.ai,
                workspace == null
                    ? null
                    : workspace.aiHelp
                    ? s.onWord
                    : s.offWord,
              ),
              heading(
                workspace == null
                    ? s.workspace
                    : s.settingsWorkspace(
                        workspace.name.characters.take(40).toString(),
                      ),
              ),
              if (manages)
                row(
                  s.workspaceDetails,
                  TapishIcons.settings,
                  Routes.workspace,
                  workspace == null
                      ? null
                      : [
                          ?regions[workspace.country]?.$1,
                          workspace.currency,
                        ].join(' · '),
                ),
              row(
                s.team,
                TapishIcons.clients,
                Routes.team,
                team == null
                    ? null
                    : team.onTeam
                    ? s.teamSeats(f.integer(team.used), f.integer(team.seats))
                    : team.role.word(s),
              ),
              row(
                s.billing,
                TapishIcons.money,
                Routes.billing,
                plan == null
                    ? null
                    : plan.isTrial(DateTime.now())
                    ? s.planTrialName
                    : planWord(s, plan.plan),
              ),
              if (manages)
                row(
                  s.auditLog,
                  TapishIcons.proposals,
                  Routes.auditLog,
                  s.auditLine,
                ),
              if (helped && workspace?.role == MemberRole.owner)
                row(
                  s.accessTitle,
                  TapishIcons.eye,
                  Routes.supportAccess,
                  supportUntil == null || supportUntil.isBefore(DateTime.now())
                      ? s.accessLine
                      : s.accessUntil(f.day(supportUntil.toLocal())),
                ),
              if (helped)
                row(s.helpTitle, TapishIcons.help, Routes.help, s.helpLine),
              if (!demo)
                row(s.data, TapishIcons.download, Routes.data, s.dataLine),
              if (!demo)
                MenuRow(
                  label: s.workspaces,
                  icon: TapishIcons.sort,
                  detail: workspace?.name,
                  onPressed: () => showWorkspaces(context),
                ),
              if (!demo)
                Padding(
                  padding: const EdgeInsets.all(TapishSpace.s3),
                  child: TapishButton(
                    label: s.signOut,
                    kind: ButtonKind.secondary,
                    large: true,
                    expand: true,
                    onPressed: () => signOutHere(context, ref),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s3),
                child: Text(
                  s.versionLine(appVersion),
                  style: TapishType.caption.copyWith(color: c.ink3),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
