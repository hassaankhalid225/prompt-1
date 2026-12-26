import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:paper/paper.dart' as paper;
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final papersServerProvider = Provider<PapersServer?>((ref) => null);

StreamProvider<List<T>> _all<T>(
  SyncTable table,
  T Function(LocalRecord record) of,
) => StreamProvider.autoDispose<List<T>>((ref) {
  final device = ref.watch(deviceProvider);
  return device == null
      ? const Stream.empty()
      : device.store
            .watch(device.workspaceId, table)
            .map((records) => records.map(of).toList());
});

final StreamProvider<List<Paper>> papersProvider = _all(
  SyncTable.papers,
  Paper.of,
);
final StreamProvider<List<PaperEvent>> _eventsProvider = _all(
  SyncTable.paperEvents,
  PaperEvent.of,
);
final StreamProvider<List<Payment>> paymentsProvider = _all(
  SyncTable.payments,
  Payment.of,
);
final StreamProvider<List<Schedule>> schedulesProvider = _all(
  SyncTable.schedules,
  Schedule.of,
);

/// The history of a paper, the newest first.
final ProviderFamily<List<PaperEvent>, String> eventsOfProvider = Provider
    .autoDispose
    .family<List<PaperEvent>, String>(
      (ref, id) => [
        for (final e
            in ref.watch(_eventsProvider).value ?? const <PaperEvent>[])
          if (e.paperId == id) e,
      ]..sort((a, b) => b.at.compareTo(a.at)),
    );

final ProviderFamily<List<Payment>, String> paymentsOfProvider = Provider
    .autoDispose
    .family<List<Payment>, String>(
      (ref, id) => [
        for (final p in ref.watch(paymentsProvider).value ?? const <Payment>[])
          if (p.paperId == id) p,
      ]..sort((a, b) => b.paidOn.compareTo(a.paidOn)),
    );

/// Null while there is no connection.
final FutureProvider<PaperSettings?> paperSettingsProvider =
    FutureProvider.autoDispose<PaperSettings?>((ref) async {
      final rows = ref.watch(rowServerProvider);
      final workspace = ref.watch(
        myWorkspaceProvider.select((w) => w.value?.id),
      );
      final online = ref.watch(onlineProvider).value ?? true;
      if (rows == null || workspace == null || !online) return null;
      final found = await rows.read(
        'paper_settings',
        where: {'workspace_id': workspace},
      );
      return PaperSettings(found.firstOrNull ?? const {});
    });

/// Writing papers and money. Drafts and payments are stored on the device
/// first; what sends needs a connection.
class PaperChanges {
  PaperChanges(this._device, this._server, this._rows);

  final Device _device;
  final PapersServer _server;
  final RowServer _rows;

  Future<T> _do<T>(Future<T> Function(LocalStore store) work) =>
      _device.change(work);

  /// The paper as it is on the device now. A list on the screen can be a
  /// moment behind a change that was just stored.
  Future<Paper?> read(String id) async {
    final all = await _device.store
        .watch(_device.workspaceId, SyncTable.papers)
        .first;
    return all.where((r) => r.id == id).map(Paper.of).firstOrNull;
  }

  /// [time] is what the new invoice bills.
  Future<String> add(Json fields, {List<String> time = const []}) =>
      _do((store) async {
        final id = await store.insertRecord(
          _device.workspaceId,
          SyncTable.papers,
          fields,
        );
        await _bill(store, id, time);
        return id;
      });

  Future<void> edit(String id, Json fields, {List<String> time = const []}) =>
      _do((store) async {
        await store.updateRecord(SyncTable.papers, id, fields);
        await _bill(store, id, time);
      });

  Future<void> _bill(LocalStore store, String id, List<String> time) async {
    for (final entry in time) {
      await store.updateRecord(SyncTable.timeEntries, entry, {'paper_id': id});
    }
  }

  Future<void> remove(String id) =>
      _do((store) => store.deleteRecord(SyncTable.papers, id));
  Future<void> bringBack(String id) => edit(id, {'deleted_at': null});

  Future<String> addPayment(Json fields) => _do(
    (store) =>
        store.insertRecord(_device.workspaceId, SyncTable.payments, fields),
  );
  Future<void> removePayment(String id) =>
      _do((store) => store.deleteRecord(SyncTable.payments, id));
  Future<void> bringPaymentBack(String id) => _do(
    (store) => store.updateRecord(SyncTable.payments, id, {'deleted_at': null}),
  );

  Future<String> addSchedule(Json fields) => _do(
    (store) =>
        store.insertRecord(_device.workspaceId, SyncTable.schedules, fields),
  );
  Future<void> editSchedule(String id, Json fields) =>
      _do((store) => store.updateRecord(SyncTable.schedules, id, fields));
  Future<void> removeSchedule(String id) =>
      _do((store) => store.deleteRecord(SyncTable.schedules, id));

  /// Asks the server after it has everything that was typed.
  Future<T> _ask<T>(String paperId, Future<T> Function() call) async {
    Future<bool> waits() => _device.store.isWaiting(SyncTable.papers, paperId);
    if (await waits()) {
      await _device.engine.sync();
      if (await waits()) throw const NoConnection();
    }
    try {
      return await call();
    } finally {
      await _device.engine.sync();
    }
  }

  Future<SentPaper> send(String id, Json details) =>
      _ask(id, () => _server.send(id, details));
  Future<String?> change(
    String id,
    PaperAction action, [
    Json details = const {},
  ]) => _ask(id, () => _server.change(id, action, details));
  Future<String?> key(String id) => _server.key(id);
  Uri? signedCopy(String key) => _server.signedCopy(key);
  Json? record(String id) => _server.record(id);
  Future<PortalState> portal(String clientId, String action) =>
      _server.portal(clientId, action);

  Future<void> setSettings(Json fields) => _rows.update(
    'paper_settings',
    where: {'workspace_id': _device.workspaceId},
    fields: fields,
  );
}

/// Null until the workspace is open.
final Provider<PaperChanges?> paperChangesProvider =
    Provider.autoDispose<PaperChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      final server = ref.watch(papersServerProvider);
      final rows = ref.watch(rowServerProvider);
      return device == null || server == null || rows == null
          ? null
          : PaperChanges(device, server, rows);
    });

/// Prints papers on the device. The typeface is read when it is first needed.
final FutureProvider<paper.PaperPrinter> paperPrinterProvider = FutureProvider(
  (ref) async => paper.PaperPrinter(
    regular: await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    bold: await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
  ),
);
