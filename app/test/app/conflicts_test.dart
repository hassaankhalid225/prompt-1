import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';

import '../helpers.dart';
import 'onboarding_test.dart' show openForm, press, tap, type;

void main() {
  late SampleAuth auth;
  late MemoryBackend backend;
  late MemoryServer server;
  late MemoryServer mateo;
  late String lead;
  late String workspace;
  var keys = 0;

  setUp(() async {
    auth = SampleAuth();
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    backend = MemoryBackend();
    server = backend.signIn(auth.account!.id);
    mateo = backend.signIn('mateo');
    backend.names['mateo'] = 'Mateo';
  });

  Future<ProviderContainer> open(WidgetTester tester) => openApp(
    tester,
    '/leads',
    auth: auth,
    rows: MemoryRows(() => auth.account?.id),
    sync: server,
  );

  /// A change from somewhere else that has not seen what is there now.
  Future<void> change(
    WidgetTester tester,
    MemoryServer from,
    Map<String, Object?> fields, {
    int seen = 1,
  }) async {
    await from.push([
      OutgoingChange(
        key: 'key ${keys++}',
        kind: ChangeKind.update,
        table: SyncTable.leads,
        recordId: lead,
        workspaceId: workspace,
        fields: fields,
        seen: {for (final field in fields.keys) field: seen},
        madeAt: DateTime.now(),
      ),
    ]);
    await tester.pumpAndSettle();
  }

  Future<void> addLead(WidgetTester tester) async {
    await openForm(tester);
    await type(tester, 'Title', 'Clinic app');
    await press(tester, 'Add lead');
    // Let the message with Undo go.
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    final row = backend.tables[SyncTable.leads]!.values.single;
    lead = row['id']! as String;
    workspace = row['workspace_id']! as String;
  }

  Object? stored(String name) => backend.tables[SyncTable.leads]![lead]![name];

  testWidgets('a change from another device shows without asking', (
    tester,
  ) async {
    await open(tester);
    await addLead(tester);
    await change(tester, mateo, {'title': 'Clinic website'});
    expect(find.text('Clinic website'), findsWidgets);
  });

  testWidgets('the person whose change was replaced can restore it', (
    tester,
  ) async {
    await open(tester);
    await addLead(tester);
    await change(tester, server, {'stage': 'contacted'});
    await change(tester, mateo, {'stage': 'negotiating'});
    expect(
      find.text(
        'Mateo changed the stage of “Clinic app” after you did. '
        "Mateo's change was kept.",
      ),
      findsOne,
    );
    await press(tester, 'Restore mine');
    expect(stored('stage'), 'contacted');
    expect(find.textContaining('after you did'), findsNothing);
    await tap(tester, find.text('Undo'));
    expect(stored('stage'), 'negotiating');
    expect(backend.tables[SyncTable.conflicts], hasLength(2));
  });

  testWidgets('one person on two devices sees both values and chooses', (
    tester,
  ) async {
    await open(tester);
    await addLead(tester);
    await change(tester, server, {'description': 'Five pages and a shop'});
    await change(tester, server, {
      'description': 'Five pages and a blog',
    }, seen: 0);
    expect(
      find.text(
        'You changed the description of “Clinic app” on two devices. '
        'The later one was kept.',
      ),
      findsOne,
    );
    await press(tester, 'View');
    expect(find.text('Current value'), findsOne);
    expect(
      find.text('Struck words were removed. Underlined words were added.'),
      findsOne,
    );
    await press(tester, 'Restore this value');
    expect(stored('description'), 'Five pages and a shop');
  });

  testWidgets('having seen a notice closes it, and it stays in the list', (
    tester,
  ) async {
    final app = await open(tester);
    await addLead(tester);
    await change(tester, mateo, {
      'value_minor': 10000,
      'value_currency': 'USD',
    });
    await change(tester, server, {
      'value_minor': 20000,
      'value_currency': 'EUR',
    }, seen: 0);
    expect(
      find.text(
        'You and Mateo both changed the budget of “Clinic app”. Yours was kept.',
      ),
      findsOne,
    );
    await tap(tester, byTooltip('Back to Leads'));
    expect(find.text('1 change met a change made somewhere else.'), findsOne);
    await press(tester, 'View');
    expect(find.textContaining('100.00'), findsOne);
    await press(tester, 'Close');
    expect(find.textContaining('met a change'), findsNothing);
    app.read(routerProvider).go('/settings/sync');
    await tester.pumpAndSettle();
    expect(find.textContaining('both changed the budget'), findsOne);
  });

  testWidgets('a deleted lead can come back from the notice', (tester) async {
    final app = await open(tester);
    await addLead(tester);
    await change(tester, server, {'title': 'Clinic app 2'});
    await change(tester, mateo, {'title': 'Clinic app 3'});
    await change(tester, mateo, {'deleted_at': '2026-12-25T10:00:00Z'});
    app.read(routerProvider).go('/settings/sync');
    await tester.pumpAndSettle();
    await press(tester, 'View');
    expect(find.text('This lead has since been deleted.'), findsOne);
    await press(tester, 'Restore lead');
    expect(stored('deleted_at'), isNull);
    expect(pathOf(app), '/leads/$lead');
  });
}
