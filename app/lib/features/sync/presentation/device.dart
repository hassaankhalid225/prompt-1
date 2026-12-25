import 'dart:async';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/platform/leave_warning.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/data/sync_engine.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final syncServerProvider = Provider<SyncServer?>((ref) => null);

/// Opens the database of one account.
final openDatabaseProvider = Provider<QueryExecutor Function(String name)>(
  (ref) =>
      (name) => driftDatabase(
        name: name,
        web: DriftWebOptions(
          sqlite3Wasm: Uri.parse('/sqlite3.wasm'),
          driftWorker: Uri.parse('/drift_worker.js'),
        ),
      ),
);

/// The database on this device and its sync, for the open workspace.
class Device {
  Device({
    required this.workspaceId,
    required this.store,
    required this.engine,
    required this._online,
  });

  final String workspaceId;
  final LocalStore store;
  final SyncEngine engine;
  final bool Function() _online;

  Future<void>? _closing;

  /// Runs a change on the device and starts sending it. The change is safe on
  /// the device when this returns, with or without a connection.
  Future<T> change<T>(Future<T> Function(LocalStore store) work) async {
    final result = await work(store);
    // Without a network nothing is tried, so a waiting change can still be
    // dropped: it has certainly not reached the server.
    if (_online()) unawaited(engine.sync());
    return result;
  }

  Future<int> countUnsent() => store.countUnsent(workspaceId);

  /// Before signing out: nothing of the account stays on the device.
  Future<void> clear() async {
    await engine.close();
    await store.wipe();
  }

  Future<void> close() => _closing ??= engine.close().whenComplete(store.close);
}

/// Open for as long as a screen of the signed-in app watches it.
final Provider<Device?> deviceProvider = Provider.autoDispose<Device?>((ref) {
  final account = ref.watch(accountProvider.select((a) => a?.id));
  final workspace = ref.watch(
    myWorkspaceProvider.select((w) => w.isReloading ? null : w.value?.id),
  );
  final server = ref.watch(syncServerProvider);
  if (account == null || workspace == null || server == null) return null;
  final store = LocalStore(ref.watch(openDatabaseProvider)('tapish-$account'));
  final engine = SyncEngine(
    workspaceId: workspace,
    store: store,
    server: server,
  );
  final device = Device(
    workspaceId: workspace,
    store: store,
    engine: engine,
    online: () => ref.read(onlineProvider).value ?? true,
  );
  void sync() => unawaited(engine.sync());
  final life = AppLifecycleListener(onResume: sync);
  final signs = server.changes(workspace).listen((_) => sync());
  final unsent = store
      .watchCount(workspace)
      .listen(
        (count) => warnBeforeLeaving(on: count.waiting + count.problems > 0),
      );
  ref
    ..onDispose(() {
      unawaited(signs.cancel());
      unawaited(unsent.cancel());
      warnBeforeLeaving(on: false);
    })
    ..onDispose(life.dispose)
    ..onDispose(() => unawaited(device.close()))
    ..listen(onlineProvider, (before, now) {
      if ((now.value ?? false) && before?.value == false) sync();
    });
  sync();
  return device;
});

/// What waits to be sent, oldest first.
final StreamProvider<List<WaitingChange>> waitingChangesProvider =
    StreamProvider.autoDispose<List<WaitingChange>>((ref) {
      final device = ref.watch(deviceProvider);
      return device == null
          ? const Stream.empty()
          : device.store.watchChanges(device.workspaceId);
    });

/// The state of the sync engine, as a value that widgets can watch.
class SyncStatusNotifier extends Notifier<SyncStatus> {
  @override
  SyncStatus build() {
    final status = ref.watch(deviceProvider)?.engine.status;
    if (status == null) return const SyncStatus(SyncPhase.idle);
    void take() => state = status.value;
    status.addListener(take);
    ref.onDispose(() => status.removeListener(take));
    return status.value;
  }
}

final NotifierProvider<SyncStatusNotifier, SyncStatus> syncStatusProvider =
    NotifierProvider.autoDispose<SyncStatusNotifier, SyncStatus>(
      SyncStatusNotifier.new,
    );
