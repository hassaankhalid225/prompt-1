import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PROF-01: what Tapish knows about the person's work.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final workspace = ref.watch(myWorkspaceProvider).value;
    return SettingsPage(
      title: s.profile,
      text: s.profileText,
      children: [
        if (workspace == null)
          ListSkeleton(label: s.startLoading)
        else
          Column(
            spacing: TapishSpace.s1,
            children: [
              MenuRow(
                label: s.profileAbout,
                icon: TapishIcons.user,
                detail: [
                  if (workspace.fact(FactKind.role) case final role?) role.name,
                  s.profileLine(
                    workspace.all(FactKind.skill).length,
                    workspace.all(FactKind.service).length,
                  ),
                ].join(' · '),
                onPressed: () => context.go(Routes.profilePart('about')),
              ),
              MenuRow(
                label: s.profileRates,
                icon: TapishIcons.money,
                detail: switch ([
                  if (workspace.fact(FactKind.hourlyRate) case final rate?)
                    s.anHour(f.money(rate.amount)),
                  if (workspace.fact(FactKind.minimumProject) case final least?)
                    s.fromAmount(f.money(least.amount)),
                ]) {
                  [] => s.notSet,
                  final parts => parts.join(' · '),
                },
                onPressed: () => context.go(Routes.profilePart('rates')),
              ),
              MenuRow(
                label: s.workProof,
                icon: TapishIcons.briefcase,
                detail: s.workLine(
                  workspace.all(FactKind.result).length,
                  workspace.all(FactKind.client).length,
                ),
                onPressed: () => context.go(Routes.profilePart('work')),
              ),
              MenuRow(
                label: s.profileSources,
                icon: TapishIcons.leads,
                detail: s.placesCount(
                  workspace.origins.where((held) => held != 'other').length,
                ),
                onPressed: () => context.go(Routes.profilePart('sources')),
              ),
            ],
          ),
      ],
    );
  }
}
