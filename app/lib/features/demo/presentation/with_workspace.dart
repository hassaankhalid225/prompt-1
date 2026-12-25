import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/domain/workspace.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The loading and error states that every demo screen shares.
class WithWorkspace extends ConsumerWidget {
  const WithWorkspace({required this.builder, super.key});

  final Widget Function(BuildContext context, Workspace workspace) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return switch (ref.watch(workspaceProvider)) {
      AsyncValue(:final value?) => builder(context, value),
      AsyncError() => StateMessage(
        icon: TapishIcons.error,
        title: s.demoFailed,
        action: s.tryAgain,
        onAction: () => ref.invalidate(workspaceProvider),
      ),
      _ => SingleChildScrollView(child: ListSkeleton(label: s.demoLoading)),
    };
  }
}
