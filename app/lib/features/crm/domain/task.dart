import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/data/local_store.dart';

/// How often a task comes again (Rule T3).
enum Repeat { day, weekday, week, twoWeeks, month, year }

/// The groups of the task list, in their order.
enum TaskGroup { overdue, today, tomorrow, thisWeek, later, noDate }

DateTime dayOf(DateTime time) => DateTime(time.year, time.month, time.day);

/// Whole days between two days, whatever the clocks did in between.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String dayText(DateTime day) {
  String two(int n) => '$n'.padLeft(2, '0');
  return '${day.year}-${two(day.month)}-${two(day.day)}';
}

/// A task of the workspace, as it is on the device.
@immutable
class Task {
  const Task._(this._record);

  factory Task.of(LocalRecord record) => Task._(record);

  final LocalRecord _record;

  Map<String, Object?> get fields => _record.fields;
  String? _text(String field) {
    final text = fields[field] as String?;
    return text == null || text.isEmpty ? null : text;
  }

  String get id => _record.id;
  bool get waiting => _record.waiting;
  String get title => fields['title']! as String;
  String get notes => _text('notes') ?? '';
  String? get leadId => _text('lead_id');
  String? get clientId => _text('client_id');
  String? get projectId => _text('project_id');

  /// The person of the team it belongs to.
  String? get assignedTo => _text('assigned_to');
  DateTime? get day => switch (_text('due_on')) {
    final day? => DateTime.parse(day),
    null => null,
  };

  /// Minutes after midnight.
  int? get minutes => switch (_text('due_at')?.split(':')) {
    [final hour, final minute, ...] => int.parse(hour) * 60 + int.parse(minute),
    _ => null,
  };

  /// The day, with the time when there is one.
  DateTime? get due => switch ((day, minutes)) {
    (final day?, final minutes?) => DateTime(
      day.year,
      day.month,
      day.day,
      minutes ~/ 60,
      minutes % 60,
    ),
    (final day, _) => day,
  };
  Repeat? get repeat => Repeat.values.asNameMap()[fields['repeats']];
  DateTime? get repeatUntil => switch (_text('repeat_until')) {
    final day? => DateTime.parse(day),
    null => null,
  };
  DateTime? get seriesStart => switch (_text('series_start')) {
    final day? => DateTime.parse(day),
    null => null,
  };
  bool get marked => fields['next_step'] as bool? ?? false;
  DateTime? get doneAt => switch (_text('done_at')) {
    final time? => DateTime.parse(time),
    null => null,
  };
  bool get open => doneAt == null;
  bool get cancelled => fields['cancelled'] != null;
  DateTime get addedAt => DateTime.parse(fields['created_at']! as String);

  /// Rule T5.
  bool isOverdue(DateTime now) {
    final due = this.due;
    if (!open || due == null) return false;
    return minutes == null ? due.isBefore(dayOf(now)) : due.isBefore(now);
  }

  TaskGroup group(DateTime now) {
    final day = this.day;
    if (day == null) return TaskGroup.noDate;
    if (isOverdue(now)) return TaskGroup.overdue;
    return switch (daysBetween(now, day)) {
      <= 0 => TaskGroup.today,
      1 => TaskGroup.tomorrow,
      final days when days <= 7 - now.weekday => TaskGroup.thisWeek,
      _ => TaskGroup.later,
    };
  }

  /// Soonest first; without a date last, the older one first.
  static int byDue(Task a, Task b) => switch ((a.due, b.due)) {
    (null, null) => a.addedAt.compareTo(b.addedAt),
    (null, _) => 1,
    (_, null) => -1,
    (final x?, final y?) => switch (x.compareTo(y)) {
      0 => a.addedAt.compareTo(b.addedAt),
      final order => order,
    },
  };

  /// The next task of a series, once this one is done. Null when the series
  /// is over.
  DateTime? nextDay(DateTime now) {
    final (repeat, start) = (this.repeat, seriesStart ?? day);
    if (repeat == null || start == null) return null;
    final next = nextInSeries(repeat, start, after: _later(now, day!));
    final last = repeatUntil;
    return last != null && next.isAfter(last) ? null : next;
  }

  static DateTime _later(DateTime a, DateTime b) =>
      a.isAfter(b) ? dayOf(a) : dayOf(b);
}

/// The first day of a series after [after] (Rule T3).
DateTime nextInSeries(
  Repeat repeat,
  DateTime start, {
  required DateTime after,
}) {
  DateTime days(int n) => DateTime(start.year, start.month, start.day + n);
  DateTime months(int n) {
    // The last day of a shorter month, and the 31st again in a longer one.
    final last = DateTime(start.year, start.month + n + 1, 0);
    return start.day > last.day
        ? last
        : DateTime(last.year, last.month, start.day);
  }

  final passed = daysBetween(start, after);
  final from = switch (repeat) {
    Repeat.day || Repeat.weekday => passed,
    Repeat.week => passed ~/ 7,
    Repeat.twoWeeks => passed ~/ 14,
    Repeat.month => (after.year - start.year) * 12 + after.month - start.month,
    Repeat.year => after.year - start.year,
  };
  for (var k = from < 1 ? 1 : from; ; k++) {
    final day = switch (repeat) {
      Repeat.day || Repeat.weekday => days(k),
      Repeat.week => days(k * 7),
      Repeat.twoWeeks => days(k * 14),
      Repeat.month => months(k),
      Repeat.year => months(k * 12),
    };
    final rests = repeat == Repeat.weekday && day.weekday > DateTime.friday;
    if (day.isAfter(after) && !rests) return day;
  }
}

/// The task that is the next step of a lead (Rule T2), out of its tasks.
Task? nextStepOf(Iterable<Task> tasks) {
  final open = [
    for (final task in tasks)
      if (task.open) task,
  ]..sort(Task.byDue);
  return open.where((t) => t.marked).firstOrNull ?? open.firstOrNull;
}
