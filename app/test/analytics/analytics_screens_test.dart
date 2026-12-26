import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/team/data/memory_team.dart';

import '../app/onboarding_test.dart' show press, tap;
import '../helpers.dart';

String addressOf(ProviderContainer app) =>
    app.read(routerProvider).routerDelegate.currentConfiguration.uri.toString();

void main() {
  testWidgets('a number says what it means and opens its records', (
    tester,
  ) async {
    final app = await openApp(
      tester,
      '/analytics',
      demo: readDemo(),
      height: 3000,
    );
    await tap(tester, find.text('Win rate'));
    expect(find.textContaining('Leads won, divided by'), findsOne);
    expect(find.text('4 of 14'), findsWidgets);
    await tap(tester, find.text('Fix crashes in a Flutter fitness app'));
    expect(pathOf(app), '/leads/lead-17');
  });

  testWidgets('the period and a filter stand in the address', (tester) async {
    final app = await openApp(
      tester,
      '/analytics/leads',
      demo: readDemo(),
      height: 3000,
    );
    await press(tester, 'Last 30 days');
    await tap(tester, find.text('Last 30 days').last);
    await tap(tester, find.text('All time').last);
    await tap(tester, find.text('All').at(1));
    await tap(tester, find.text('Upwork').last);
    await press(tester, 'Show results');
    expect(addressOf(app), contains('period=allTime'));
    expect(addressOf(app), contains('origin=Upwork'));
    expect(find.textContaining('Not compared'), findsOne);
    await tap(tester, find.text('Origin: Upwork'));
    expect(addressOf(app), '/analytics/leads?period=allTime');
  });

  testWidgets('a cost is added, changed and removed, and undone', (
    tester,
  ) async {
    await openApp(tester, '/analytics/costs', demo: readDemo(), height: 2000);
    expect(find.textContaining('45.00'), findsNWidgets(2));
    await press(tester, 'Add a cost');
    await press(tester, 'Save');
    expect(find.textContaining('Enter'), findsWidgets);
    await tester.enterText(find.byType(EditableText).first, '12.50');
    await press(tester, 'Save');
    expect(find.textContaining('12.50'), findsOne);
    await tap(tester, find.textContaining('12.50'));
    await tester.enterText(find.byType(EditableText).first, '13');
    await press(tester, 'Save');
    await tap(tester, find.textContaining('13.00'));
    await press(tester, 'Delete');
    expect(find.textContaining('13.00'), findsNothing);
    await tap(tester, find.text('Undo'));
    await press(tester, 'Add or change costs');
    expect(find.textContaining('13.00'), findsOne);
  });

  testWidgets('a table and the records behind it become files', (tester) async {
    final files = <String, String>{};
    await openApp(
      tester,
      '/analytics/leads',
      demo: readDemo(),
      height: 3000,
      saveFile: (name, bytes, _) async => files[name] = utf8.decode(bytes),
    );
    Future<void> export(String what) async {
      await press(tester, 'Export');
      await tap(tester, find.text('Steps from lead to win').last);
      await tap(tester, find.text(what).last);
      await tester.tap(find.text('Export').last);
      await tester.pumpAndSettle();
    }

    await export('Results by group');
    await export('One row for each record');
    expect(files, hasLength(2));
    expect(files.keys.first, startsWith('tapish-sample-leads-by-source-'));
    final rows = const LineSplitter().convert(files.values.first);
    expect(rows.first, contains('captured,contacted,reply_rate'));
    expect(rows[1], startsWith('shared,11,11,0.6,3,8,0.2727'));
    expect(files.values.last, contains('Event app for a trade fair'));
  });

  testWidgets('every report opens from its name, in columns or in cards', (
    tester,
  ) async {
    for (final width in [390.0, 1280.0]) {
      final app = await openApp(
        tester,
        '/analytics',
        demo: readDemo(),
        width: width,
        height: 3000,
      );
      for (final (name, path, text) in [
        ('Proposals', 'proposals', 'Acceptance rate'),
        ('Forecast', 'forecast', 'EUR · By week'),
        ('Time', 'time', 'Earned per hour'),
        ('Done for you', 'done', 'What waited for your yes'),
        ('Your week', 'week', 'As it is now'),
      ]) {
        await tap(tester, find.text(name).last);
        expect(pathOf(app), '/analytics/$path');
        expect(find.text(text), findsWidgets);
      }
      expect(find.text('Team'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the team report: a member sees only their own row', (
    tester,
  ) async {
    final auth = SampleAuth();
    final rows = MemoryRows(() => auth.account?.id);
    final records = MemoryBackend();
    final team = MemoryTeam(records, rows, () => auth.account?.email);
    Future<String> be(String email) async {
      await auth.sendCode(email);
      await auth.signInWithCode(email, SampleAuth.code);
      await team.workspaces();
      return auth.account!.id;
    }

    void call(String id, String name) =>
        rows.tables['accounts']!.singleWhere((a) => a['id'] == id)['name'] =
            name;

    final ana = await be('ana@example.com');
    await rows.createWorkspace(id: 'w', name: 'Northlight', timeZone: 'UTC');
    rows.tables['onboarding']!.single['finished_at'] = '2027-01-01T00:00:00Z';
    rows.tables['entitlements']!.single['paid_plan'] = 'team';
    await team.invite('w', ['ben@example.com'], .member, '');
    final invitation = rows.tables['invitations']!.last['id']! as String;
    final ben = await be('ben@example.com');
    await team.answer(invitation, join: true);
    call(ana, 'Ana Reyes');
    call(ben, 'Ben Okafor');
    for (final (id, who) in [('l1', ana), ('l2', ben), ('l3', null)]) {
      records.serverWrites(SyncTable.leads, id, 'w', {
        'title': id,
        'source': 'typed',
        'stage': 'fresh',
        'assigned_to': who,
      });
    }
    Future<void> open() => openApp(
      tester,
      '/analytics/team',
      auth: auth,
      rows: rows,
      records: records,
      team: team,
      width: 1280,
      height: 2000,
    );
    await open();
    expect(find.text('Ben Okafor'), findsWidgets);
    expect(find.text('Ana Reyes'), findsNothing);
    expect(find.textContaining('You see your own numbers.'), findsOne);
    await tester.pumpWidget(const SizedBox());
    await be('ana@example.com');
    await open();
    expect(find.text('Ben Okafor'), findsWidgets);
    expect(find.text('Ana Reyes'), findsWidgets);
    expect(find.text('Nobody'), findsWidgets);
  });
}
