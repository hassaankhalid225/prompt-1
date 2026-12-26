import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/boards/domain/boards.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:uuid/uuid.dart';

/// The job boards in memory, for the demo and the tests. The only board is
/// made up: no real one is named or asked.
class MemoryBoards implements BoardsServer {
  MemoryBoards(this._backend, this._rows, {this._now = DateTime.now});

  final MemoryBackend _backend;
  final MemoryRows _rows;
  final DateTime Function() _now;

  final List<Json> listings = [];
  final List<Json> searches = [];
  final Set<String> on = {};

  /// What became of a listing: `hidden`, or the id of its lead.
  final Map<String, String> done = {};

  /// Empty when the server reads no board.
  List<String> boards = [];

  /// What the demo starts with.
  void learn() {
    boards = ['sample'];
    on.add('sample');
    void add(
      String id,
      int hours,
      int score,
      String title,
      String company,
      String place,
      List<String> tags,
      Json? pay,
      String about,
    ) => listings.add({
      'id': id,
      'board': 'sample',
      'url': 'https://board.example/jobs/$id',
      'apply_url': 'https://board.example/jobs/$id',
      'title': title,
      'company': company,
      'place': place,
      'work': 'Contract',
      'tags': tags,
      'pay': pay,
      'description': about,
      'posted_at': _now()
          .subtract(Duration(hours: hours))
          .toUtc()
          .toIso8601String(),
      'score': score,
      'why': 'line',
      'searches': ['demo-search'],
    });
    Json hourly(int low, int high) => {
      'min_minor': low,
      'max_minor': high,
      'currency': 'USD',
      'per': 'hour',
    };
    add(
      'demo-1',
      5,
      58,
      'Flutter developer for a fitness app',
      'Pulse Lane',
      'Europe, Americas',
      ['Flutter', 'Mobile'],
      hourly(4500, 6500),
      'We have a working app and need a freelance Flutter developer for '
          'three months.\n\n• Offline workouts\n• Payments\n• A new onboarding',
    );
    add(
      'demo-2',
      9,
      55,
      'Contract Node.js engineer',
      'Harbour Freight Notes',
      'Worldwide',
      ['Node.js', 'PostgreSQL'],
      hourly(5000, 5000),
      'Help us move our order system to a new API. The contract is for six '
          'weeks and can be extended.',
    );
    add(
      'demo-3',
      20,
      52,
      'React Native or Flutter app rescue',
      'Olive & Finch',
      'United Kingdom',
      ['React Native', 'Flutter'],
      null,
      'Our app crashes on new phones. We need a freelancer who can find out '
          'why and fix it.',
    );
    add(
      'demo-4',
      26,
      49,
      'Freelance mobile designer and developer',
      'Kite House',
      'Worldwide',
      ['Figma', 'Flutter'],
      {
        'min_minor': 400000,
        'max_minor': 600000,
        'currency': 'EUR',
        'per': 'month',
      },
      'Design and build a small Flutter app for families. Freelance, about '
          'four months.',
    );
    add(
      'demo-5',
      40,
      44,
      'Backend contractor, part time',
      'Quiet Metrics',
      'Canada',
      ['Node.js', 'AWS'],
      null,
      'Ten hours a week to look after our Node.js services.',
    );
    add(
      'demo-6',
      70,
      38,
      'Flutter tutor for a course',
      'Learnwell',
      'Worldwide',
      ['Teaching', 'Flutter'],
      hourly(2500, 3000),
      'Record twelve short lessons and answer questions of students. '
          'Freelance.',
    );
    searches.add({
      'id': 'demo-search',
      ...const JobSearch(
        name: 'Sample search',
        boards: ['sample'],
        lookFor: ['Flutter', 'Node.js'],
        leaveOut: ['Unpaid'],
      ).toJson(),
      'paused': false,
      'last_at': _now()
          .subtract(const Duration(minutes: 20))
          .toUtc()
          .toIso8601String(),
      'next_at': _now()
          .add(const Duration(minutes: 40))
          .toUtc()
          .toIso8601String(),
      'last_suggested': 6,
    });
  }

