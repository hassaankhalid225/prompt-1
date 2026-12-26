import 'package:flutter/foundation.dart';
import 'package:tapish/core/format/zone_links.g.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:timezone/data/latest_10y.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

typedef Json = Map<String, Object?>;

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value).toLocal() : null;

final Map<String, tz.Location> _places = {};
bool _read = false;

/// A time zone by its name. Null for a name this version does not know.
tz.Location? zoneOf(String name) {
  if (!_read) {
    zones.initializeTimeZones();
    _read = true;
  }
  if (_places[name] case final place?) return place;
  try {
    return _places[name] = tz.getLocation(zoneLinks[name] ?? name);
  } on tz.LocationNotFoundException {
    return null;
  }
}

/// The clock of [zone] at [at], or [at] itself for an unknown zone.
DateTime inZone(DateTime at, String zone) => switch (zoneOf(zone)) {
  final place? => tz.TZDateTime.from(at, place),
  null => at.toLocal(),
};

enum MeetingPlace { video, phone, person, later }

enum QuestionKind { short, long, choice, phone }

/// BOOK-02. Held as it is stored, so an editor changes single fields.
@immutable
class MeetingType {
  const MeetingType(this.fields);

  static const Json usual = {
    'name': '',
    'slug': '',
    'about': '',
    'minutes': 30,
    'before': 0,
    'after': 15,
    'notice': 12,
    'ahead': 30,
    'most': 4,
    'every': 30,
    'place': 'video',
    'where': '',
    'questions': <Object?>[],
    'remind': 24,
    'note': '',
    'on': true,
  };

  final Json fields;

  String get id => '${fields['id']}';
  String get name => '${fields['name']}';
  String get slug => '${fields['slug']}';
  bool get on => fields['on'] == true;
  int get minutes => fields['minutes']! as int;
  int get before => fields['before']! as int;
  int get after => fields['after']! as int;
  int get notice => fields['notice']! as int;
  int get ahead => fields['ahead']! as int;
  int get most => fields['most']! as int;
  int get every => fields['every']! as int;
}

/// BOOK-01 and BOOK-03: the page of one member.
@immutable
class BookingPage {
  const BookingPage(this.fields);

  final Json fields;

  String get id => '${fields['id']}';
  String get slug => '${fields['slug']}';
  bool get on => fields['is_on'] == true;
  String get intro => fields['intro'] as String? ?? '';
  String get privacy => fields['privacy_url'] as String? ?? '';
  int get cutoff => fields['cutoff_hours'] as int? ?? 2;
  String get timeZone => '${fields['time_zone']}';
  bool get seenEmails => fields['emails_seen_at'] != null;

  /// The ranges of each weekday as "10:00" and "17:00". 1 is Monday.
  Map<int, List<(String, String)>> get hours => {
    for (final MapEntry(:key, :value)
        in (fields['hours'] as Map? ?? const <String, Object?>{}).entries)
      int.parse('$key'): [
        for (final range in value as List)
          ('${(range as List).first}', '${range.last}'),
      ],
  };
  List<Json> get daysOff =>
      (fields['days_off'] as List? ?? const []).cast<Json>();
  List<MeetingType> get types => [
    for (final type in (fields['types'] as List? ?? const []).cast<Json>())
      MeetingType(type),
  ];

  bool get hasHours => hours.values.any((ranges) => ranges.isNotEmpty);
  bool get canGoOn => seenEmails && hasHours && types.any((t) => t.on);
}

/// Turns ranges into what is stored.
Json hoursJson(Map<int, List<(String, String)>> hours) => {
  for (final MapEntry(:key, :value) in hours.entries)
    if (value.isNotEmpty)
      '$key': [
        for (final (from, until) in value) [from, until],
      ],
};

/// A part of an address made from words: "Intro call" is "intro-call".
String slugOf(String words, {int longest = 40}) {
  final slug = words
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return slug.length <= longest
      ? slug
      : slug.substring(0, longest).replaceAll(RegExp(r'-+$'), '');
}

/// Rule B1.
bool goodPageName(String name) =>
    RegExp(r'^[a-z][a-z0-9-]{2,39}$').hasMatch(name) &&
    !const {
      'admin', 'api', 'app', 'book', 'booking', 'help', 'manage', 'new', //
      'settings', 'support', 'tapish', 'www',
    }.contains(name);

