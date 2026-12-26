import 'package:tapish/features/calendar/domain/calendars.dart';

/// Calendars in memory, for the demo and the tests. Nothing is read.
class MemoryCalendars implements CalendarServer {
  Json? feed;
  final List<Json> outside = [];
  int _made = 0;

  /// What the demo starts with.
  void learn() => outside.add({
    'id': 'demo-calendar',
    'name': 'Family',
    'host': 'calendar.google.com',
    'read_at': DateTime.now()
        .subtract(const Duration(minutes: 12))
        .toIso8601String(),
    'times': 1,
  });

  @override
  Future<CalendarLinks> all(String workspaceId) async => CalendarLinks.of({
    'feed': feed == null ? null : {...feed!},
    'outside': [
      for (final row in outside) {...row},
    ],
  });

  @override
  Future<String> makeFeed(String workspaceId) async {
    feed = {
      'parts': [
        for (final part in FeedPart.values)
          if (part.atFirst) part.name,
      ],
      'names': true,
      ...?feed,
      'read_at': null,
    };
    return 'https://example.com/calendar/feed/sample-${++_made}.ics';
  }

  @override
  Future<void> setFeed(
    String workspaceId, {
    Set<FeedPart>? parts,
    bool? names,
  }) async => feed = {
    ...?feed,
    if (parts != null) 'parts': [for (final part in parts) part.name],
    'names': ?names,
  };

  @override
  Future<void> endFeed(String workspaceId) async => feed = null;

  @override
  Future<String> add(String workspaceId, String name, String address) async {
    final link = Uri.tryParse(
      address.trim().replaceFirst(RegExp('^webcals?:'), 'https:'),
    );
    if (link == null || link.scheme != 'https' || !link.host.contains('.')) {
      throw const CalendarRefused('address');
    }
    if (outside.any((row) => row['address'] == '$link')) {
      throw const CalendarRefused('same');
    }
    final id = 'calendar-${++_made}';
    outside.add({
      'id': id,
      'name': name,
      'host': link.host,
      'address': '$link',
    });
    return id;
  }

  @override
  Future<void> remove(String workspaceId, String id) async =>
      outside.removeWhere((row) => row['id'] == id);

  @override
  Future<void> read(String id) async {
    for (final row in outside.where((row) => row['id'] == id)) {
      row['read_at'] = DateTime.now().toIso8601String();
    }
  }
}
