import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/sync/presentation/sign_out.dart';
import 'package:tapish/features/sync/presentation/sync_mark.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The account. The rest of SET-02 joins it later in Phase 2.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final account = ref.watch(accountProvider);
    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
      ),
      children: [
        ScreenHeader(
          title: s.account,
          subtitle: account == null ? null : s.signedInAs(account.email),
          mark: const SyncMark(),
        ),
        Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: TapishLayout.dialogWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.all(TapishSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (ref.watch(myWorkspaceProvider).value
                      case final workspace?) ...[
                    Text(
                      workspace.name,
                      style: TapishType.titleSm.copyWith(color: c.ink),
                    ),
                    const SizedBox(height: TapishSpace.s1),
                    Text(switch (workspace.trialDaysLeft(DateTime.now())) {
                      0 => s.trialOver,
                      final days => s.trialLeft(days),
                    }, style: TapishType.body.copyWith(color: c.ink2)),
                    const SizedBox(height: TapishSpace.s6),
                    if (workspace.unfinishedStep case final step?) ...[
                      TapishButton(
                        label: s.finishSetup,
                        large: true,
                        expand: true,
                        onPressed: () => context.go(Routes.setup(step)),
                      ),
                      const SizedBox(height: TapishSpace.s3),
                    ],
                  ],
                  MenuRow(
                    label: s.sync,
                    icon: TapishIcons.sync,
                    onPressed: () => context.go(Routes.sync),
                  ),
                  const SizedBox(height: TapishSpace.s3),
                  TapishButton(
                    label: s.signOut,
                    kind: ButtonKind.secondary,
                    large: true,
                    expand: true,
                    onPressed: () => signOutHere(context, ref),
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
