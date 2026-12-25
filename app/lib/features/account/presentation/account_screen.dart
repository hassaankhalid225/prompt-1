import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The account. The rest of SET-02 joins it later in Phase 2.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final account = ref.watch(accountProvider);
    return AuthPage(
      title: s.account,
      text: account == null ? null : s.signedInAs(account.email),
      children: [
        if (ref.watch(myWorkspaceProvider).value case final workspace?) ...[
          Text(
            workspace.name,
            style: TapishType.titleSm.copyWith(color: context.colors.ink),
          ),
          const SizedBox(height: TapishSpace.s1),
          Text(switch (workspace.trialDaysLeft(DateTime.now())) {
            0 => s.trialOver,
            final days => s.trialLeft(days),
          }, style: TapishType.body.copyWith(color: context.colors.ink2)),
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
        TapishButton(
          label: s.signOut,
          kind: ButtonKind.secondary,
          large: true,
          expand: true,
          onPressed: () async {
            final router = GoRouter.of(context);
            await ref.read(authServiceProvider)?.signOut();
            router.go(Routes.signedOut);
          },
        ),
      ],
    );
  }
}
