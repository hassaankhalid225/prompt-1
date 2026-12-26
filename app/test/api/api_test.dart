import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/features/api/data/memory_api.dart';
import 'package:tapish/features/api/domain/api.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/billing/domain/billing.dart';

import '../app/onboarding_test.dart' show press, tap, type;
import '../helpers.dart';

void main() {
  late SampleAuth auth;
  late MemoryRows rows;
  late MemoryApi api;

  setUp(() async {
    auth = SampleAuth();
    rows = MemoryRows(() => auth.account?.id);
    api = MemoryApi(rows);
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    await rows.createWorkspace(id: 'w', name: 'Northlight', timeZone: 'UTC');
    rows.tables['onboarding']!.single['finished_at'] = '2027-01-01T00:00:00Z';
    rows.tables['accounts']!.single['name'] = 'Ana Reyes';
  });

  Future<ProviderContainer> open(WidgetTester tester, String path) => openApp(
    tester,
    path,
    auth: auth,
    rows: rows,
    records: MemoryBackend(),
    api: api,
    width: 390,
    height: 6000,
  );

  /// The button of the dialog, over one of the same name.
  Future<void> pressLast(WidgetTester tester, String label) => tap(
    tester,
    find.byWidgetPredicate((w) => w is TapishButton && w.label == label).last,
  );

  Future<void> confirm(WidgetTester tester) async {
    await type(tester, 'Code', SampleAuth.code);
    await press(tester, 'Continue');
  }

  testWidgets('a key is made, shown once and revoked', (tester) async {
    await open(tester, Routes.api);
    expect(find.textContaining('No API keys yet.'), findsOneWidget);
    await press(tester, 'New key');
    await press(tester, 'Create key');
    expect(find.text('Give it a name.'), findsOneWidget);
    expect(
      find.text('Choose at least one thing this key may do.'),
      findsOneWidget,
    );
    await type(tester, 'Name', 'Zapier');
    await tap(tester, find.text('Read'));
    await press(tester, 'Create key');
    await confirm(tester);
    expect(find.textContaining(RegExp('^tap_live_[0-9a-f]{32}')), findsOne);
    await press(tester, 'I have copied it');
    expect(find.textContaining(RegExp('^tap_live_[0-9a-f]{32}')), findsNothing);
    expect(api.keys.single['may'], ['read']);
    expect(find.text('Never used'), findsOneWidget);

    await press(tester, 'New key');
    await type(tester, 'Name', 'zapier');
    await tap(tester, find.text('Read').last);
    await press(tester, 'Create key');
    expect(find.text('Another active key has this name.'), findsOneWidget);
    await press(tester, 'Cancel');

    await press(tester, 'Revoke');
    await press(tester, 'Revoke key');
    expect(find.text('Revoked'), findsOneWidget);
  });

  testWidgets('an endpoint is added, tested, changed and deleted', (
    tester,
  ) async {
    final app = await open(tester, Routes.endpoint('new'));
    await type(tester, 'Address', 'http://hooks.example.com');
    await press(tester, 'Create endpoint');
    expect(find.text('The address must start with https://.'), findsOneWidget);
    expect(find.text('Choose at least one event.'), findsOneWidget);
    await type(tester, 'Address', 'https://hooks.example.com/t');
    await tap(tester, find.text('An invoice is paid'));
    await press(tester, 'Create endpoint');
    await confirm(tester);
    expect(find.textContaining(RegExp('^whsec_')), findsOneWidget);
    await press(tester, 'I have copied it');
    final id = '${api.endpoints.single['id']}';
    expect(pathOf(app), Routes.endpoint(id));
    expect(api.endpoints.single['events'], ['invoice.paid']);
    expect(
      find.text('Nothing has been sent to this address yet.'),
      findsOneWidget,
    );

    await press(tester, 'Send a test');
    expect(find.text('A test'), findsOneWidget);
    await tap(tester, find.text('A test'));
    expect(find.text('What came back'), findsOneWidget);

    // A new description alone needs no code.
    await type(tester, 'What it is for', 'Books');
    await press(tester, 'Save');
    expect(api.endpoints.single['about'], 'Books');

    await press(tester, 'Create a new secret');
    await pressLast(tester, 'Create a new secret');
    await confirm(tester);
    expect(find.textContaining(RegExp('^whsec_')), findsOneWidget);
    await press(tester, 'I have copied it');

    await press(tester, 'Delete endpoint');
    await pressLast(tester, 'Delete endpoint');
    expect(pathOf(app), Routes.api);
    expect(api.endpoints, isEmpty);
  });

  testWidgets('what someone who left had set up is taken over', (tester) async {
    api
      ..learn()
      ..endpoints.single.addAll({'state': 'check', 'made_by': 'Ben Ode'})
      ..keys.single.addAll({
        'revoked_at': '2027-01-02T00:00:00Z',
        'revoked_for': 'left',
        'made_by': 'Ben Ode',
      });
    await open(tester, Routes.api);
    expect(
      find.text('Revoked because Ben Ode no longer manages this workspace.'),
      findsOneWidget,
    );
    await press(tester, 'Make a new one like it');
    await press(tester, 'Create key');
    await confirm(tester);
    await press(tester, 'I have copied it');
    expect(api.keys.first['name'], 'Website chat');
    expect(api.keys.first['may'], ['read', 'leads']);

    await press(tester, 'Open');
    expect(find.textContaining('Paused because Ben Ode'), findsOneWidget);
    await press(tester, 'Keep and take over');
    await confirm(tester);
    await press(tester, 'I have copied it');
    expect(api.endpoints.single['state'], 'on');
  });

  testWidgets('Free shows the plans, and a member nothing', (tester) async {
    api.plan = 'free';
    await open(tester, Routes.api);
    expect(find.text('See plans'), findsOneWidget);
    expect(find.text('New key'), findsNothing);
    api.learn();
    await open(tester, Routes.settings);
    await open(tester, Routes.api);
    expect(find.text('Paused: plan'), findsNWidgets(2));
  });

  test('the state of a key', () {
    ApiKey key(Json more) => ApiKey({
      'id': 'k',
      'name': 'K',
      'starts': 'tap_live_0',
      'may': ['read'],
      'created_at': '2027-01-01T00:00:00Z',
      ...more,
    });
    final now = DateTime.utc(2027, 2);
    expect(key({}).state(PlanName.pro, now), KeyState.active);
    expect(key({}).state(PlanName.free, now), KeyState.paused);
    expect(
      key({'expires_at': '2027-01-31T00:00:00Z'}).state(PlanName.pro, now),
      KeyState.expired,
    );
    expect(
      key({'revoked_at': '2027-01-31T00:00:00Z'}).state(PlanName.pro, now),
      KeyState.revoked,
    );
  });
}
