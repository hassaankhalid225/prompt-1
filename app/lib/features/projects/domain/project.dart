import 'package:flutter/foundation.dart';
import 'package:paper/paper.dart' show Json;
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/features/crm/domain/task.dart';

enum ProjectStatus {
  active,
  onHold,
  completed,
  cancelled;

  bool get isOver => this == completed || this == cancelled;
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value) : null;

/// A part of a project with its own price and day.
@immutable
class Milestone {
  const Milestone(this.json);

  final Json json;

  String get id => json['id']! as String;
  String get name => json['name'] as String? ?? '';
  int? get minor => (json['minor'] as num?)?.toInt();
  DateTime? get dueOn => _time(json['due_on']);
  DateTime? get doneAt => _time(json['done_at']);
  String? get paperId => json['paper_id'] as String?;
}

@immutable
class Project {
  const Project(this.id, this.fields, {this.waiting = false});

  factory Project.of(LocalRecord record) =>
      Project(record.id, record.fields, waiting: record.waiting);

  final String id;
  final Json fields;
  final bool waiting;

  String get name => fields['name']! as String;
  String? get clientId => fields['client_id'] as String?;
  String? get leadId => fields['lead_id'] as String?;
  String? get paperId => fields['paper_id'] as String?;
  ProjectStatus get status =>
      ProjectStatus.values.asNameMap()[fields['status']] ??
      ProjectStatus.active;
  String get notes => fields['notes'] as String? ?? '';
  DateTime? get startsOn => _time(fields['starts_on']);
  DateTime? get endsOn => _time(fields['ends_on']);
  String? get currency => fields['currency'] as String?;
  Money? _money(String field) => switch (fields[field]) {
    final num minor when currency != null => Money(minor.toInt(), currency!),
    _ => null,
  };
  Money? get budget => _money('budget_minor');
  Money? get hourly => _money('hourly_minor');
  List<Milestone> get milestones => [
    for (final item in fields['milestones'] as List? ?? const [])
      Milestone(item as Json),
  ];
  bool get shared => fields['shared'] as bool? ?? true;
  DateTime get addedAt => DateTime.parse(fields['created_at']! as String);

  bool isLate(DateTime now) =>
      !status.isOver && (endsOn?.isBefore(dayOf(now)) ?? false);

  /// Percent: the milestones that are done, or else the tasks. Null when there
  /// is neither.
  int? progress(Iterable<Task> tasks) {
    final all = milestones;
    if (all.isNotEmpty) {
      return all.where((m) => m.doneAt != null).length * 100 ~/ all.length;
    }
    final mine = tasks.where((t) => t.projectId == id && !t.cancelled).toList();
    return mine.isEmpty
        ? null
        : mine.where((t) => !t.open).length * 100 ~/ mine.length;
  }
}

/// Time that was worked. It runs while it has no end.
@immutable
class TimeEntry {
  const TimeEntry(this.id, this.fields, {this.waiting = false});

  factory TimeEntry.of(LocalRecord record) =>
      TimeEntry(record.id, record.fields, waiting: record.waiting);

  final String id;
  final Json fields;
  final bool waiting;

  String? get projectId => fields['project_id'] as String?;
  String? get taskId => fields['task_id'] as String?;
  String get note => fields['note'] as String? ?? '';
  DateTime get startedAt =>
      DateTime.parse(fields['started_at']! as String).toLocal();
  DateTime? get endedAt => _time(fields['ended_at'])?.toLocal();
  DateTime get day => DateTime.parse(fields['day']! as String);
  bool get billable => fields['billable'] as bool? ?? true;
  String? get paperId => fields['paper_id'] as String?;
  bool get running => endedAt == null;

  Duration length(DateTime now) {
    final end = endedAt ?? now;
    const most = Duration(hours: 24);
    final length = end.difference(startedAt);
    return length.isNegative
        ? Duration.zero
        : length > most
        ? most
        : length;
  }
}

/// "7:05", hours and minutes.
String hoursText(Duration length) {
  final minutes = (length.inSeconds + 30) ~/ 60;
  return '${minutes ~/ 60}:${'${minutes % 60}'.padLeft(2, '0')}';
}

/// "0:07:05", for a clock that runs.
String clockWords(Duration length) {
  String two(int n) => '$n'.padLeft(2, '0');
  return '${length.inHours}:${two(length.inMinutes % 60)}'
      ':${two(length.inSeconds % 60)}';
}
