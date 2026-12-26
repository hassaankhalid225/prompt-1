import 'package:flutter/foundation.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

typedef Json = Map<String, Object?>;

/// The server said no, for a reason the person can do something about.
class BoardRefused extends ServerTrouble {
  const BoardRefused(this.why);

  final String why;
}

/// How the boards write their own names.
String boardTitle(String board) => switch (board) {
  'jobicy' => 'Jobicy',
  'himalayas' => 'Himalayas',
  'remoteok' => 'Remote OK',
  _ => 'Sample board',
};

/// The board of a lead that came from one, by the name it carries.
bool boardAllowsAi(String title) => title == 'Jobicy';

enum PayPeriod { hour, day, week, month, year }

@immutable
class ListingPay {
  const ListingPay(this.minor, this.maxMinor, this.currency, this.per);

  static ListingPay? of(Object? json) {
    if (json is! Json) return null;
    final per = PayPeriod.values.asNameMap()[json['per']];
    final low = json['min_minor'] as int?;
    final high = json['max_minor'] as int?;
    final currency = json['currency'] as String?;
    return per == null || currency == null || (low ?? high) == null
        ? null
        : ListingPay(low, high, currency, per);
  }

  /// Null when only the highest pay is known.
  final int? minor;
  final int? maxMinor;
  final String currency;
  final PayPeriod per;
}

/// A public listing of a board, with what this workspace knows about it.
@immutable
class Listing {
  const Listing(this._json);

  final Json _json;

  String _text(String key) => _json[key] as String? ?? '';
  String get id => _json['id']! as String;
  String get board => _json['board']! as String;
  String get url => _text('url');

  /// The link that the board gives for applying, unchanged.
  String get applyUrl => _text('apply_url');
  String get title => _text('title');
  String get company => _text('company');
  String get place => _text('place');
  String get work => _text('work');
  List<String> get tags => ((_json['tags'] as List?) ?? const []).cast();
  ListingPay? get pay => ListingPay.of(_json['pay']);
  String get description => _text('description');
  DateTime get postedAt => DateTime.parse(_json['posted_at']! as String);
  int get score => _json['score'] as int? ?? 0;

  /// Why no search added it: `line`, `limit` or `only`.
  String? get why => _json['why'] as String?;
  List<String> get searches =>
      ((_json['searches'] as List?) ?? const []).cast();

  /// The columns a lead made of it has.
  Json get asLead {
    final hourly = pay?.per == PayPeriod.hour ? pay : null;
    return {
      'title': title,
      'description': description,
      'link': url,
      'client_company': company,
      'skills': tags,
      'relationship': 'publicPost',
      'posted_at': postedAt.toUtc().toIso8601String(),
      'source': 'jobBoard',
      if (hourly != null) ...{
        'value_minor': hourly.minor ?? hourly.maxMinor,
        'budget_max_minor': hourly.minor == null ? null : hourly.maxMinor,
        'value_currency': hourly.currency,
        'budget_kind': 'hourly',
      },
    };
  }

  /// What the score reads, as the server reads it.
  LeadFacts facts(SimpleReader reader, DateTime now) {
    final row = asLead;
    final found = listingFields(
      reader
          .read(
            '$title\n\n$description',
            link: url,
            now: now,
            today: DateTime(now.year, now.month, now.day),
          )
          .fields(),
    );
    return LeadFacts.ofRow({
      ...found,
      ...row,
      if (tags.isEmpty) 'skills': found['skills'],
    });
  }
}

enum SearchEvery { hour, day, week }

/// A saved search.
@immutable
class JobSearch {
  const JobSearch({
    required this.name,
    required this.boards,
    required this.lookFor,
    this.id,
    this.leaveOut = const [],
    this.contractOnly = true,
    this.every = SearchEvery.hour,
    this.minutes = 480,
    this.weekday = 1,
    this.addStrong = true,
    this.line = 60,
    this.paused = false,
    this.lastAt,
    this.nextAt,
    this.lastAdded = 0,
    this.lastSuggested = 0,
  });

  factory JobSearch.of(Json json) {
    List<String> words(String key) => ((json[key] as List?) ?? const []).cast();
    DateTime? time(String key) => switch (json[key]) {
      final String at => DateTime.parse(at),
      _ => null,
    };
    final [hour, minute, ...] = (json['at_time'] as String? ?? '08:00')
        .split(':')
        .map(int.parse)
        .toList();
    return JobSearch(
      id: json['id'] as String?,
      name: json['name']! as String,
      boards: words('boards'),
      lookFor: words('look_for'),
      leaveOut: words('leave_out'),
      contractOnly: json['contract_only'] as bool? ?? true,
      every: SearchEvery.values.asNameMap()[json['every']] ?? SearchEvery.hour,
      minutes: hour * 60 + minute,
      weekday: json['weekday'] as int? ?? 1,
      addStrong: json['add_strong'] as bool? ?? true,
      line: json['line'] as int? ?? 60,
      paused: json['paused'] as bool? ?? false,
      lastAt: time('last_at'),
      nextAt: time('next_at'),
      lastAdded: json['last_added'] as int? ?? 0,
      lastSuggested: json['last_suggested'] as int? ?? 0,
    );
  }

