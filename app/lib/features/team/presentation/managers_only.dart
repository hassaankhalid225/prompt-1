import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Says so when a member opens a screen that only managers can use. The
/// server refuses the change in any case.
class ManagersOnly extends ConsumerWidget {
  const ManagersOnly(this.child, {super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(myWorkspaceProvider).value?.manages ?? true
      ? child
      : StateMessage(
          icon: TapishIcons.lock,
          title: Strings.of(context).managersOnly,
        );
}
