import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/calendar/domain/booking.dart';

/// The member's side of supabase/migrations/20270102000010_calendar_and_
/// booking.sql in memory. It has no public page and sends no emails.
class MemoryBooking implements BookingServer {
  MemoryBooking(this._backend, this._rows, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final MemoryBackend _backend;
  final MemoryRows _rows;
  final DateTime Function() _now;

  Iterable<Json> _all(SyncTable table) =>
      _backend.tables[table]!.values.where((r) => r['deleted_at'] == null);

  @override
  Future<BookingState> state(String workspaceId) async =>
      const BookingState(mail: false);

  @override
  Future<List<DateTime>> times(
    String pageId,
    String typeId, {
    required DateTime first,
    required DateTime last,
    String? booking,
  }) async {
    final row = _rows.tables['booking_pages']
        ?.where((p) => p['id'] == pageId)
        .firstOrNull;
    if (row == null) return const [];
    final page = BookingPage(row);
    var type = page.types.where((t) => t.id == typeId).firstOrNull;
    if (type == null) return const [];
    final bookings = [
      for (final b in _all(SyncTable.bookings)) Booking('${b['id']}', b),
    ];
    if (bookings.where((b) => b.id == booking).firstOrNull case final moved?) {
      type = MeetingType({
        ...type.fields,
        'minutes': moved.ends.difference(moved.starts).inMinutes,
      });
    }
    return freeTimes(
      page,
      type,
      first: first,
      last: last,
      now: _now(),
      but: booking,
      bookings: bookings,
      busy: [
        for (final b in _all(SyncTable.busyTimes)) BusyTime('${b['id']}', b),
      ],
    );
  }

  Json? _open(String id) {
    final row = _backend.tables[SyncTable.bookings]![id];
    return row == null ||
            row['state'] != 'confirmed' ||
            Booking(id, row).isPast(_now())
        ? null
        : row;
  }

  @override
  Future<bool> move(String bookingId, DateTime starts) async {
    final row = _open(bookingId);
    if (row == null) return false;
    final held = Booking(bookingId, row);
    if (held.pageId case final page?) {
      final day = starts.toUtc();
      final free = await times(
        page,
        held.typeId,
        first: day.subtract(const Duration(days: 1)),
        last: day.add(const Duration(days: 1)),
        booking: bookingId,
      );
      if (!free.contains(day)) return false;
    }
    final now = _now().toUtc().toIso8601String();
    final to = starts.toUtc();
    final task = row['task_id'];
    _backend.serverWrites(
      SyncTable.bookings,
      bookingId,
      '${row['workspace_id']}',
      {
        'starts_at': to.toIso8601String(),
        'ends_at': to.add(held.ends.difference(held.starts)).toIso8601String(),
        'moves': (row['moves'] as int? ?? 0) + 1,
        'history': [
          ...(row['history'] as List? ?? const []),
          {
            'at': now,
            'what': 'moved',
            'from': held.starts.toUtc().toIso8601String(),
            'to': to.toIso8601String(),
            'by': 'member',
          },
        ],
      },
    );
    if (task is String && _backend.tables[SyncTable.tasks]![task] != null) {
      final local = starts.toLocal();
      String two(int n) => '$n'.padLeft(2, '0');
      _backend.serverWrites(SyncTable.tasks, task, '${row['workspace_id']}', {
        'due_on': '${local.year}-${two(local.month)}-${two(local.day)}',
        'due_at': '${two(local.hour)}:${two(local.minute)}',
      });
    }
    return true;
  }

  @override
  Future<bool> cancel(String bookingId, String reason) async {
    final row = _open(bookingId);
    if (row == null) return false;
    final now = _now().toUtc().toIso8601String();
    _backend.serverWrites(
      SyncTable.bookings,
      bookingId,
      '${row['workspace_id']}',
      {
        'state': 'cancelled',
        'cancelled_at': now,
        'cancelled_by': 'member',
        'cancelled_name': _backend.names[_rows.person()],
        'cancel_reason': reason.isEmpty ? null : reason,
      },
    );
    if (row['task_id'] case final String task) {
      _backend.serverWrites(SyncTable.tasks, task, '${row['workspace_id']}', {
        'done_at': now,
        'cancelled': 'booking',
      });
    }
    return true;
  }
}
