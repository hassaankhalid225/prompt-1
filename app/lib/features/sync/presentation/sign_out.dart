import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/alerts/data/my_alerts.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/sync/data/device_holder.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/workspace/data/workspace_copy.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum _Choice { synced, see, lose }

/// Signs out and leaves nothing of the account on the device. Asks first when
/// changes have not been sent (SYNC-03).
Future<void> signOutHere(BuildContext context, WidgetRef ref) async {
  final router = GoRouter.of(context);
  final device = ref.read(deviceProvider);
  // The screen is gone before everything is done.
  final container = ProviderScope.containerOf(context, listen: false);
  if (device != null && await device.countUnsent() > 0) {
    if (!context.mounted) return;
    final choice = await showTapishDialog<_Choice>(
      context,
      (_) => _SignOutCheck(device),
    );
    if (choice == _Choice.see) return router.go(Routes.sync);
    if (choice == null) return;
  }
  await clearAndSignOut(container);
  router.go(Routes.signedOut);
}

/// Removes everything of the account from this device, unsent or not, and
/// signs out.
Future<void> clearAndSignOut(
  ProviderContainer container, {
  bool everywhere = false,
}) async {
  final account = container.read(accountProvider);
  final preferences = container.read(preferencesProvider);
  final auth = container.read(authServiceProvider);
  // No push of this account on a device where nobody is signed in to it.
  final push = container.read(devicePushProvider);
  try {
    if (await push.address() case final address?) {
      await container.read(alertServerProvider)?.forget(address: address);
      await push.turnOff();
    }
  } on SyncFailure {
    await push.turnOff();
  }
  await preferences.remove(AlertsNotifier.kept);
  await container.read(deviceProvider)?.clear();
  if (account != null) await WorkspaceCopy(preferences, account.id).remove();
  await preferences.remove(BillingNotifier.kept);
  await preferences.remove(TeamNotifier.kept);
  await DeviceHolder(preferences).forget();
  await auth?.signOut(everywhere: everywhere);
}

class _SignOutCheck extends ConsumerStatefulWidget {
  const _SignOutCheck(this.device);

  final Device device;

  @override
  ConsumerState<_SignOutCheck> createState() => _SignOutCheckState();
}

class _SignOutCheckState extends ConsumerState<_SignOutCheck> {
  bool _sure = false;
  bool _busy = false;
  bool _failed = false;

  Future<void> _sync() async {
    setState(() => _busy = true);
    await widget.device.engine.sync();
    final left = await widget.device.countUnsent();
    if (!mounted) return;
    if (left == 0) return Navigator.pop(context, _Choice.synced);
    setState(() {
      _busy = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final online = ref.watch(onlineProvider).value ?? true;
    final count = ref.watch(waitingChangesProvider).value?.length ?? 0;
    if (_sure) {
      return TapishDialog(
        title: s.loseTitle(count),
        text: s.loseText,
        actions: [
          TapishButton(
            label: s.goBack,
            kind: ButtonKind.secondary,
            onPressed: () => setState(() => _sure = false),
          ),
          TapishButton(
            label: s.loseConfirm,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, _Choice.lose),
          ),
        ],
      );
    }
    return TapishDialog(
      title: s.signOutTitle(count),
      text: s.signOutText,
      actions: const [],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s1,
        children: [
          if (!online)
            TapishBanner(kind: BannerKind.offline, title: s.offlineNow)
          else if (_failed)
            TapishBanner(kind: BannerKind.error, title: s.syncFailed),
          TapishButton(
            label: s.syncThenSignOut,
            expand: true,
            loading: _busy,
            loadingLabel: s.syncing,
            onPressed: online ? _sync : null,
          ),
          TapishButton(
            label: s.seeChanges,
            kind: ButtonKind.secondary,
            expand: true,
            onPressed: _busy ? null : () => Navigator.pop(context, _Choice.see),
          ),
          TapishButton(
            label: s.signOutLose(count),
            kind: ButtonKind.secondary,
            expand: true,
            onPressed: _busy ? null : () => setState(() => _sure = true),
          ),
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            expand: true,
            onPressed: _busy ? null : () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
