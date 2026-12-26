import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/crm/domain/task.dart';

/// The booking functions of the database.
class SupabaseBooking implements BookingServer {
  SupabaseBooking(this._client);

  final SupabaseClient _client;

  Future<T> _call<T>(String name, Json params) =>
      callSupabase(() => _client.rpc<T>(name, params: params));

  @override
  Future<BookingState> state(String workspaceId) async {
    final found = await _call<Json>('booking_state', {
      'workspace': workspaceId,
    });
    return BookingState(
      mail: found['mail'] == true,
      screenUntil: switch (found['screen_until']) {
        final String at => DateTime.parse(at).toLocal(),
        _ => null,
      },
    );
  }

  @override
  Future<List<DateTime>> times(
    String pageId,
    String typeId, {
    required DateTime first,
    required DateTime last,
    String? booking,
  }) async => [
    for (final at in await _call<List<Object?>>('my_free_times', {
      'page': pageId,
      'type': typeId,
      'first_day': dayText(first),
      'last_day': dayText(last),
      'booking': booking,
    }))
      DateTime.parse('$at').toUtc(),
  ];

  @override
  Future<bool> move(String bookingId, DateTime starts) => _call(
    'move_booking',
    {'booking': bookingId, 'starts': starts.toUtc().toIso8601String()},
  );

  @override
  Future<bool> cancel(String bookingId, String reason) => _call(
    'cancel_booking',
    {'booking': bookingId, 'reason': reason.isEmpty ? null : reason},
  );
}
