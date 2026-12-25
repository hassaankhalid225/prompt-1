import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/settings/presentation/keep_account.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Opens the workspace after signing in and goes to the setup step the person
/// has reached, or to their leads.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final workspace = ref.watch(myWorkspaceProvider);
    if (workspace case AsyncData(:final value)) {
      final step = value.openStep;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.go(step == null ? Routes.myLeads : Routes.setup(step));
      });
    }
    if (workspace.error case DeletionAsked(:final on)) return KeepAccount(on);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: workspace.hasError && !workspace.isLoading
              ? StateMessage(
                  icon: TapishIcons.error,
                  title: s.couldNotLoad,
                  action: s.tryAgain,
                  onAction: () => ref.invalidate(myWorkspaceProvider),
                )
              : SingleChildScrollView(
                  child: ListSkeleton(label: s.startLoading),
                ),
        ),
      ),
    );
  }
}
