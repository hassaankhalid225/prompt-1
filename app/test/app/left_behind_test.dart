import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';

import '../helpers.dart';
import 'onboarding_test.dart' show field, openForm, press, tap, type;

void main() {
  late SampleAuth auth;
  late MemoryBackend backend;
  late MemoryServer server;
  late Directory folder;
  late String ana;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync();
    auth = SampleAuth();
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    ana = auth.account!.id;
    backend = MemoryBackend();
    server = backend.signIn(ana);
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<ProviderContainer> open(
    WidgetTester tester, {
    Map<String, Object> stored = const {},
    Future<String?> Function()? version,
  }) => openApp(
    tester,
    '/leads',
    stored: stored,
    auth: auth,
    rows: MemoryRows(() => auth.account?.id),
    sync: server,
    databases: (name) => NativeDatabase(File('${folder.path}/$name')),
    version: version,
  );

  /// Ana adds a lead without a connection, and her sign-in ends.
  Future<ProviderContainer> leaveOne(WidgetTester tester) async {
    final app = await open(tester);
    server.offline = true;
    await openForm(tester);
    await type(tester, 'Title', 'Clinic app');
    await press(tester, 'Add lead');
    await tester.pump(const Duration(seconds: 9));
    await auth.signOut();
    await tester.pumpAndSettle();
    server.offline = false;
    expect(pathOf(app), '/sign-in');
    return app;
  }

  /// Signs in with a code, past the setup.
  Future<void> signIn(WidgetTester tester, String email) async {
    await tester.enterText(field('Email'), email);
    await press(tester, 'Email me a sign-in link');
    await tester.enterText(field('Code'), SampleAuth.code);
    await tester.pumpAndSettle();
  }

  testWidgets('signing in again sends what was left', (tester) async {
    final app = await leaveOne(tester);
    expect(
      find.text(
        'Sign in again as ana@example.com to sync 1 change that is still on '
        'this device.',
      ),
      findsOne,
    );
    expect(find.text('ana@example.com'), findsOne);
    await signIn(tester, 'ana@example.com');
    app.read(routerProvider).go('/leads');
    await tester.pumpAndSettle();
    expect(find.text('Clinic app'), findsOne);
    expect(
      backend.tables[SyncTable.leads]!.values.single['title'],
      'Clinic app',
    );
  });

  testWidgets('another person cannot go on over unsent changes', (
    tester,
  ) async {
    final app = await leaveOne(tester);
    await signIn(tester, 'ben@example.com');
    expect(pathOf(app), '/other-changes');
    expect(
      find.text('This device holds 1 unsynced change from another account'),
      findsOne,
    );
    expect(find.textContaining('ana@example.com'), findsNothing);
    await press(tester, 'Discard their changes');
    await press(tester, 'Go back');
    expect(pathOf(app), '/other-changes');
    await press(tester, 'Discard their changes');
    await tap(tester, find.text('Discard their changes').last);
    expect(pathOf(app), isNot('/other-changes'));
    expect(backend.tables[SyncTable.leads], isEmpty);
    final store = await SharedPreferences.getInstance();
    expect(store.getKeys().where((key) => key.contains(ana)), isEmpty);
    expect(store.getString('device.unsent'), isNull);
  });

  testWidgets('or lets the other account sign in', (tester) async {
    final app = await leaveOne(tester);
    await signIn(tester, 'ben@example.com');
    await press(tester, 'Sign in as that account');
    expect(pathOf(app), '/sign-in');
    expect(find.textContaining('Sign in again as ana@example.com'), findsOne);
  });

  testWidgets('a browser that cleared its data says so once', (tester) async {
    await open(tester, stored: {'device.account': ana, 'device.filled': ana});
    expect(find.text("This browser cleared Tapish's saved data."), findsOne);
    await press(tester, 'Close');
    expect(find.textContaining('cleared'), findsNothing);
  });

  testWidgets('a new version offers to reload', (tester) async {
    var version = 'one';
    await open(tester, version: () async => version);
    await tester.pump(const Duration(minutes: 31));
    expect(find.text('A new version is ready.'), findsNothing);
    version = 'two';
    await tester.pump(const Duration(minutes: 31));
    await tester.pumpAndSettle();
    expect(find.text('A new version is ready.'), findsOne);
    expect(find.text('Reload'), findsOne);
  });
}
