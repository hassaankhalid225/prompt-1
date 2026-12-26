import 'package:flutter/foundation.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/mail/domain/mail.dart';

/// Rule K1.
enum ItemKind { task, followUp, email, booking, busy }

@immutable
class CalendarItem {
  const CalendarItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.starts,
    required this.ends,
    this.allDay = false,
    this.over = false,
    this.leadId,
    this.clientId,
    this.task,
    this.booking,
    this.busy,
  });

  final ItemKind kind;
  final String id;
  final String title;
  final DateTime starts;

  /// The same moment as [starts] for something without a length.
  final DateTime ends;
  final bool allDay;

  /// Done or cancelled.
  final bool over;
  final String? leadId;
  final String? clientId;
  final Task? task;
  final Booking? booking;
  final BusyTime? busy;

  /// The days it stands on. One that ends at midnight is not on the next day.
  bool isOn(DateTime day) {
    final next = DateTime(day.year, day.month, day.day + 1);
    return starts.isBefore(next) &&
        (starts == ends ? !starts.isBefore(day) : ends.isAfter(day));
  }
}

/// Everything with a date, in the order of time.
List<CalendarItem> calendarItems({
  Iterable<Task> tasks = const [],
  Iterable<Enrolment> enrolments = const [],
  Iterable<Message> messages = const [],
  Iterable<Booking> bookings = const [],
  Iterable<BusyTime> busy = const [],
}) {
  final meetings = {
    for (final b in bookings)
      if (b.fields['task_id'] case final String id) id,
  };
  return [
    for (final t in tasks)
      // The task of a booking is the booking.
      if (t.due != null && !t.cancelled && !meetings.contains(t.id))
        CalendarItem(
          kind: ItemKind.task,
          id: t.id,
          title: t.title,
          starts: t.due!,
          ends: t.due!,
          allDay: t.minutes == null,
          over: !t.open,
          leadId: t.leadId,
          clientId: t.clientId,
          task: t,
        ),
    for (final e in enrolments)
      if (e.state == EnrolmentState.running && e.nextAt != null)
        CalendarItem(
          kind: ItemKind.followUp,
          id: e.id,
          title: '${e.name}: ${e.person}',
          starts: e.nextAt!,
          ends: e.nextAt!,
          leadId: e.leadId,
          clientId: e.clientId,
        ),
    for (final m in messages)
      if (m.status == MailStatus.queued && !m.isAutomatic && m.sendAt != null)
        CalendarItem(
          kind: ItemKind.email,
          id: m.id,
          title: m.subject.isEmpty ? m.who : '${m.subject}: ${m.who}',
          starts: m.sendAt!,
          ends: m.sendAt!,
          leadId: m.leadId,
          clientId: m.clientId,
        ),
    for (final b in bookings)
      if (b.confirmed)
        CalendarItem(
          kind: ItemKind.booking,
          id: b.id,
          title: '${b.title}: ${b.name}',
          starts: b.starts,
          ends: b.ends,
          leadId: b.leadId,
          clientId: b.clientId,
          booking: b,
        ),
    for (final t in busy)
      CalendarItem(
        kind: ItemKind.busy,
        id: t.id,
        title: t.label,
        starts: t.starts,
        ends: t.ends,
        allDay: t.allDay,
        busy: t,
      ),
  ]..sort((a, b) {
    if (a.allDay != b.allDay && dayOf(a.starts) == dayOf(b.starts)) {
      return a.allDay ? -1 : 1;
    }
    return a.starts.compareTo(b.starts);
  });
}

/// Where an item stands beside others at the same time.
typedef Placed = ({CalendarItem item, int lane, int lanes});

/// Puts items that overlap side by side, up to three. What has no room comes
/// back as more, by the time where it starts.
({List<Placed> placed, List<List<CalendarItem>> more}) sideBySide(
  List<CalendarItem> items, {
  Duration shortest = const Duration(minutes: 30),
}) {
  DateTime end(CalendarItem i) {
    final least = i.starts.add(shortest);
    return i.ends.isAfter(least) ? i.ends : least;
  }

  final placed = <Placed>[];
  final more = <List<CalendarItem>>[];
  var group = <(CalendarItem, int)>[];
  final free = <DateTime>[];
  void close() {
    final lanes = free.length;
    final hidden = lanes > 3
        ? [
            for (final (item, lane) in group)
              if (lane > 1) item,
          ]
        : const <CalendarItem>[];
    if (hidden.isNotEmpty) more.add(hidden);
    for (final (item, lane) in group) {
      if (hidden.isEmpty || lane < 2) {
        placed.add((item: item, lane: lane, lanes: lanes > 3 ? 3 : lanes));
      }
    }
    group = [];
    free.clear();
  }

  for (final item in items) {
    if (free.isNotEmpty && free.every((t) => !t.isAfter(item.starts))) close();
    var lane = free.indexWhere((t) => !t.isAfter(item.starts));
    if (lane < 0) {
      lane = free.length;
      free.add(end(item));
    } else {
      free[lane] = end(item);
    }
    group.add((item, lane));
  }
  close();
  return (placed: placed, more: more);
}
