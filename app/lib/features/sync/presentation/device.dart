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
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/sync/data/device_holder.dart';
import 'package:tapish/features/sync/presentation/left_behind.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final syncServerProvider = Provider<SyncServer?>((ref) => null);

/// What is wrong with the storage of this browser.
enum StorageNotice {
  /// It was emptied since the last visit.
  cleared,

  /// Everything is gone when the tab closes.
  notKept,

  /// Two tabs would not see each other's changes.
  oneTab,
}

class StorageNoticeNotifier extends Notifier<StorageNotice?> {
  final Set<StorageNotice> _closed = {};

  @override
  StorageNotice? build() => null;

  void show(StorageNotice notice) {
    if (!_closed.contains(notice)) state = notice;
  }

  /// Not shown again before the page is loaded anew.
  void close() {
    _closed.add(state!);
    state = null;
  }
}

final storageNoticeProvider =
    NotifierProvider<StorageNoticeNotifier, StorageNotice?>(
      StorageNoticeNotifier.new,
    );

/// Opens the database of one account.
final openDatabaseProvider = Provider<QueryExecutor Function(String name)>(
  (ref) =>
      (name) => driftDatabase(
        name: name,
        web: DriftWebOptions(
          sqlite3Wasm: Uri.parse('/sqlite3.wasm'),
          driftWorker: Uri.parse('/drift_worker.js'),
          onResult: (result) {
            final notice = switch (result.chosenImplementation.name) {
              'inMemory' => StorageNotice.notKept,
              'unsafeIndexedDb' => StorageNotice.oneTab,
              _ => null,
            };
            if (notice != null) {
              ref.read(storageNoticeProvider.notifier).show(notice);
            }
          },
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
  final person = ref.watch(accountProvider);
  final account = person?.id;
  final workspace = ref.watch(
    myWorkspaceProvider.select((w) => w.isReloading ? null : w.value?.id),
  );
  final server = ref.watch(syncServerProvider);
  if (person == null || workspace == null || server == null) return null;
  final left = ref.watch(leftBehindProvider);
  if (left != null) {
    // What another account left here goes first. When it never sent
    // something, the person is asked on a screen of its own.
    final others = ref.read(leftBehindProvider.notifier);
    if (!others.blocks) unawaited(others.remove());
    return null;
  }
  final holder = DeviceHolder(ref.watch(preferencesProvider))
    ..opened(person.id);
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
  final unsent = store.watchCount(workspace).listen((count) {
    final changes = count.waiting + count.problems;
    warnBeforeLeaving(on: changes > 0);
    holder.setUnsent(person.email, changes);
  });
  var first = true;
  final loaded = store.watchLoaded(workspace, SyncTable.leads).listen((full) {
    if (full) {
      holder.filled(person.id);
    } else if (first && holder.wasFilled(person.id)) {
      ref.read(storageNoticeProvider.notifier).show(StorageNotice.cleared);
    }
    first = false;
  });
  ref
    ..onDispose(() {
      unawaited(signs.cancel());
      unawaited(unsent.cancel());
      unawaited(loaded.cancel());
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
