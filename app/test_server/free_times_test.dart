// The free times of the app against those of the database, on made-up pages.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:uuid/uuid.dart';

import 'sync_server_test.dart' show quote, sql;

void main() {
  test('the app and the database find the same free times', () async {
    final chance = Random(7);
    T one<T>(List<T> list) => list[chance.nextInt(list.length)];
    String clock(int minutes) =>
        '${'${minutes ~/ 60}'.padLeft(2, '0')}:'
        '${'${minutes % 60}'.padLeft(2, '0')}';
    var found = 0;
    for (var round = 0; round < 60; round++) {
      final ana = const Uuid().v4();
      final workspace = const Uuid().v4();
      // Weeks in which clocks change, and a quiet one.
      final now = one([
        DateTime.utc(2027, 3, 11, 9, 20),
        DateTime.utc(2027, 3, 25, 22, 40),
        DateTime.utc(2027, 10, 29, 3),
        DateTime.utc(2027, 7, 5, 12, 5),
      ]);
      final hours = <String, Object?>{};
      for (var day = 1; day <= 7; day++) {
        final from = chance.nextInt(20) * 30;
        if (chance.nextInt(5) > 0) {
          hours['$day'] = [
            [clock(from), clock(from + 240)],
            if (chance.nextBool()) [clock(from + 300), clock(from + 600)],
          ];
        }
      }
      Json type(String id) => {
        ...MeetingType.usual,
        'id': id,
        'slug': id,
        'name': id,
        'place': 'later',
        'where': '',
        'minutes': one([15, 30, 45, 60, 90]),
        'before': one([0, 10, 30]),
        'after': one([0, 15, 60]),
        'notice': one([0, 4, 24]),
        'ahead': one([3, 14, 60]),
        'most': one([1, 2, 8]),
        'every': one([15, 30, 60]),
      };
      final types = [type('a'), type('b')];
      final page = <String, Object?>{
        'id': const Uuid().v4(),
        'slug': 'page-$round',
        'time_zone': one([
          'America/New_York', 'Europe/Amsterdam', 'Asia/Kolkata', //
          'Australia/Lord_Howe', 'America/Chicago', 'Pacific/Auckland',
        ]),
        'hours': hours,
        'days_off': [
          if (chance.nextBool()) {'from': '2027-03-13', 'to': '2027-03-14'},
          if (chance.nextBool()) {'from': '2027-07-07', 'to': '2027-07-07'},
        ],
        'types': types,
      };
      DateTime moment() => DateTime.utc(
        now.year,
        now.month,
        now.day,
        chance.nextInt(24 * 12),
        one([0, 15, 30]),
      );
      final bookings = [
        for (var i = 0; i < 6; i++)
          () {
            final kind = one(types);
            final starts = moment();
            return <String, Object?>{
              'id': const Uuid().v4(),
              'type_id': kind['id'],
              'state': i == 0 ? 'cancelled' : 'confirmed',
              'starts_at': starts.toIso8601String(),
              'ends_at': starts
                  .add(Duration(minutes: kind['minutes']! as int))
                  .toIso8601String(),
              '_from': starts
                  .subtract(Duration(minutes: kind['before']! as int))
                  .toIso8601String(),
              '_to': starts
                  .add(
                    Duration(
                      minutes:
                          (kind['minutes']! as int) + (kind['after']! as int),
                    ),
                  )
                  .toIso8601String(),
            };
          }(),
      ];
      // The database takes no two bookings that touch.
      final taken = <Json>[];
      bookings.removeWhere((b) {
        final clash = taken.any(
          (t) =>
              '${b['_from']}'.compareTo('${t['_to']}') < 0 &&
              '${t['_from']}'.compareTo('${b['_to']}') < 0,
        );
        if (!clash) taken.add(b);
        return clash;
      });
      final busy = [
        for (var i = 0; i < 2; i++)
          () {
            final starts = moment();
            return <String, Object?>{
              'starts_at': starts.toIso8601String(),
              'ends_at': starts.add(const Duration(hours: 5)).toIso8601String(),
            };
          }(),
      ];
      final first = DateTime.utc(now.year, now.month, now.day - 1);
      final last = DateTime.utc(now.year, now.month, now.day + 12);
      final but = chance.nextBool() ? bookings.last['id']! as String : null;
      String text(Object? value) => quote(value!);
      String json(Object? value) => '${quote(jsonEncode(value))}::jsonb';
      final answer = await sql('''
insert into auth.users (id) values (${quote(ana)});
set request.jwt.claim.sub = ${quote(ana)};
select public.create_workspace(${quote(workspace)}, 'Northlight');
set session_replication_role = replica;
insert into public.booking_pages (id, workspace_id, account_id, slug, time_zone, hours, days_off, types)
values (${text(page['id'])}, ${quote(workspace)}, ${quote(ana)}, ${text(page['slug'])},
  ${text(page['time_zone'])}, ${json(hours)}, ${json(page['days_off'])}, ${json(types)});
${[for (final b in bookings) '''
insert into public.bookings (id, workspace_id, account_id, type_id, title, place, starts_at, ends_at, blocked, state, how, visitor_name, visitor_email, visitor_zone)
values (${text(b['id'])}, ${quote(workspace)}, ${quote(ana)}, ${text(b['type_id'])}, 't', 'later', ${text(b['starts_at'])}, ${text(b['ends_at'])},
  tstzrange(${text(b['_from'])}, ${text(b['_to'])}), ${text(b['state'])}, 'known', 'V', 'v@example.com', 'UTC');'''].join('\n')}
${[for (final b in busy) '''
insert into public.busy_times (id, workspace_id, account_id, starts_at, ends_at)
values (gen_random_uuid(), ${quote(workspace)}, ${quote(ana)}, ${text(b['starts_at'])}, ${text(b['ends_at'])});'''].join('\n')}
select coalesce(jsonb_agg(extract(epoch from t)::bigint order by t), '[]')
from public.booking_pages p, private.free_times(p, p.types -> 0, '${first.toIso8601String()}'::date, '${last.toIso8601String()}'::date,
  ${text(now.toIso8601String())}, ${but == null ? 'null' : quote(but)}) t
where p.id = ${text(page['id'])};
''');
      final ours = freeTimes(
        BookingPage(page),
        MeetingType(types.first),
        first: first,
        last: last,
        now: now,
        bookings: [for (final b in bookings) Booking('${b['id']}', b)],
        busy: [for (final b in busy) BusyTime('x', b)],
        but: but,
      );
      expect(
        [for (final t in ours) t.millisecondsSinceEpoch ~/ 1000],
        jsonDecode(answer),
        reason: '$round ${jsonEncode(page)}',
      );
      found += ours.length;
    }
    // The pages had times to compare.
    expect(found, greaterThan(300));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