/// CAL-03.
@immutable
class BusyTime {
  const BusyTime(this.id, this.fields);

  factory BusyTime.of(LocalRecord record) => BusyTime(record.id, record.fields);

  final String id;
  final Json fields;

  DateTime get starts => _time(fields['starts_at'])!;
  DateTime get ends => _time(fields['ends_at'])!;
  bool get allDay => fields['all_day'] == true;
  String get label => fields['label'] as String? ?? '';

  /// From another calendar, where it is changed.
  bool get outside => fields['outside_id'] != null;
}

/// CAL-04.
@immutable
class Booking {
  const Booking(this.id, this.fields);

  factory Booking.of(LocalRecord record) => Booking(record.id, record.fields);

  final String id;
  final Json fields;

  String get accountId => '${fields['account_id']}';
  String? get pageId => fields['page_id'] as String?;
  String get typeId => '${fields['type_id']}';
  String get title => '${fields['title']}';
  MeetingPlace get place =>
      MeetingPlace.values.asNameMap()[fields['place']] ?? MeetingPlace.later;
  String get placeWords => fields['place_words'] as String? ?? '';
  DateTime get starts => _time(fields['starts_at'])!;
  DateTime get ends => _time(fields['ends_at'])!;
  bool get confirmed => fields['state'] == 'confirmed';
  bool isPast(DateTime now) => !ends.isAfter(now);
  String get how => '${fields['how']}';
  String get name => '${fields['visitor_name']}';
  String get email => '${fields['visitor_email']}';
  String get phone => fields['visitor_phone'] as String? ?? '';
  String get zone => '${fields['visitor_zone']}';
  List<(String, String)> get answers => [
    for (final a in (fields['answers'] as List? ?? const []).cast<Json>())
      ('${a['label']}', '${a['answer']}'),
  ];
  String? get leadId => fields['lead_id'] as String?;
  String? get clientId => fields['client_id'] as String?;

  /// The first is the booking itself, the others are its moves.
  List<({DateTime at, DateTime? from, DateTime? to})> get history => [
    for (final h in (fields['history'] as List? ?? const []).cast<Json>())
      (at: _time(h['at'])!, from: _time(h['from']), to: _time(h['to'])),
  ];
  DateTime? get cancelledAt => _time(fields['cancelled_at']);
  String? get cancelledBy => fields['cancelled_by'] as String?;
  String get cancelledName => fields['cancelled_name'] as String? ?? '';
  String get cancelReason => fields['cancel_reason'] as String? ?? '';
}

