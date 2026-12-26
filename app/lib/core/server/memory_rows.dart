import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// A server in memory, for tests and for building the app without keys. It
/// belongs to one signed-in person at a time: [person].
class MemoryRows implements RowServer {
  MemoryRows(this.person, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final String? Function() person;
  final DateTime Function() _now;
  final Map<String, List<Map<String, Object?>>> tables = {};

  /// Set by a test to make every call fail until it is cleared.
  SyncFailure? failure;

  List<Map<String, Object?>> _table(String name) =>
      tables.putIfAbsent(name, () => []);

  /// The plan that counts now, as public.current_plan says it.
  String planOf(String workspaceId) {
    final row = _table('entitlements')
        .where((e) => e['workspace_id'] == workspaceId)
        .firstOrNull;
    final now = _now();
    bool runs(String field) =>
        DateTime.tryParse('${row?[field]}')?.isAfter(now) ?? false;
    final paid = row?['paid_plan'] as String? ?? 'free';
    return paid != 'free' &&
            (row?['access_until'] == null || runs('access_until'))
        ? paid
        : runs('trial_ends_at')
        ? 'pro'
        : 'free';
  }

  String _start() {
    if (failure case final failure?) throw failure;
    final me = person();
    if (me == null) throw const SignInNeeded();
    if (!_table('accounts').any((row) => row['id'] == me)) {
      _table('accounts').add({'id': me, 'name': ''});
    }
    return me;
  }

  static bool _matches(Map<String, Object?> row, Map<String, Object> where) =>
      where.entries.every((entry) => row[entry.key] == entry.value);

  @override
  Future<void> createWorkspace({
    required String id,
    required String name,
    required String timeZone,
    String? country,
  }) async {
    final me = _start();
    if (_table('workspaces').any((row) => row['id'] == id)) return;
    final now = _now().toUtc();
    _table('workspaces').add({
      'id': id,
      'name': name,
      'time_zone': timeZone,
      'country': country,
      'currency': 'USD',
      'works_with_team': false,
      'lead_origins': <String>[],
      'date_style': 'dayMonthName',
      'number_style': 'commaPoint',
      'paper_size': country == 'US' || country == 'CA' ? 'letter' : 'a4',
    });
    _table('memberships').add({
      'workspace_id': id,
      'account_id': me,
      'role': 'owner',
      'state': 'active',
      'joined_at': now.toIso8601String(),
    });
    _table('entitlements').add({
      'workspace_id': id,
      'trial_ends_at': now.add(const Duration(days: 21)).toIso8601String(),
      'paid_plan': 'free',
      'access_until': null,
    });
    _table('onboarding').add({
      'workspace_id': id,
      'about_you': 'waiting',
      'rates': 'waiting',
      'origins': 'waiting',
      'setup_skipped_at': null,
      'finished_at': null,
    });
    _table('autopilot').add({'workspace_id': id});
    _table('paper_settings').add({'workspace_id': id});
    _table('goals').add({
      'workspace_id': id,
      'income_minor': null,
      'income_currency': null,
      'projects_per_month': null,
    });
  }

  @override
  Future<List<Map<String, Object?>>> read(
    String table, {
    Map<String, Object> where = const {},
    String? orderBy,
  }) async {
    _start();
    return [
      for (final row in _table(table))
        if (_matches(row, where)) {...row},
    ];
  }

  @override
  Future<DateTime> requestDeletion() async {
    final me = _start();
    final now = _now().toUtc();
    _table('accounts')
        .firstWhere((row) => row['id'] == me)['deletion_requested_at'] = now
        .toIso8601String();
    return now.add(const Duration(days: 30));
  }

  @override
  Future<void> keepAccount() async {
    final me = _start();
    _table('accounts')
        .firstWhere((row) => row['id'] == me)
        .remove('deletion_requested_at');
  }

  @override
  Future<void> insert(String table, Map<String, Object?> row) async {
    _start();
    // The key of the rules is their version.
    if (table == 'scoring_rules' &&
        _table(table).any(
          (held) =>
              held['workspace_id'] == row['workspace_id'] &&
              held['version'] == row['version'],
        )) {
      throw const ValueRefused();
    }
    if (table == 'booking_pages') {
      _nameFree(row['slug'], null);
      _table(table).add({
        'id': 'page-${_table(table).length + 1}',
        'is_on': false,
        'hours': {
          for (var day = 1; day <= 5; day++)
            '$day': [
              ['10:00', '17:00'],
            ],
        },
        'days_off': <Object?>[],
        ...row,
      });
      return;
    }
    _table(table).add({
      'deleted_at': null,
      'created_at': _now().toUtc().toIso8601String(),
      ...row,
    });
  }

  /// No two booking pages have the same address.
  void _nameFree(Object? slug, Map<String, Object?>? own) {
    if (_table('booking_pages').any((p) => p != own && p['slug'] == slug)) {
      throw const ValueRefused();
    }
  }

  @override
  Future<void> update(
    String table, {
    required Map<String, Object> where,
    required Map<String, Object?> fields,
  }) async {
    _start();
    final row = _table(table).where((row) => _matches(row, where)).firstOrNull;
    if (row == null) throw const AccessEnded();
    if (table == 'booking_pages') _nameFree(fields['slug'], row);
    row.addAll(fields);
  }
}
