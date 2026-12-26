import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/data/stores.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:url_launcher/url_launcher.dart';

/// Null in a build without a server. Set in main().
final billingServerProvider = Provider<BillingServer?>((ref) => null);

final storeBillingProvider = Provider<StoreBilling?>(
  (ref) => storeOfDevice(ref.watch(billingServerProvider)),
);

/// Whether this is the web app. A phone app never speaks of paying on the web.
final onWebProvider = Provider<bool>((ref) => kIsWeb);

/// Leaves the app for an address, in the same window.
final Provider<Future<void> Function(Uri address)> leaveForProvider = Provider(
  (ref) =>
      (address) => launchUrl(address, webOnlyWindowName: '_self'),
);

/// The plan of the open workspace. It shows what the device kept until the
/// server answers, and when it cannot.
final AsyncNotifierProvider<BillingNotifier, BillingState?> billingProvider =
    AsyncNotifierProvider.autoDispose(BillingNotifier.new);

class BillingNotifier extends AsyncNotifier<BillingState?> {
  /// The key of the copy on the device.
  static const kept = 'plan';

  @override
  Future<BillingState?> build() async {
    final server = ref.watch(billingServerProvider);
    final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    if (server == null || id == null) return null;
    final online = ref.watch(onlineProvider).value ?? true;
    final old = _kept(id);
    // Another person may change the plan while this one looks at it.
    final timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (online) unawaited(refresh());
    });
    ref.onDispose(timer.cancel);
    if (!online && old != null) return old;
    if (old != null) state = AsyncData(old);
    try {
      return _keep(id, await server.state(id));
    } on SyncFailure {
      if (old != null) return old;
      rethrow;
    }
  }

  BillingState _keep(String id, BillingState found) {
    unawaited(
      ref
          .read(preferencesProvider)
          .setString(kept, jsonEncode({'id': id, 'state': found.json})),
    );
    return found;
  }

  BillingState? _kept(String id) {
    final text = ref.read(preferencesProvider).getString(kept);
    if (text == null) return null;
    try {
      final copy = jsonDecode(text) as Map<String, Object?>;
      return copy['id'] == id
          ? BillingState(copy['state']! as Map<String, Object?>)
          : null;
    } on Object {
      return null;
    }
  }

  /// Asks the server again and leaves what is shown when it does not answer.
  Future<BillingState?> refresh() async {
    final server = ref.read(billingServerProvider);
    final id = ref.read(myWorkspaceProvider).value?.id;
    if (server == null || id == null) return null;
    try {
      final found = _keep(id, await server.state(id));
      if (ref.mounted) state = AsyncData(found);
      return found;
    } on SyncFailure {
      return null;
    }
  }
}

/// Where plans can be bought from this device. Null where they cannot.
final FutureProvider<Shop?> shopProvider = FutureProvider.autoDispose<Shop?>((
  ref,
) async {
  if (ref.watch(demoProvider)) return null;
  final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
  if (id == null) return null;
  if (ref.watch(onWebProvider)) {
    return await ref.watch(billingServerProvider)?.shop();
  }
  final shop = await ref.watch(storeBillingProvider)?.shop(id);
  return shop == null || shop.prices.isEmpty ? null : shop;
});

final FutureProvider<List<PlanPayment>> planPaymentsProvider =
    FutureProvider.autoDispose<List<PlanPayment>>((ref) async {
      final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
      final rows = ref.watch(rowServerProvider);
      if (id == null || rows == null) return const [];
      return [
        for (final row in await rows.read(
          'plan_payments',
          where: {'workspace_id': id},
        ))
          PlanPayment(row),
      ]..sort((a, b) => b.at.compareTo(a.at));
    });