  MemberRole _role(String workspaceId) {
    if (_rows.failure case final failure?) throw failure;
    final mine = (_rows.tables['memberships'] ?? []).where(
      (m) =>
          m['workspace_id'] == workspaceId &&
          m['account_id'] == _rows.person() &&
          m['state'] == 'active',
    );
    if (mine.isEmpty) throw const AccessEnded();
    return MemberRole.parse(mine.first['role']);
  }

  void _manages(String workspaceId) {
    if (!_role(workspaceId).manages) throw const AccessEnded();
  }

  Iterable<Json> get _open => listings.where((l) => on.contains(l['board']));

  Iterable<Json> _found(JobSearch search) =>
      _open.where((l) => listingMatches(Listing(l), search));

  @override
  Future<JobBoards> all(String workspaceId) async {
    _role(workspaceId);
    return JobBoards({
      'boards': [
        for (final b in boards) {'name': b, 'on': on.contains(b)},
      ],
      'searches': [
        for (final s in searches)
          if (s['deleted'] != true) {...s},
      ],
      'suggestions': [
        for (final l in _open)
          if (!done.containsKey(l['id']) &&
              searches.any(
                (s) =>
                    s['deleted'] != true &&
                    ((l['searches'] as List?) ?? const []).contains(s['id']),
              ))
            {...l},
      ],
      'added_today': 0,
    });
  }

  @override
  Future<void> changeBoard(
    String workspaceId,
    String board, {
    required bool on,
  }) async {
    _manages(workspaceId);
    on ? this.on.add(board) : this.on.remove(board);
  }

  @override
  Future<JobSearch> changeSearch(
    String workspaceId,
    String action, {
    String? id,
    JobSearch? search,
  }) async {
    _manages(workspaceId);
    final Json row;
    if (action == 'new') {
      if (searches.where((s) => s['deleted'] != true).length >= 10) {
        throw const BoardRefused('limit');
      }
      row = {'id': const Uuid().v4(), 'paused': false};
      searches.add(row);
    } else {
      row = searches.firstWhere(
        (s) => s['id'] == id,
        orElse: () => throw const BoardRefused('gone'),
      );
    }
    if (search != null) row.addAll(search.toJson());
    switch (action) {
      case 'pause' || 'resume':
        row['paused'] = action == 'pause';
      case 'delete' || 'back':
        row['deleted'] = action == 'delete';
    }
    if (const {'new', 'save', 'run', 'resume'}.contains(action)) {
      final now = JobSearch.of(row);
      final found = {for (final l in _found(now)) l['id']};
      for (final l in listings) {
        final by = {...((l['searches'] as List?) ?? const [])};
        found.contains(l['id']) ? by.add(row['id']) : by.remove(row['id']);
        l['searches'] = by.toList();
        l['why'] = now.addStrong ? 'line' : 'only';
      }
      row
        ..['last_at'] = _now().toUtc().toIso8601String()
        ..['next_at'] = _now()
            .add(const Duration(hours: 1))
            .toUtc()
            .toIso8601String()
        ..['last_suggested'] = found.length;
    }
    return JobSearch.of(row);
  }

  @override
  Future<SearchPreview> preview(String workspaceId, JobSearch search) async {
    _role(workspaceId);
    final found = _found(search).toList();
    return (count: found.length, listings: [for (final l in found) Listing(l)]);
  }

  @override
  Future<String?> changeSuggestion(
    String workspaceId,
    String listing,
    String action,
  ) async {
    _role(workspaceId);
    final row = listings.firstWhere(
      (l) => l['id'] == listing,
      orElse: () => throw const BoardRefused('gone'),
    );
    switch (action) {
      case 'hide':
        done[listing] = 'hidden';
      case 'back':
        final lead = done.remove(listing);
        if (lead != null && lead != 'hidden') {
          _backend.serverWrites(SyncTable.leads, lead, workspaceId, {
            'deleted_at': _now().toUtc().toIso8601String(),
          });
        }
      case 'save':
        final id = done[listing] = const Uuid().v4();
        final now = _now().toUtc().toIso8601String();
        _backend.serverWrites(SyncTable.leads, id, workspaceId, {
          ...Listing(row).asLead,
          'via': boardTitle(row['board']! as String),
          'stage': 'fresh',
          'stage_at': now,
          'ai_reading_allowed': row['board'] == 'jobicy',
        });
        return id;
    }
    return null;
  }
}
