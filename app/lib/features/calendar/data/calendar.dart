import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final bookingServerProvider = Provider<BookingServer?>((ref) => null);

/// Where the web app is, for the address of the booking page. The web build
/// knows it by itself.
const _site = String.fromEnvironment('SITE_URL');
String? siteAddress() => _site.isNotEmpty
    ? _site
    : kIsWeb
    ? Uri.base.origin
    : null;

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

final StreamProvider<List<BusyTime>> busyTimesProvider = _all(
  SyncTable.busyTimes,
  BusyTime.of,
);
final StreamProvider<List<Booking>> bookingsProvider = _all(
  SyncTable.bookings,
  Booking.of,
);

/// The page of the signed-in person. [page] is null before it was set up.
@immutable
class BookingSetup {
  const BookingSetup({required this.state, required this.page});

  final BookingState state;
  final BookingPage? page;
}

final FutureProvider<BookingSetup?> bookingSetupProvider =
    FutureProvider.autoDispose<BookingSetup?>((ref) async {
      final server = ref.watch(bookingServerProvider);
      final rows = ref.watch(rowServerProvider);
      final person = ref.watch(accountProvider)?.id;
      final workspace = ref.watch(
        myWorkspaceProvider.select((w) => w.value?.id),
      );
      final online = ref.watch(onlineProvider).value ?? true;
      if (server == null ||
          rows == null ||
          person == null ||
          workspace == null ||
          !online) {
        return null;
      }
      final (state, pages) = await (
        server.state(workspace),
        rows.read(
          'booking_pages',
          where: {'workspace_id': workspace, 'account_id': person},
        ),
      ).wait;
      return BookingSetup(
        state: state,
        page: pages.isEmpty ? null : BookingPage(pages.first),
      );
    });

class CalendarChanges {
  CalendarChanges(this._device, this._server, this._rows, this._person);

  final Device _device;
  final BookingServer _server;
  final RowServer _rows;
  final String _person;

  Future<void> addBusy(Json fields) => _device.change(
    (store) =>
        store.insertRecord(_device.workspaceId, SyncTable.busyTimes, fields),
  );
  Future<void> editBusy(String id, Json fields) => _device.change(
    (store) => store.updateRecord(SyncTable.busyTimes, id, fields),
  );
  Future<void> removeBusy(String id) =>
      _device.change((store) => store.deleteRecord(SyncTable.busyTimes, id));

  Future<bool> move(String bookingId, DateTime starts) async {
    try {
      return await _server.move(bookingId, starts);
    } finally {
      await _device.engine.sync();
    }
  }

  Future<bool> cancel(String bookingId, String reason) async {
    try {
      return await _server.cancel(bookingId, reason);
    } finally {
      await _device.engine.sync();
    }
  }

  /// Makes the page under a name that is free.
  Future<void> makePage({
    required String name,
    required String timeZone,
    required MeetingType first,
  }) async {
    var slug = slugOf(name, longest: 34);
    if (!goodPageName(slug)) slug = 'meet-$slug'.replaceAll(RegExp(r'-$'), '');
    for (var tries = 0; ; tries++) {
      try {
        return await _rows.insert('booking_pages', {
          'workspace_id': _device.workspaceId,
          'account_id': _person,
          'slug': tries == 0 ? slug : '$slug-${1000 + Random().nextInt(9000)}',
          'time_zone': timeZone,
          'types': [first.fields],
        });
      } on ValueRefused {
        if (tries == 3) rethrow;
      }
    }
  }

  Future<void> setPage(BookingPage page, Json fields) =>
      _rows.update('booking_pages', where: {'id': page.id}, fields: fields);
}

/// Null until the workspace is open.
final Provider<CalendarChanges?> calendarChangesProvider =
    Provider.autoDispose<CalendarChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      final server = ref.watch(bookingServerProvider);
      final rows = ref.watch(rowServerProvider);
      final person = ref.watch(accountProvider)?.id;
      return device == null || server == null || rows == null || person == null
          ? null
          : CalendarChanges(device, server, rows, person);
    });
