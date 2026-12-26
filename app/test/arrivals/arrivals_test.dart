import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/arrivals/data/memory_ways.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

import '../app/onboarding_test.dart' show press, tap, type;
import '../helpers.dart';

void main() {
  late SampleAuth auth;
  late MemoryRows rows;
  late MemoryBackend records;
  late MemoryWays ways;

  setUp(() async {
    auth = SampleAuth();
    rows = MemoryRows(() => auth.account?.id);
    records = MemoryBackend();
    ways = MemoryWays(records, rows)..plan = 'free';
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    await rows.createWorkspace(id: 'w', name: 'Northlight', timeZone: 'UTC');
    rows.tables['onboarding']!.single['finished_at'] = '2027-01-01T00:00:00Z';
    rows.tables['accounts']!.single['name'] = 'Ana Reyes';
  });

  Future<ProviderContainer> open(
    WidgetTester tester,
    String path, {
    double width = 390,
    Future<void> Function(String, Uint8List, String)? saveFile,
    Future<PickedFile?> Function()? pickSheet,
  }) => openApp(
    tester,
    path,
    auth: auth,
    rows: rows,
    records: records,
    ways: ways,
    width: width,
    height: 3200,
    saveFile: saveFile,
    pickSheet: pickSheet,
  );

  Iterable<Map<String, Object?>> leads() => records
      .tables[SyncTable.leads]!
      .values
      .where((l) => l['deleted_at'] == null);

  testWidgets('a form is made, filled and published', (tester) async {
    final app = await open(tester, Routes.leadForms);
    await press(tester, 'New form');
    expect(pathOf(app), startsWith('${Routes.leadForms}/'));
    await type(tester, 'Heading', '');
    await press(tester, 'Publish');
    expect(find.text('This cannot be empty.'), findsOneWidget);
    expect(ways.forms.single['state'], 'draft');
    await type(tester, 'Heading', 'Talk to us');
    await press(tester, 'Add a question');
    await tap(tester, find.text('Budget').last);
    await press(tester, 'Publish');
    expect(find.text('Add at least two choices.'), findsOneWidget);
    for (final (from, to) in [('', '1000'), ('1000', '')]) {
      await tap(tester, find.text('Add a range'));
      await type(tester, 'From', from);
      await type(tester, 'To', to);
      await press(tester, 'Add a range');
    }
    await press(tester, 'Publish');
    expect(ways.forms.single['state'], 'live');
    final live = ways.forms.single['live']! as Json;
    expect(live['heading'], 'Talk to us');
    final budget = (live['fields']! as List).last as Json;
    expect(budget['options'], [
      {'label': 'Up to USD\u00a01,000.00', 'to': 100000},
      {'label': 'USD\u00a01,000.00 or more', 'from': 100000},
    ]);
    expect(find.text('Public link'), findsNothing);
    app.read(routerProvider).go(Routes.leadForms);
    await tester.pumpAndSettle();
    expect(find.textContaining('includes 1 lead form'), findsOneWidget);
    expect(find.textContaining('Live'), findsWidgets);
  });

  testWidgets('a deleted form comes back', (tester) async {
    await ways.changeForm(
      'w',
      'new',
      data: {
        'name': 'Site',
        'draft': {'heading': 'Hi', 'button': 'Send', 'fields': <Object>[]},
      },
    );
    await open(tester, Routes.leadForm('${ways.forms.single['id']}'));
    await press(tester, 'Delete form');
    expect(find.text('Site'), findsNothing);
    await tap(tester, find.text('Undo'));
    expect(find.text('Site'), findsOneWidget);
  });

  testWidgets('an endpoint shows its keys once', (tester) async {
    await open(tester, Routes.leadHooks);
    expect(find.text('Webhooks are included in Pro and Team.'), findsOneWidget);
    ways.plan = 'pro';
    await open(tester, Routes.leadHooks);
    await press(tester, 'New endpoint');
    await press(tester, 'Create endpoint');
    expect(find.text('Give it a name.'), findsOneWidget);
    await type(tester, 'Name', 'Website chat');
    await press(tester, 'Create endpoint');
    expect(find.text('Copy these now'), findsOneWidget);
    expect(find.textContaining('whsec_'), findsOneWidget);
    await press(tester, 'I have copied them');
    expect(find.textContaining('whsec_'), findsNothing);
    await tap(tester, find.text('Require a signature'));
    await press(tester, 'Accept unsigned requests');
    expect(ways.hooks.single['signed'], isFalse);
    await press(tester, 'Delete endpoint');
    await tap(tester, find.text('Delete endpoint').last);
    expect(ways.hooks, isEmpty);
  });

  testWidgets('a sender is allowed for email', (tester) async {
    await open(tester, Routes.mailIn);
    await type(tester, 'Email address of a sender', 'nobody');
    await press(tester, 'Allow this sender');
    expect(
      find.text('This does not look like an email address.'),
      findsOneWidget,
    );
    await type(tester, 'Email address of a sender', 'Shop@Example.com');
    await press(tester, 'Allow this sender');
    expect(find.text('shop@example.com'), findsOneWidget);
    await tap(tester, find.text('Outlook'));
    expect(find.textContaining('Redirect to'), findsOneWidget);
  });

  testWidgets('a held item becomes a lead', (tester) async {
    ways.learn();
    final app = await open(tester, Routes.myLeads);
    await tap(tester, find.text('2 held items to check'));
    expect(pathOf(app), Routes.heldItems);
    await tap(tester, find.text('Always allow this sender'));
    expect(leads().single['client_email'], 'marta@example.org');
    expect(ways.mail['senders'], ['marta@example.org']);
    await tap(tester, find.text('Delete'));
    expect(find.text('Nothing is held.'), findsOneWidget);
    await tap(tester, find.text('Undo'));
    expect(find.text('Enquiry from Best Offers'), findsOneWidget);
  });

  testWidgets('a spreadsheet that cannot be opened is said', (tester) async {
    await open(
      tester,
      Routes.importLeads,
      pickSheet: () async => throw Exception('gone'),
    );
    await press(tester, 'Choose a CSV file');
    expect(find.text(StringsEn().sheetUnread), findsOneWidget);
  });

  testWidgets('a spreadsheet is imported and taken back', (tester) async {
    final files = <String, String>{};
    records.serverWrites(SyncTable.leads, 'old', 'w', {
      'title': 'Held',
      'client_email': 'held@example.com',
      'stage': 'fresh',
      'stage_at': '2027-01-01T00:00:00Z',
    });
    final app = await open(
      tester,
      Routes.importLeads,
      saveFile: (name, bytes, _) async => files[name] = utf8.decode(bytes),
      pickSheet: () async => (
        name: 'leads.csv',
        bytes: Uint8List.fromList(
          utf8.encode(
            'Title,Email,Budget\nShop,a@example.com,500\n'
            'Held,held@example.com,\n,,7\nBlog,wrong,\n',
          ),
        ),
      ),
    );
    await press(tester, 'Choose a CSV file');
    await press(tester, 'Check the rows');
    expect(find.text('2 leads will be added.'), findsOneWidget);
    expect(find.textContaining('Row 3: No title'), findsOneWidget);
    await press(tester, 'Import 2 leads');
    expect(leads(), hasLength(1));
    await tap(tester, find.textContaining('I have the right to contact'));
    await press(tester, 'Import 2 leads');
    expect(find.text('2 leads added, 2 skipped'), findsOneWidget);
    expect(leads(), hasLength(3));
    await press(tester, 'Download skipped rows');
    expect(files.values.single, contains('You already have this lead.'));
    await press(tester, 'Undo import');
    expect(leads(), hasLength(1));
    expect(find.textContaining('Import undone. 2 removed'), findsWidgets);
    expect(pathOf(app), Routes.importLeads);
  });

  test('words of notices', () {
    final s = StringsEn();
    expect(leadNotice(s, 'new:Shop: new'), 'New lead: Shop: new');
    expect(leadNotice(s, 'held:Offer'), 'Waits for you to check: Offer');
    expect(leadNotice(s, 'mails'), startsWith('Many emails'));
    expect(leadNotice(s, 'forms'), contains('paused'));
  });
}
