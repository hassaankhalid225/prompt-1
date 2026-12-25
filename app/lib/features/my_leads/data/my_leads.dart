import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/sync/presentation/device.dart';

/// All leads of the workspace, newest first.
final StreamProvider<List<MyLead>> myLeadsProvider =
    StreamProvider.autoDispose<List<MyLead>>((ref) {
      final device = ref.watch(deviceProvider);
      if (device == null) return const Stream.empty();
      return device.store
          .watch(device.workspaceId, SyncTable.leads)
          .map(
            (records) =>
                records.map(MyLead.of).toList()
                  ..sort((a, b) => b.addedAt.compareTo(a.addedAt)),
          );
    });

/// Whether the leads of the workspace have been on this device once.
final StreamProvider<bool> leadsLoadedProvider =
    StreamProvider.autoDispose<bool>((ref) {
      final device = ref.watch(deviceProvider);
      return device == null
          ? const Stream.empty()
          : device.store.watchLoaded(device.workspaceId, SyncTable.leads);
    });

/// The notes of one lead, newest first.
final StreamProviderFamily<List<LeadNote>, String> leadNotesProvider =
    StreamProvider.autoDispose.family<List<LeadNote>, String>((ref, leadId) {
      final device = ref.watch(deviceProvider);
      if (device == null) return const Stream.empty();
      return device.store
          .watch(device.workspaceId, SyncTable.notes)
          .map(
            (records) => [
              for (final note in records.map(LeadNote.of))
                if (note.leadId == leadId) note,
            ]..sort((a, b) => b.addedAt.compareTo(a.addedAt)),
          );
    });

/// Changes to leads and notes. Each is stored on the device first, so all of
/// them work without a connection.
@immutable
class LeadChanges {
  const LeadChanges(this._device);

  final Device _device;

  Future<String> add(Map<String, Object?> fields) => _device.change(
    (store) => store.insertRecord(_device.workspaceId, SyncTable.leads, fields),
  );

  Future<void> edit(String id, Map<String, Object?> fields) => _device.change(
    (store) => store.updateRecord(SyncTable.leads, id, fields),
  );

  Future<void> setStage(String id, LeadStage stage) =>
      edit(id, {'stage': stage.name});

  Future<void> remove(String id) =>
      _device.change((store) => store.deleteRecord(SyncTable.leads, id));

  Future<void> bringBack(String id) => edit(id, {'deleted_at': null});

  Future<void> addNote(String leadId, String body) => _device.change(
    (store) => store.insertRecord(_device.workspaceId, SyncTable.notes, {
      'lead_id': leadId,
      'body': body,
    }),
  );

  Future<void> editNote(String id, String body) => _device.change(
    (store) => store.updateRecord(SyncTable.notes, id, {'body': body}),
  );

  Future<void> removeNote(String id) =>
      _device.change((store) => store.deleteRecord(SyncTable.notes, id));

  Future<void> bringNoteBack(String id) => _device.change(
    (store) => store.updateRecord(SyncTable.notes, id, {'deleted_at': null}),
  );
}

/// Null until the workspace is open.
final Provider<LeadChanges?> leadChangesProvider =
    Provider.autoDispose<LeadChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      return device == null ? null : LeadChanges(device);
    });
