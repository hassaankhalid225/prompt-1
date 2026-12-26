import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/papers/domain/new_paper.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/sync/presentation/device.dart';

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

final StreamProvider<List<Project>> projectsProvider = _all(
  SyncTable.projects,
  Project.of,
);
final StreamProvider<List<TimeEntry>> timeProvider = _all(
  SyncTable.timeEntries,
  TimeEntry.of,
);

/// The entry that runs now.
final Provider<TimeEntry?> runningProvider = Provider.autoDispose<TimeEntry?>((
  ref,
) {
  final running = [
    for (final e in ref.watch(timeProvider).value ?? const <TimeEntry>[])
      if (e.running) e,
  ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  return running.firstOrNull;
});

/// Changes to projects and times. All of them work without a connection.
class ProjectChanges {
  ProjectChanges(this._device, {this.now = DateTime.now});

  final Device _device;
  final DateTime Function() now;

  Future<T> _do<T>(Future<T> Function(LocalStore store) work) =>
      _device.change(work);

  Future<String> add(Json fields) => _do(
    (store) =>
        store.insertRecord(_device.workspaceId, SyncTable.projects, fields),
  );
  Future<void> edit(String id, Json fields) =>
      _do((store) => store.updateRecord(SyncTable.projects, id, fields));
  Future<void> remove(String id) =>
      _do((store) => store.deleteRecord(SyncTable.projects, id));

  /// Puts [milestone] in the place of the one with its id, or at the end.
  Future<void> saveMilestone(Project project, Json milestone) {
    final all = [for (final m in project.milestones) m.json];
    final at = all.indexWhere((m) => m['id'] == milestone['id']);
    return edit(project.id, {
      'milestones': at < 0
          ? [...all, milestone]
          : [...all.take(at), milestone, ...all.skip(at + 1)],
    });
  }

  Future<void> removeMilestone(Project project, String id) => edit(project.id, {
    'milestones': [
      for (final m in project.milestones)
        if (m.id != id) m.json,
    ],
  });

  static String newMilestoneId() => newId();

  Future<void> _end(LocalStore store) async {
    for (final record
        in await store
            .watch(_device.workspaceId, SyncTable.timeEntries)
            .first) {
      final entry = TimeEntry.of(record);
      if (!entry.running) continue;
      final most = entry.startedAt.add(const Duration(hours: 24));
      final end = now();
      await store.updateRecord(SyncTable.timeEntries, entry.id, {
        'ended_at': (end.isAfter(most) ? most : end).toUtc().toIso8601String(),
      });
    }
  }

  /// One clock runs at a time: the one before stops.
  Future<String> start({String? projectId, String? taskId, String note = ''}) =>
      _do((store) async {
        await _end(store);
        final at = now();
        return await store.insertRecord(
          _device.workspaceId,
          SyncTable.timeEntries,
          {
            'project_id': ?projectId,
            'task_id': ?taskId,
            'note': note,
            'started_at': at.toUtc().toIso8601String(),
            'day': dayText(at),
            'billable': projectId != null,
          },
        );
      });

  Future<void> stop() => _do(_end);

  Future<String> addTime(Json fields) => _do(
    (store) =>
        store.insertRecord(_device.workspaceId, SyncTable.timeEntries, fields),
  );
  Future<void> editTime(String id, Json fields) =>
      _do((store) => store.updateRecord(SyncTable.timeEntries, id, fields));
  Future<void> removeTime(String id) =>
      _do((store) => store.deleteRecord(SyncTable.timeEntries, id));
}

/// Null until the workspace is open.
final Provider<ProjectChanges?> projectChangesProvider =
    Provider.autoDispose<ProjectChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      return device == null ? null : ProjectChanges(device);
    });
