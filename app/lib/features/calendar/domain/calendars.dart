import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

typedef Json = Map<String, Object?>;

/// What the private address can give out, and whether it does at first.
enum FeedPart {
  bookings(true),
  tasks(true),
  days(false),
  followUps(false),
  dates(false);

  const FeedPart(this.atFirst);

  final bool atFirst;
}

/// Why another calendar can't be read, by the words of the function.
enum OutsideProblem { gone, notCalendar, big, other }

/// The private address for other calendar apps. The server keeps only a
/// scrambled form of it, so it is shown once.
@immutable
class CalendarFeed {
  const CalendarFeed(this._json);

  final Json _json;

  Set<FeedPart> get parts => {
    for (final name in _json['parts']! as List)
      ?FeedPart.values.asNameMap()[name],
  };
  bool get names => _json['names'] == true;
  DateTime? get readAt => _time(_json['read_at']);
}

/// A calendar elsewhere whose busy times block bookings here.
@immutable
class OutsideCalendar {
  const OutsideCalendar(this._json);

  final Json _json;

  String get id => _json['id']! as String;
  String get name => _json['name']! as String;
  String get host => _json['host'] as String? ?? '';
  DateTime? get readAt => _time(_json['read_at']);

  /// Busy times that are not over.
  int get times => _json['times'] as int? ?? 0;
  OutsideProblem? get problem => switch (_json['problem']) {
    null => null,
    'gone' => OutsideProblem.gone,
    'notCalendar' => OutsideProblem.notCalendar,
    'big' => OutsideProblem.big,
    _ => OutsideProblem.other,
  };
}

DateTime? _time(Object? value) =>
    value == null ? null : DateTime.parse('$value').toLocal();

@immutable
class CalendarLinks {
  const CalendarLinks({this.feed, this.outside = const []});

  factory CalendarLinks.of(Json json) => CalendarLinks(
    feed: switch (json['feed']) {
      final Json feed => CalendarFeed(feed),
      _ => null,
    },
    outside: [
      for (final row in json['outside']! as List) OutsideCalendar(row as Json),
    ],
  );

  static const most = 5;

  final CalendarFeed? feed;
  final List<OutsideCalendar> outside;
}

/// The server said no. [why] is `address`, `same`, `many`, `value` or `role`.
class CalendarRefused extends ServerTrouble {
  const CalendarRefused(this.why);

  final String why;
}

abstract interface class CalendarServer {
  Future<CalendarLinks> all(String workspaceId);

  /// Makes a new address and ends the old one. Returns the whole address.
  Future<String> makeFeed(String workspaceId);
  Future<void> setFeed(String workspaceId, {Set<FeedPart>? parts, bool? names});
  Future<void> endFeed(String workspaceId);

  /// Adds another calendar. Returns its id.
  Future<String> add(String workspaceId, String name, String address);
  Future<void> remove(String workspaceId, String id);

  /// Reads another calendar now.
  Future<void> read(String id);
}