  /// Null before it is saved.
  final String? id;
  final String name;
  final List<String> boards;
  final List<String> lookFor;
  final List<String> leaveOut;
  final bool contractOnly;
  final SearchEvery every;

  /// The time of day in the workspace's time zone.
  final int minutes;

  /// 1 is Monday.
  final int weekday;
  final bool addStrong;

  /// The score from which a match goes to the inbox.
  final int line;
  final bool paused;
  final DateTime? lastAt;
  final DateTime? nextAt;
  final int lastAdded;
  final int lastSuggested;

  Json toJson() => {
    'name': name,
    'boards': boards,
    'look_for': lookFor,
    'leave_out': leaveOut,
    'contract_only': contractOnly,
    'every': every.name,
    'at_time':
        '${'${minutes ~/ 60}'.padLeft(2, '0')}:${'${minutes % 60}'.padLeft(2, '0')}',
    'weekday': weekday,
    'add_strong': addStrong,
    'line': line,
  };

  JobSearch copyWith({
    String? name,
    List<String>? boards,
    List<String>? lookFor,
    List<String>? leaveOut,
    bool? contractOnly,
    SearchEvery? every,
    int? minutes,
    int? weekday,
    bool? addStrong,
    int? line,
  }) => JobSearch(
    id: id,
    name: name ?? this.name,
    boards: boards ?? this.boards,
    lookFor: lookFor ?? this.lookFor,
    leaveOut: leaveOut ?? this.leaveOut,
    contractOnly: contractOnly ?? this.contractOnly,
    every: every ?? this.every,
    minutes: minutes ?? this.minutes,
    weekday: weekday ?? this.weekday,
    addStrong: addStrong ?? this.addStrong,
    line: line ?? this.line,
    paused: paused,
    lastAt: lastAt,
    nextAt: nextAt,
    lastAdded: lastAdded,
    lastSuggested: lastSuggested,
  );
}

typedef BoardChoice = ({String name, bool on, DateTime? readAt});

/// Everything the screens of the job boards show.
@immutable
class JobBoards {
  JobBoards(Json json)
    : boards = [
        for (final b in ((json['boards'] as List?) ?? const []).cast<Json>())
          (
            name: b['name']! as String,
            on: b['on'] as bool? ?? false,
            readAt: switch (b['read_at']) {
              final String at => DateTime.parse(at),
              _ => null,
            },
          ),
      ],
      searches = [
        for (final s in ((json['searches'] as List?) ?? const []).cast<Json>())
          JobSearch.of(s),
      ],
      suggestions = [
        for (final l
            in ((json['suggestions'] as List?) ?? const []).cast<Json>())
          Listing(l),
      ],
      addedToday = json['added_today'] as int? ?? 0;

  /// The boards that the server reads. Empty: the feature does not exist.
  final List<BoardChoice> boards;
  final List<JobSearch> searches;
  final List<Listing> suggestions;
  final int addedToday;

  List<String> get on => [
    for (final b in boards)
      if (b.on) b.name,
  ];
}

typedef SearchPreview = ({int count, List<Listing> listings});

/// The rules are in supabase/migrations/20270111000021_job_boards.sql.
abstract interface class BoardsServer {
  Future<JobBoards> all(String workspaceId);

  Future<void> changeBoard(
    String workspaceId,
    String board, {
    required bool on,
  });

  /// [action] is new, save, pause, resume, run, delete or back.
  Future<JobSearch> changeSearch(
    String workspaceId,
    String action, {
    String? id,
    JobSearch? search,
  });

  /// The listings on the server that a search would match now, at most 100 of
  /// them, and how many there are.
  Future<SearchPreview> preview(String workspaceId, JobSearch search);

  /// [action] is save, hide or back. The id of the lead when it became one.
  Future<String?> changeSuggestion(
    String workspaceId,
    String listing,
    String action,
  );
}

/// Listings that a search matches, for the demo and the tests. The server has
/// the same rule in `private.matches`.
bool listingMatches(Listing listing, JobSearch search) {
  final words = [
    listing.title,
    ...listing.tags,
    listing.description,
  ].join(' ').toLowerCase();
  bool has(String word) => RegExp(
    r'(^|[^\p{L}\p{N}])' +
        RegExp.escape(word.trim().toLowerCase()) +
        r'($|[^\p{L}\p{N}+#])',
    unicode: true,
  ).hasMatch(words);
  return search.boards.contains(listing.board) &&
      (!search.contractOnly ||
          listing.work.toLowerCase().contains('contract') ||
          has('freelance') ||
          has('freelancer')) &&
      search.lookFor.any(has) &&
      !search.leaveOut.any(has);
}
