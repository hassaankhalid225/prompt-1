import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/errors/error_reporter.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/support/data/memory_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/support/presentation/support_words.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

import '../app/onboarding_test.dart' show press, type;
import '../helpers.dart';

void main() {
  late SampleAuth auth;
  late MemoryRows rows;
  late MemorySupport support;

  setUp(() async {
    auth = SampleAuth();
    rows = MemoryRows(() => auth.account?.id);
    support = MemorySupport(rows);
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
  }) => openApp(
    tester,
    path,
    auth: auth,
    rows: rows,
    support: support,
    width: width,
    height: 2400,
    saveFile: saveFile,
  );

  void onTeam() => rows.tables['entitlements']!.single['paid_plan'] = 'team';

  testWidgets('a message goes to support and its answer is read', (
    tester,
  ) async {
    final app = await open(tester, '/help/messages');
    expect(pathOf(app), Routes.helpWrite);
    await press(tester, 'Send message');
    expect(find.text('Write at least 10 characters.'), findsOneWidget);
    await type(tester, 'Your message', 'The total of an invoice is wrong');
    await press(tester, 'Send message');
    expect(
      find.text('We have your message. Its number is T-1001.'),
      findsOneWidget,
    );
    expect(support.sent.single['about'], containsPair('version', '0.1.0'));
    support.reply('T-1001', 'We fixed it today.', staff: 'Dana');
    app.read(routerProvider).go(Routes.helpMessage('T-1001'));
    await tester.pumpAndSettle();
    app.invalidate(routerProvider);
    await open(tester, Routes.helpMessage('T-1001'));
    expect(find.text('We fixed it today.'), findsOneWidget);
    await type(tester, 'Your answer', 'Thank you');
    await press(tester, 'Send message');
    expect(find.text('Thank you'), findsOneWidget);
  });

  testWidgets('someone who is not signed in gives an address', (tester) async {
    await auth.signOut();
    await open(tester, Routes.contact);
    await type(tester, 'Your message', 'I cannot sign in at all');
    await press(tester, 'Send message');
    expect(find.text('This is not an email address.'), findsOneWidget);
    await type(tester, 'Email', 'Ana@Example.com ');
    await press(tester, 'Send message');
    expect(support.sent.single['address'], 'ana@example.com');
  });

  testWidgets('the owner lets support look, and ends it', (tester) async {
    support
      ..support(asks: 'The PDF of an invoice looks wrong')
      ..support(
        looks: {'staff': 'Dana (S-001)', 'what': 'papers:1', 'title': 'INV-1'},
      );
    await open(tester, Routes.supportAccess);
    expect(find.text('The PDF of an invoice looks wrong'), findsOneWidget);
    expect(find.text('Document: INV-1'), findsOneWidget);
    await press(tester, 'Allow for 3 days');
    expect(find.textContaining('Support can look until'), findsOneWidget);
    await press(tester, 'End access now');
    expect(find.text('Allow for 24 hours'), findsOneWidget);
  });

  testWidgets('a part that is switched off is gone', (tester) async {
    support.state = {
      'flags': {'assistant': false, 'weekly_summary': false},
    };
    final app = await open(tester, '/today', width: 1440);
    expect(find.text('Assistant'), findsNothing);
    app.read(routerProvider).go(Routes.assistant);
    await tester.pumpAndSettle();
    expect(pathOf(app), Routes.today);
    app.read(routerProvider).go(Routes.analytics);
    await tester.pumpAndSettle();
    expect(find.text('Overview'), findsWidgets);
    expect(find.text('This week'), findsNothing);
  });

  testWidgets('a suspended workspace says why', (tester) async {
    support.state = {'suspended': 'Unwanted emails'};
    final app = await open(tester, '/today');
    expect(find.text('Reason: Unwanted emails'), findsOneWidget);
    await press(tester, 'Write to us');
    expect(pathOf(app), Routes.helpWrite);
  });

  testWidgets('the audit log is for the Team plan', (tester) async {
    await open(tester, Routes.auditLog);
    expect(find.textContaining('part of the Team plan'), findsOneWidget);
  });

  testWidgets('the audit log is searched, paged and saved', (tester) async {
    onTeam();
    support.log.addAll([
      for (var i = 1; i <= 60; i++)
        {
          'id': i,
          'at': '2026-12-26T09:00:00Z',
          'who': 'Ana Reyes',
          'by_kind': 'member',
          'what': 'changed',
          'kind': 'leads',
          'title': 'Lead $i',
          'changes': {
            'stage': ['fresh', 'won'],
            'brief': null,
          },
        },
    ]);
    String? saved;
    await open(
      tester,
      Routes.auditLog,
      saveFile: (name, bytes, type) async => saved = utf8.decode(bytes),
    );
    expect(find.text('Changed. Lead: Lead 60'), findsOneWidget);
    expect(find.text('stage: from fresh to won'), findsNWidgets(50));
    expect(find.text('Changed. Lead: Lead 10'), findsNothing);
    tester.view.physicalSize = const Size(390, 9000);
    await tester.pumpAndSettle();
    await press(tester, 'Show older entries');
    expect(find.text('Changed. Lead: Lead 10'), findsOneWidget);
    await press(tester, 'Save as a spreadsheet (CSV)');
    expect(saved, contains('Lead 60'));
    await type(tester, 'Search by title or number', 'Lead 33');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.textContaining('Changed. Lead:'), findsOneWidget);
  });

  test('the notices of support have words', () {
    final s = StringsEn();
    expect(supportNotice(s, 'answered:T-1042'), contains('T-1042'));
    expect(
      supportNotice(s, 'did:Your limit is 90: enjoy'),
      'Your limit is 90: enjoy',
    );
    expect(supportNotice(s, 'ended'), 'Support access has ended.');
    expect(
      supportProblem(s, const SupportRefused('too_many')),
      isNot(supportProblem(s, const ServerTrouble())),
    );
  });

  group('A report of an error', () {
    final trace = StackTrace.fromString('''
#0      List.first (dart:core-patch/growable_array.dart:352:5)
#1      open (package:tapish/features/crm/crm.dart:12:7)
#2      main (package:tapish/main.dart:99:3)''');

    test('has the kind and the place, never the words', () async {
      final sent = <Map<String, String>>[];
      final reporter = RemoteErrorReporter(
        quiet: () => false,
        send: (report) async => sent.add(report),
      );
      RemoteErrorReporter.at('/leads/8f2c-11/edit');
      reporter
        ..report(StateError('Mia owes 300'), trace)
        ..report(StateError('Ben owes 400'), trace);
      await pumpEventQueue();
      expect(sent, [
        {
          'kind': 'StateError',
          'place': 'features/crm/crm.dart:12',
          'screen': '/leads/:id/edit',
        },
      ]);
    });

    test('stays here in the demo, and may fail', () async {
      final sent = <Object>[];
      RemoteErrorReporter(
        quiet: () => true,
        send: (r) async => sent.add(r),
      ).report(StateError('x'), trace);
      RemoteErrorReporter(
        quiet: () => false,
        send: (_) => throw StateError('no connection'),
      ).report(StateError('x'), trace);
      await pumpEventQueue();
      expect(sent, isEmpty);
    });

    test('names a place of the built web app', () {
      expect(
        RemoteErrorReporter.placeIn(
          StackTrace.fromString('at x (http://h/main.dart.js:120:44)'),
        ),
        'main.dart.js:120:44',
      );
    });
  });
}
