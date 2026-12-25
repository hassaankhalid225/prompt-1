import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/sync/data/device_holder.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/data/workspace_copy.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The data on this device of an account that is not the signed-in one.
class LeftBehindNotifier extends Notifier<LeftBehind?> {
  @override
  LeftBehind? build() {
    final left = DeviceHolder(ref.watch(preferencesProvider)).read();
    final account = ref.watch(accountProvider.select((a) => a?.id));
    return left == null || left.accountId == account ? null : left;
  }

  /// Someone else is signed in, and changes of the other account are here.
  bool get blocks =>
      ref.read(accountProvider) != null &&
      state != null &&
      state!.changes > 0 &&
      !state!.tooOld;

  /// Removes everything the other account left on this device.
  Future<void> remove() async {
    final left = state;
    if (left == null) return;
    final preferences = ref.read(preferencesProvider);
    final store = LocalStore(
      ref.read(openDatabaseProvider)('tapish-${left.accountId}'),
    );
    await store.wipe();
    await store.close();
    await WorkspaceCopy(preferences, left.accountId).remove();
    await DeviceHolder(preferences).forget();
    if (ref.mounted) state = null;
  }
}

final NotifierProvider<LeftBehindNotifier, LeftBehind?> leftBehindProvider =
    NotifierProvider<LeftBehindNotifier, LeftBehind?>(LeftBehindNotifier.new);

/// Shown to a person who signs in while another account still has unsent
/// changes on this device. It does not say whose they are.
class OtherChangesScreen extends ConsumerWidget {
  const OtherChangesScreen({super.key});

  Future<void> _discard(BuildContext context, WidgetRef ref, int count) async {
    final sure = await showTapishDialog<bool>(context, (context) {
      final s = Strings.of(context);
      return TapishDialog(
        title: s.loseTitle(count),
        text: s.otherLoseText,
        actions: [
          TapishButton(
            label: s.goBack,
            kind: ButtonKind.secondary,
            onPressed: () => Navigator.pop(context),
          ),
          TapishButton(
            label: s.discardTheirs,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      );
    });
    if (sure != true) return;
    await ref.read(leftBehindProvider.notifier).remove();
    if (context.mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final count = ref.watch(leftBehindProvider)?.changes ?? 0;
    return AuthPage(
      title: s.otherTitle(count),
      text: s.otherText,
      children: [
        TapishButton(
          label: s.otherSignIn,
          large: true,
          expand: true,
          onPressed: () => ref.read(authServiceProvider)!.signOut(),
        ),
        const SizedBox(height: TapishSpace.s3),
        TapishButton(
          label: s.discardTheirs,
          kind: ButtonKind.secondary,
          large: true,
          expand: true,
          onPressed: () => _discard(context, ref, count),
        ),
      ],
    );
  }
}
