import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/platform/push_state.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_database.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/alerts/data/memory_alerts.dart';
import 'package:tapish/features/alerts/data/my_alerts.dart';
import 'package:tapish/features/api/data/memory_api.dart';
import 'package:tapish/features/api/data/my_api.dart';
import 'package:tapish/features/arrivals/data/memory_ways.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/domain/assistant_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/automation/data/memory_automation.dart';
import 'package:tapish/features/billing/data/memory_billing.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/boards/data/memory_boards.dart';
import 'package:tapish/features/boards/data/my_boards.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/data/memory_booking.dart';
import 'package:tapish/features/calendar/data/memory_calendars.dart';
import 'package:tapish/features/calendar/data/my_calendars.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/data/memory_mail.dart';
import 'package:tapish/features/papers/data/memory_papers.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/studio/data/memory_ai.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/team/data/memory_team.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// The demo is the real app with a server in memory that is filled from a
/// file inside the app. It makes no network request and needs no account.
class DemoServer {
  DemoServer(Map<String, Object?> file, {DateTime? now})
    : this._(file, now ?? DateTime.now());

  DemoServer._(Map<String, Object?> file, this._now) {
    final account = file['account']! as Map<String, Object?>;
    auth.account = Account(id: person, email: account['email']! as String);
    backend.names[person] = account['name']! as String;
    _fillRows(account, file);
    for (final (table, name) in const [
      (SyncTable.leads, 'leads'),
      (SyncTable.clients, 'clients'),
      (SyncTable.contacts, 'contacts'),
      (SyncTable.tasks, 'tasks'),
      (SyncTable.notes, 'notes'),
      (SyncTable.messages, 'messages'),
      (SyncTable.enrolments, 'enrolments'),
      (SyncTable.suppressions, 'suppressions'),
      (SyncTable.activity, 'activity'),
      (SyncTable.notices, 'notices'),
      (SyncTable.approvals, 'approvals'),
      (SyncTable.busyTimes, 'busy_times'),
      (SyncTable.bookings, 'bookings'),
      (SyncTable.projects, 'projects'),
      (SyncTable.schedules, 'schedules'),
      (SyncTable.papers, 'papers'),
      (SyncTable.paperEvents, 'paper_events'),
      (SyncTable.payments, 'payments'),
      (SyncTable.timeEntries, 'time_entries'),
      (SyncTable.costs, 'costs'),
    ]) {
      for (final row in (file[name]! as List).cast<Map<String, Object?>>()) {
        backend.serverWrites(
          table,
          row['id']! as String,
          workspace,
          _dated(row),
        );
      }
    }
  }

  late final mail = MemoryMail(backend, rows)..learn();
  late final papers = MemoryPapers(backend, rows, mail)..learn();
  late final booking = MemoryBooking(backend, rows);
  late final ways = MemoryWays(backend, rows)..learn();
  late final boards = MemoryBoards(backend, rows)..learn();
  late final api = MemoryApi(rows)..learn();
  late final alerts = MemoryAlerts()..learn();
  late final calendars = MemoryCalendars()..learn();
  late final automation = MemoryAutomation(backend, rows, mail)..learn();

  static Future<DemoServer> load(AssetBundle files) async => DemoServer(
    jsonDecode(await files.loadString('assets/demo/workspace.json'))
        as Map<String, Object?>,
  );

  static const person = 'demo-person';
  static const workspace = 'demo-workspace';

  final DateTime _now;
  final auth = SampleAuth();
  final backend = MemoryBackend();
  late final rows = MemoryRows(() => auth.account?.id);

  /// Times in the file are counted from the start of the demo: "@-3d" is
  /// three days ago, "@d+3" is the day after the day after tomorrow, and
  /// "@d+3 15:00" is a moment on that day.
  static Object? at(Object? value, DateTime now) {
    if (value is! String || !value.startsWith('@')) return value;
    if (value.startsWith('@d')) {
      if (value.split(' ') case [final day, final clock]) {
        final [h, m] = clock.split(':').map(int.parse).toList();
        return DateTime(
          now.year,
          now.month,
          now.day + int.parse(day.substring(2)),
          h,
          m,
        ).toUtc().toIso8601String();
      }
      final day = DateTime(
        now.year,
        now.month,
        now.day + int.parse(value.substring(2)),
      );
      String two(int n) => '$n'.padLeft(2, '0');
      return '${day.year}-${two(day.month)}-${two(day.day)}';
    }
    final count = int.parse(value.substring(1, value.length - 1));
    return now
        .add(switch (value[value.length - 1]) {
          'd' => Duration(days: count),
          'h' => Duration(hours: count),
          _ => Duration(minutes: count),
        })
        .toUtc()
        .toIso8601String();
  }

  Map<String, Object?> _dated(Map<String, Object?> row) => {
    for (final MapEntry(:key, :value) in row.entries)
      key: value is List && (key == 'history' || key == 'milestones')
          ? [for (final item in value) _dated(item as Map<String, Object?>)]
          : at(value, _now),
  };

