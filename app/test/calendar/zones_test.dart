import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:timezone/data/latest_all.dart' as all;
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('every zone on offer has the clock of the complete zone data', () {
    // Read ours first: both kinds of data fill one place.
    final ours = {for (final name in timeZones) name: zoneOf(name)};
    all.initializeTimeZones();
    for (final name in timeZones) {
      final own = ours[name];
      expect(own, isNotNull, reason: name);
      final full = tz.getLocation(name);
      for (
        var at = DateTime.utc(2026, 1, 1, 1);
        at.year < 2031;
        at = at.add(const Duration(days: 3))
      ) {
        final (a, b) = (
          tz.TZDateTime.from(at, own!),
          tz.TZDateTime.from(at, full),
        );
        if (a.timeZoneOffset != b.timeZoneOffset) fail('$name at $at');
      }
    }
  });
  test('the clock of a visitor in Amsterdam', () {
    expect(inZone(DateTime.utc(2027, 1, 4, 15), 'Europe/Amsterdam').hour, 16);
  });
}
