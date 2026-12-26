import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';

import '../helpers.dart';
import 'onboarding_test.dart' show field, openForm, press, tap, type;

/// Rows of a server that cannot be reached.
class _NoRows implements RowServer {
  @override
  Object? noSuchMethod(Invocation invocation) => throw const NoConnection();
}

void main() {
  late SampleAuth auth;
  late MemoryRows rows;
  late MemoryBackend backend;
  late MemoryServer server;
  late StreamController<bool> network;

  setUp(() async {
    auth = SampleAuth();
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    rows = MemoryRows(() => auth.account?.id);
    backend = MemoryBackend();
    server = backend.signIn(auth.account!.id);
    network = StreamController<bool>.broadcast();
  });
  tearDown(() => network.close());

  /// Opens the signed-in app past the setup.
  Future<ProviderContainer> open(
    WidgetTester tester, {
    String path = '/leads',
    double width = 390,
  }) => openApp(
    tester,
    path,
    width: width,
    auth: auth,
    rows: rows,
    sync: server,
    online: network.stream,
  );

  Future<void> go(WidgetTester tester, {required bool online}) async {
    server.offline = !online;
    network.add(online);
    await tester.pumpAndSettle();
    // The mark waits a second before it changes.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Iterable<Map<String, Object?>> stored(SyncTable table) =>
      backend.tables[table]!.values;

  Future<void> addLead(WidgetTester tester, String title) async {
    await openForm(tester);
    await type(tester, 'Title', title);
    // In a wide window the empty list has a button with the same words.
    await tap(tester, find.widgetWithText(TapishButton, 'Add lead').last);
  }

  testWidgets('a lead and a note made offline sync when the network is back', (
    tester,
  ) async {
    final app = await open(tester);
    expect(find.text('No leads yet'), findsOne);
    await go(tester, online: false);
    expect(find.text("You're offline."), findsOne);

    await openForm(tester);
    expect(pathOf(app), '/leads/new/type');
    await type(tester, 'Title', 'Website for a bakery');
    await type(tester, 'Client name (optional)', 'Rosa Lind');
    await type(tester, 'Budget (optional)', '1,500');
    await type(tester, 'What it is about', 'Five pages and a shop.');
    await press(tester, 'Choose a date');
    await tap(tester, byTooltip('Next month'));
    await tap(tester, find.text('15'));
    await press(tester, 'Add lead');
    expect(pathOf(app), startsWith('/leads/'));
    expect(find.text('Waiting to sync'), findsOne);
    expect(find.text('Five pages and a shop.'), findsOne);
    await type(tester, 'New note', 'Called Rosa');
    await press(tester, 'Add note');
    expect(find.text('Waiting to sync'), findsNWidgets(2));
    expect(stored(SyncTable.leads), isEmpty);

    await tap(tester, byTooltip('Back to Leads'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tap(tester, byTooltip('Waiting to sync (2)'));
    expect(pathOf(app), '/settings/sync');
    expect(
      find.text(
        "2 changes are waiting. They will sync when you're back online.",
      ),
      findsOne,
    );
    expect(find.text('New lead “Website for a bakery”'), findsOne);
    expect(find.text('Note on “Website for a bakery”'), findsOne);

    await go(tester, online: true);
    expect(find.textContaining('Everything is synced.'), findsOne);
    expect(byTooltip('Synced'), findsOne);
    final lead = stored(SyncTable.leads).single;
    expect(lead['title'], 'Website for a bakery');
    expect(lead['value_minor'], 150000);
    expect(lead['value_currency'], 'USD');
    final now = DateTime.now();
    expect(
      lead['deadline'],
      DateTime(now.year, now.month + 1, 15).toIso8601String().split('T').first,
    );
    expect(stored(SyncTable.notes).single['body'], 'Called Rosa');
  });

  testWidgets('the app opens without a connection', (tester) async {
    await open(tester);
    await tester.pumpWidget(const SizedBox());
    final kept = await SharedPreferences.getInstance();
    final copy = {for (final key in kept.getKeys()) key: kept.get(key)!};
    server.offline = true;
    final app = await openApp(
      tester,
      '/',
      auth: auth,
      rows: _NoRows(),
      sync: server,
      online: Stream.value(false),
      stored: copy,
    );
    expect(pathOf(app), '/onboarding/skills');
    await press(tester, 'Skip setup');
    expect(pathOf(app), '/leads');
    await addLead(tester, 'Offline from the start');
    expect(find.text('Waiting to sync'), findsOne);
  });

  testWidgets('fields say what is wrong and words are not lost', (
    tester,
  ) async {
    final app = await open(tester);
    await openForm(tester);
    await type(tester, 'Title', 'Logo');
    await type(tester, 'Budget (optional)', 'a lot');
    await type(tester, 'Link', 'nowhere');
    await press(tester, 'More details');
    await type(tester, 'Email', 'rosa@');
    await press(tester, 'Add lead');
    expect(
      find.text('Enter the amount as a number, for example 1,500.'),
      findsOne,
    );
    expect(find.text('This does not look like a web address.'), findsOne);
    expect(find.text('This does not look like an email address.'), findsOne);

    // Leaving asks, whichever way.
    await tap(tester, find.text('Cancel'));
    expect(find.text('Discard what you typed?'), findsOne);
    await tap(tester, find.text('Keep editing'));
    expect(pathOf(app), '/leads/new/type');
    await tap(tester, find.text('Cancel'));
    await tap(tester, find.text('Discard'));
    expect(pathOf(app), '/leads');
    expect(stored(SyncTable.leads), isEmpty);
  });

  testWidgets('a marketplace lead keeps no contact details', (tester) async {
    await open(tester);
    await openForm(tester);
    await type(tester, 'Title', 'Landing page');
    await press(tester, 'More details');
    await type(tester, 'Email', 'rosa@example.com');
    await type(tester, 'Link', 'https://www.upwork.com/jobs/1');
    expect(find.text('Keep messages and payment on Upwork.'), findsOne);
    expect(field('Email'), findsNothing);
    await press(tester, 'Add lead');
    expect(find.text('You submit this one yourself'), findsOne);
    final lead = stored(SyncTable.leads).single;
    expect(lead['client_email'], isNull);
  });

  testWidgets('a lead can be edited, moved, deleted and brought back', (
    tester,
  ) async {
    final app = await open(tester, width: 1280);
    await addLead(tester, 'Logo');
    await tap(tester, byTooltip('Edit lead'));
    await type(tester, 'Title', 'Logo and cards');
    await press(tester, 'Save');
    expect(stored(SyncTable.leads).single['title'], 'Logo and cards');

    await press(tester, 'Move to…');
    await tap(tester, find.widgetWithText(MenuRow, 'Contacted'));
    expect(stored(SyncTable.leads).single['stage'], 'contacted');
    expect(find.text('Moved to Contacted.'), findsOne);

    await tap(tester, byTooltip('Delete lead'));
    expect(pathOf(app), '/leads');
    expect(find.text('No leads yet'), findsOne);
    expect(stored(SyncTable.leads).single['deleted_at'], isNotNull);
    await tap(tester, find.text('Undo'));
    expect(find.text('Logo and cards'), findsWidgets);
    expect(stored(SyncTable.leads).single['deleted_at'], isNull);
  });

  testWidgets('a note can be edited, deleted and brought back', (tester) async {
    await open(tester, width: 1280);
    await addLead(tester, 'Logo');
    await type(tester, 'New note', 'Call on Monday');
    await press(tester, 'Add note');
    await tap(tester, byTooltip('Edit note'));
    await type(tester, 'Note', 'Call on Tuesday');
    await press(tester, 'Save');
    expect(find.text('Call on Tuesday'), findsOne);
    await tap(tester, byTooltip('Delete note'));
    expect(find.text('Call on Tuesday'), findsNothing);
    await tap(tester, find.text('Undo'));
    expect(find.text('Call on Tuesday'), findsOne);
    expect(stored(SyncTable.notes).single['deleted_at'], isNull);
  });

  testWidgets('signing out asks about changes that were not sent', (
    tester,
  ) async {
    final app = await open(tester);
    await go(tester, online: false);
    await addLead(tester, 'Logo');
    await tap(tester, byTooltip('Back to Leads'));
    await tap(tester, find.text('More'));
    await tap(tester, find.text('Settings'));
    await press(tester, 'Sign out');
    expect(find.text("1 change hasn't synced yet"), findsOne);
    await press(tester, 'Sign out and lose 1 change');
    expect(find.text('Lose 1 change?'), findsOne);
    await press(tester, 'Go back');
    // Back online, the same dialog sends it and then signs out.
    server.offline = false;
    network.add(true);
    await tester.pumpAndSettle();
    if (find.text('Sync now and sign out').evaluate().isNotEmpty) {
      await press(tester, 'Sync now and sign out');
    }
    expect(pathOf(app), '/sign-in');
    expect(stored(SyncTable.leads), hasLength(1));
  });

  testWidgets('an empty list is not called empty before the first sync', (
    tester,
  ) async {
    server.failBefore.add(const NoConnection());
    await open(tester);
    expect(find.text('Your leads are not on this device yet'), findsOne);
    expect(find.text('No leads yet'), findsNothing);
    await go(tester, online: false);
    await go(tester, online: true);
    expect(find.text('No leads yet'), findsOne);
  });

  testWidgets('signing out leaves nothing on the device', (tester) async {
    final database = NativeDatabase.memory();
    final app = await openApp(
      tester,
      '/leads',
      auth: auth,
      rows: rows,
      sync: server,
      database: database,
    );
    await addLead(tester, 'Logo');
    final kept = await SharedPreferences.getInstance();
    expect(kept.getKeys().where((k) => k.startsWith('workspace.')), isNotEmpty);
    await tap(tester, byTooltip('Back to Leads'));
    await tap(tester, find.text('More'));
    await tap(tester, find.text('Settings'));
    await press(tester, 'Sign out');
    expect(pathOf(app), '/sign-in');
    expect(kept.getKeys().where((k) => k.startsWith('workspace.')), isEmpty);
  });

  testWidgets('a refused change can be copied, tried again and discarded', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await open(tester);
    await addLead(tester, 'Logo');
    // Someone else deletes the lead while this device is offline.
    await go(tester, online: false);
    await type(tester, 'New note', 'Call on Monday');
    await press(tester, 'Add note');
    await tap(tester, byTooltip('Edit lead'));
    await type(tester, 'Title', 'Logo and cards');
    await press(tester, 'Save');
    stored(SyncTable.leads).single
      ..['deleted_at'] = '2026-12-25T00:00:00Z'
      ..['sync_id'] = backend.clock++;
    await go(tester, online: true);
    expect(find.text('This lead does not exist or was deleted.'), findsOne);

    await tap(tester, find.text('Back to Leads'));
    await tap(tester, byTooltip('Sync problem'));
    expect(find.text('1 change needs your attention.'), findsOne);
    expect(find.textContaining('This lead was deleted.'), findsOne);
    await press(tester, 'Copy my text');
    expect(copied, 'Logo and cards');
    await press(tester, 'Try again');
    expect(find.textContaining('This lead was deleted.'), findsOne);
    await press(tester, 'Discard');
    expect(
      find.text('Nothing is waiting. Every change is on the server.'),
      findsOne,
    );
  });

  testWidgets('dropping a new lead drops its note, and both come back', (
    tester,
  ) async {
    final app = await open(tester);
    await go(tester, online: false);
    await addLead(tester, 'Logo');
    await type(tester, 'New note', 'Call on Monday');
    await press(tester, 'Add note');
    await tap(tester, byTooltip('Back to Leads'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tap(tester, byTooltip('Waiting to sync (2)'));
    await tap(tester, find.text('Discard').first);
    expect(
      find.text('Discarded the new lead and 1 change that belonged to it.'),
      findsOne,
    );
    await tap(tester, find.text('Undo'));
    expect(find.text('Note on “Logo”'), findsOne);
    await go(tester, online: true);
    expect(stored(SyncTable.notes), hasLength(1));
    expect(pathOf(app), '/settings/sync');
  });
}
