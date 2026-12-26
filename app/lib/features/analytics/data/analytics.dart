import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/calendar/domain/booking.dart' show inZone;
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

final StreamProvider<List<Cost>> costsProvider =
    StreamProvider.autoDispose<List<Cost>>((ref) {
      final device = ref.watch(deviceProvider);
      return device == null
          ? const Stream.empty()
          : device.store
                .watch(device.workspaceId, SyncTable.costs)
                .map(
                  (records) =>
                      records.map(Cost.of).toList()
                        ..sort((a, b) => b.day.compareTo(a.day)),
                );
    });

/// The clock of the reports. Tests set it.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Everything the reports are worked out from, as it is on the device. Null
/// until the leads and the invoices are there.
final Provider<AsyncValue<Books>> booksProvider =
    Provider.autoDispose<AsyncValue<Books>>((ref) {
      final leads = ref.watch(myLeadsProvider);
      final papers = ref.watch(papersProvider);
      final zone = ref.watch(
        myWorkspaceProvider.select((w) => w.value?.timeZone),
      );
      final clients = ref.watch(clientsProvider);
      final payments = ref.watch(paymentsProvider);
      final schedules = ref.watch(schedulesProvider);
      final projects = ref.watch(projectsProvider);
      final times = ref.watch(timeProvider);
      final costs = ref.watch(costsProvider);
      final done = ref.watch(doneProvider);
      final approvals = ref.watch(allApprovalsProvider);
      final scores = ref.watch(scoresProvider);
      final waiting = ref.watch(waitingForYesProvider);
      final all = <AsyncValue<Object?>>[
        leads, papers, clients, payments, schedules, projects, times, costs, //
        done, approvals,
      ];
      for (final one in all) {
        if (one.hasError && !one.hasValue) {
          return AsyncError(one.error!, one.stackTrace ?? StackTrace.empty);
        }
      }
      if (zone == null || all.any((one) => !one.hasValue)) {
        return const AsyncLoading();
      }
      return AsyncData(
        Books(
          now: ref.watch(clockProvider)(),
          dayOf: (at) {
            final local = inZone(at, zone);
            return DateTime(local.year, local.month, local.day);
          },
          leads: [
            for (final lead in leads.requireValue)
              LeadLine(
                lead,
                scores[lead.id]?.score ?? 0,
                scores[lead.id]?.matched ?? const [],
              ),
          ],
          clients: clients.requireValue,
          papers: papers.requireValue,
          payments: payments.requireValue,
          schedules: schedules.requireValue,
          projects: projects.requireValue,
          times: times.requireValue,
          costs: costs.requireValue,
          done: done.requireValue,
          approvals: approvals.requireValue,
          waiting: waiting,
        ),
      );
    });

@immutable
class CostChanges {
  const CostChanges(this._device);

  final Device _device;

  Future<void> save(String? id, Map<String, Object?> fields) => _device.change((
    store,
  ) async {
    if (id == null) {
      await store.insertRecord(_device.workspaceId, SyncTable.costs, fields);
    } else {
      await store.updateRecord(SyncTable.costs, id, fields);
    }
  });

  Future<void> remove(String id) =>
      _device.change((store) => store.deleteRecord(SyncTable.costs, id));
  Future<void> bringBack(String id) => save(id, {'deleted_at': null});
}

/// Null until the workspace is open.
final Provider<CostChanges?> costChangesProvider =
    Provider.autoDispose<CostChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      return device == null ? null : CostChanges(device);
    });