  void _fillRows(Map<String, Object?> account, Map<String, Object?> file) {
    final joined = _now.subtract(const Duration(days: 330)).toUtc();
    rows.tables.addAll({
      'accounts': [
        {'id': person, 'name': account['name'], 'ai_help': true},
      ],
      'workspaces': [
        {
          'id': workspace,
          'works_with_team': false,
          'lead_origins': <String>[],
          'date_style': 'dayMonthName',
          'number_style': 'commaPoint',
          'paper_size': 'a4',
          'ai_help': true,
          ...file['workspace']! as Map<String, Object?>,
        },
      ],
      'memberships': [
        {
          'workspace_id': workspace,
          'account_id': person,
          'role': 'owner',
          'state': 'active',
          'joined_at': joined.toIso8601String(),
        },
      ],
      'entitlements': [
        {
          'workspace_id': workspace,
          'trial_ends_at': _now
              .add(const Duration(days: 21))
              .toUtc()
              .toIso8601String(),
          'paid_plan': 'pro',
          'access_until': null,
        },
      ],
      'onboarding': [
        {
          'workspace_id': workspace,
          'about_you': 'done',
          'rates': 'done',
          'origins': 'done',
          'setup_skipped_at': null,
          'finished_at': joined.toIso8601String(),
        },
      ],
      'booking_pages': [
        {
          'workspace_id': workspace,
          'account_id': person,
          'emails_seen_at': joined.toIso8601String(),
          ...file['booking_page']! as Map<String, Object?>,
        },
      ],
      'autopilot': [
        {'workspace_id': workspace},
      ],
      'paper_settings': [
        {
          'workspace_id': workspace,
          ...file['paper_settings']! as Map<String, Object?>,
        },
      ],
      'goals': [
        {
          'workspace_id': workspace,
          'income_minor': null,
          'income_currency': null,
          'projects_per_month': null,
        },
      ],
      'profile_facts': [
        for (final (i, fact)
            in (file['profile']! as List).cast<Map<String, Object?>>().indexed)
          {
            'id': 'fact-$i',
            'workspace_id': workspace,
            'kind': fact['kind'],
            'fields': {...fact}..remove('kind'),
            'position': i,
            'state': 'confirmed',
            'deleted_at': null,
          },
      ],
    });
  }

  /// What the demo puts in the place of the real services.
  List<Override> overrides(
    SharedPreferences preferences, {
    AssistantServer? assistant,
    AiServer? ai,
  }) => [
    demoProvider.overrideWithValue(true),
    preferencesProvider.overrideWithValue(DemoPreferences(preferences)),
    // Its server is in the app, so it is always within reach.
    onlineProvider.overrideWith((ref) => Stream.value(true)),
    devicePlaceProvider.overrideWith(
      (ref) => (timeZone: 'America/Chicago', country: 'US'),
    ),
    authServiceProvider.overrideWithValue(auth),
    rowServerProvider.overrideWithValue(rows),
    syncServerProvider.overrideWithValue(backend.signIn(person)),
    mailServerProvider.overrideWithValue(mail),
    automationServerProvider.overrideWithValue(automation),
    bookingServerProvider.overrideWithValue(booking),
    waysServerProvider.overrideWithValue(ways),
    boardsServerProvider.overrideWithValue(boards),
    apiServerProvider.overrideWithValue(api),
    alertServerProvider.overrideWithValue(alerts),
    calendarServerProvider.overrideWithValue(calendars),
    devicePushProvider.overrideWithValue(const NoPush()),
    papersServerProvider.overrideWithValue(papers),
    billingServerProvider.overrideWithValue(
      MemoryBilling(backend, rows, sells: false),
    ),
    teamServerProvider.overrideWithValue(
      MemoryTeam(backend, rows, () => auth.account?.email),
    ),
    assistantServerProvider.overrideWithValue(assistant),
    // Nobody answers in the demo, and nobody looks at it.
    supportServerProvider.overrideWithValue(null),
    aiServerProvider.overrideWithValue(
      ai ?? MemoryAi(backend, rows, checks: true),
    ),
    openDatabaseProvider.overrideWithValue((_) => memoryDatabase()),
  ];
}

/// Keeps what the demo stores apart from what a real account left on this
/// device. Only the choices of the demo itself are kept.
class DemoPreferences implements SharedPreferences {
  DemoPreferences(this._real);

  final SharedPreferences _real;
  final Map<String, Object> _held = {};

  static bool _kept(String key) => key.startsWith('demo.');

  @override
  String? getString(String key) =>
      _kept(key) ? _real.getString(key) : _held[key] as String?;

  @override
  bool? getBool(String key) =>
      _kept(key) ? _real.getBool(key) : _held[key] as bool?;

  @override
  List<String>? getStringList(String key) =>
      _kept(key) ? _real.getStringList(key) : _held[key] as List<String>?;

  @override
  Future<bool> setStringList(String key, List<String> value) async {
    if (_kept(key)) return await _real.setStringList(key, value);
    _held[key] = value;
    return true;
  }

  @override
  Future<bool> setString(String key, String value) async {
    if (_kept(key)) return await _real.setString(key, value);
    _held[key] = value;
    return true;
  }

  @override
  Future<bool> setBool(String key, bool value) async {
    if (_kept(key)) return await _real.setBool(key, value);
    _held[key] = value;
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    if (_kept(key)) return await _real.remove(key);
    _held.remove(key);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Not used in the demo');
}
