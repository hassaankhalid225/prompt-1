import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/calendar/domain/calendar_item.dart';

BookingPage _page({
  Json? hours,
  List<Json> off = const [],
  String zone = 'America/New_York',
}) => BookingPage({
  'id': 'p',
  'slug': 'lena',
  'time_zone': zone,
  'hours':
      hours ??
      {
        '1': [
          ['10:00', '12:00'],
        ],
      },
  'days_off': off,
  'types': [_type().fields],
});
MeetingType _type([Json change = const {}]) => MeetingType({
  ...MeetingType.usual,
  'id': 't',
  'name': 'Call',
  'after': 0,
  'notice': 0,
  ...change,
});
Booking _booking(String from, String until, {String id = 'b'}) => Booking(id, {
  'type_id': 't',
  'state': 'confirmed',
  'starts_at': from,
  'ends_at': until,
});

// Monday, 4 January 2027. New York is five hours behind.
final _monday = DateTime.utc(2027, 1, 4);
List<String> _free(
  BookingPage page,
  MeetingType type, {
  DateTime? now,
  DateTime? first,
  DateTime? last,
  List<Booking> bookings = const [],
  List<BusyTime> busy = const [],
  String? but,
}) => [
  for (final at in freeTimes(
    page,
    type,
    first: first ?? _monday,
    last: last ?? _monday,
    now: now ?? DateTime.utc(2027),
    bookings: bookings,
    busy: busy,
    but: but,
  ))
    at.toIso8601String().substring(5, 16),
];

void main() {
  test('times start in steps and end inside the hours', () {
    expect(_free(_page(), _type()), [
      '01-04T15:00', '01-04T15:30', '01-04T16:00', '01-04T16:30', //
    ]);
    expect(_free(_page(), _type({'minutes': 60, 'every': 60})), [
      '01-04T15:00', '01-04T16:00', //
    ]);
  });

  test('the notice, the days ahead and days off are kept', () {
    expect(
      _free(
        _page(),
        _type({'notice': 2}),
        now: DateTime.utc(2027, 1, 4, 14, 10),
      ),
      ['01-04T16:30'],
    );
    expect(_free(_page(), _type({'ahead': 2})), isEmpty);
    expect(
      _free(
        _page(
          off: [
            {'from': '2027-01-04', 'to': '2027-01-05'},
          ],
        ),
        _type(),
      ),
      isEmpty,
    );
  });

  test('bookings with their gaps, busy times and the most per day count', () {
    final booked = _booking('2027-01-04T15:30:00Z', '2027-01-04T16:00:00Z');
    expect(_free(_page(), _type(), bookings: [booked]), [
      '01-04T15:00', '01-04T16:00', '01-04T16:30', //
    ]);
    expect(_free(_page(), _type({'before': 15}), bookings: [booked]), [
      '01-04T15:00', '01-04T16:30', //
    ]);
    expect(_free(_page(), _type({'most': 1}), bookings: [booked]), isEmpty);
    expect(
      _free(_page(), _type({'most': 1}), bookings: [booked], but: 'b'),
      hasLength(4),
    );
    expect(
      _free(
        _page(),
        _type(),
        busy: const [
          BusyTime('x', {
            'starts_at': '2027-01-04T15:10:00Z',
            'ends_at': '2027-01-04T16:30:00Z',
          }),
        ],
      ),
      ['01-04T16:30'],
    );
  });

  test('a clock change moves the times, and leaves out the missing hour', () {
    // New York goes from 02:00 to 03:00 on Sunday, 14 March 2027.
    final page = _page(
      hours: {
        '7': [
          ['01:00', '04:00'],
        ],
      },
    );
    final day = DateTime.utc(2027, 3, 14);
    expect(
      _free(page, _type({'every': 60, 'ahead': 180}), first: day, last: day),
      ['03-14T06:00', '03-14T07:00'],
    );
  });

  test('names of pages and calendar files', () {
    expect(slugOf('  Léna & Co. Fischer '), 'l-na-co-fischer');
    expect(goodPageName('lena-f'), isTrue);
    expect(goodPageName('admin'), isFalse);
    expect(goodPageName('1a2'), isFalse);
    final file = calendarFile(
      uid: 'u',
      title: 'Call, first; ${'long ' * 20}',
      starts: DateTime.utc(2027, 1, 4, 15),
      ends: DateTime.utc(2027, 1, 4, 15, 30),
      now: DateTime.utc(2027),
    );
    expect(file, contains('DTSTART:20270104T150000Z\r\n'));
    expect(file, contains(r'Call\, first\;'.substring(0, 6)));
    expect(file.split('\r\n').every((l) => l.length <= 75), isTrue);
  });

  test('items at one time stand side by side, and the rest is counted', () {
    CalendarItem item(int i, int from, int minutes) => CalendarItem(
      kind: ItemKind.busy,
      id: '$i',
      title: '$i',
      starts: DateTime(2027, 1, 4, 10, from),
      ends: DateTime(2027, 1, 4, 10, from + minutes),
    );
    final two = sideBySide([item(1, 0, 60), item(2, 30, 60), item(3, 100, 30)]);
    expect(
      [for (final p in two.placed) (p.lane, p.lanes)],
      [
        (0, 2), (1, 2), (0, 1), //
      ],
    );
    final five = sideBySide([for (var i = 0; i < 5; i++) item(i, 0, 60)]);
    expect(five.placed, hasLength(2));
    expect(five.more.single, hasLength(3));
  });
}