/// Rule B3, as private.free_times() in the database. The days are dates in
/// the zone of the page. [but] is a booking that is being moved.
List<DateTime> freeTimes(
  BookingPage page,
  MeetingType type, {
  required DateTime first,
  required DateTime last,
  required DateTime now,
  Iterable<Booking> bookings = const [],
  Iterable<BusyTime> busy = const [],
  String? but,
}) {
  final zone = zoneOf(page.timeZone) ?? tz.UTC;
  final today = tz.TZDateTime.from(now, zone);
  DateTime date(DateTime d, [int more = 0]) =>
      DateTime.utc(d.year, d.month, d.day + more);
  final from = date(first).isBefore(date(today)) ? date(today) : date(first);
  final end = date(today, type.ahead);
  final until = date(last).isAfter(end) ? end : date(last);
  final others = [
    for (final b in bookings)
      if (b.confirmed && b.id != but) b,
  ];
  final types = {for (final t in page.types) t.id: t};
  final off = [
    for (final d in page.daysOff)
      (
        date(DateTime.parse('${d['from']}')),
        date(DateTime.parse('${d['to']}')),
      ),
  ];
  final hours = page.hours;
  int minutes(String clock) {
    final [h, m] = clock.split(':').map(int.parse).toList();
    return h * 60 + m;
  }

  bool meets(DateTime a, DateTime b, DateTime from, DateTime until) =>
      a.isBefore(until) && from.isBefore(b);
  final found = <DateTime>{};
  for (var day = from; !day.isAfter(until); day = date(day, 1)) {
    if (off.any((o) => !day.isBefore(o.$1) && !day.isAfter(o.$2))) continue;
    final booked = others.where((b) {
      return b.typeId == type.id &&
          date(tz.TZDateTime.from(b.starts, zone)) == day;
    }).length;
    if (booked >= type.most) continue;
    tz.TZDateTime at(int minute) {
      final first = tz.TZDateTime(
        zone,
        day.year,
        day.month,
        day.day,
        0,
        minute,
      );
      // A time that a clock change gives twice is the second one, as in the
      // database. Clocks move by an hour, on Lord Howe Island by half of one.
      for (final step in const [30, 60]) {
        final second = first.add(Duration(minutes: step));
        if (second.hour == first.hour && second.minute == first.minute) {
          return second;
        }
      }
      return first;
    }

    for (final (opens, closes)
        in hours[day.weekday] ?? const <(String, String)>[]) {
      final closed = at(minutes(closes));
      for (var m = minutes(opens); m <= minutes(closes); m += type.every) {
        final start = at(m);
        final ends = start.add(Duration(minutes: type.minutes));
        if (start.hour * 60 + start.minute != m % 1440 ||
            ends.isAfter(closed) ||
            start.isBefore(now.add(Duration(hours: type.notice)))) {
          continue;
        }
        final before = start.subtract(Duration(minutes: type.before));
        final after = ends.add(Duration(minutes: type.after));
        final taken =
            others.any((b) {
              final gaps = types[b.typeId];
              return meets(
                before,
                after,
                b.starts.subtract(Duration(minutes: gaps?.before ?? 0)),
                b.ends.add(Duration(minutes: gaps?.after ?? 0)),
              );
            }) ||
            busy.any((t) => meets(start, ends, t.starts, t.ends));
        if (!taken) found.add(start.toUtc());
      }
    }
  }
  return found.toList()..sort();
}

/// What the page setup needs to know of the server.
@immutable
class BookingState {
  const BookingState({required this.mail, this.screenUntil});

  /// Whether booking emails go out.
  final bool mail;

  /// Until when unknown people get none (Rule M12).
  final DateTime? screenUntil;
}

/// What only the server decides about bookings.
abstract interface class BookingServer {
  Future<BookingState> state(String workspaceId);
  Future<List<DateTime>> times(
    String pageId,
    String typeId, {
    required DateTime first,
    required DateTime last,
    String? booking,
  });

  /// False when the time was taken in the meantime.
  Future<bool> move(String bookingId, DateTime starts);

  /// False when there was nothing to cancel any more.
  Future<bool> cancel(String bookingId, String reason);
}

/// One calendar file (Rule K3).
String calendarFile({
  required String uid,
  required String title,
  required DateTime starts,
  required DateTime ends,
  required DateTime now,
  String place = '',
  int changes = 0,
}) {
  String time(DateTime t) =>
      '${t.toUtc().toIso8601String().substring(0, 19).replaceAll(RegExp('[-:]'), '')}Z';
  String words(String text) => text
      .replaceAll(r'\', r'\\')
      .replaceAll(RegExp(r'\r?\n'), r'\n')
      .replaceAllMapped(RegExp('[,;]'), (m) => '\\${m[0]}');
  // At most 75 bytes a line. The next one starts with a space.
  String folded(String line) {
    final out = StringBuffer();
    var length = 0;
    for (final rune in line.runes) {
      final bytes = rune < 0x80
          ? 1
          : rune < 0x800
          ? 2
          : rune < 0x10000
          ? 3
          : 4;
      if (length + bytes > 74) {
        out.write('\r\n ');
        length = 0;
      }
      out.writeCharCode(rune);
      length += bytes;
    }
    return '$out';
  }

  return [
    for (final line in [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//Tapish//Calendar//EN',
      'METHOD:PUBLISH',
      'BEGIN:VEVENT',
      'UID:$uid@tapish',
      'SEQUENCE:$changes',
      'DTSTAMP:${time(now)}',
      'DTSTART:${time(starts)}',
      'DTEND:${time(ends)}',
      'SUMMARY:${words(title)}',
      if (place.isNotEmpty) 'LOCATION:${words(place)}',
      'END:VEVENT',
      'END:VCALENDAR',
    ])
      '${folded(line)}\r\n',
  ].join();
}
