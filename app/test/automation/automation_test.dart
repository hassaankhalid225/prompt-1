import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/starter_mail.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/demo/data/demo_server.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

import '../helpers.dart';

final _s = StringsEn();

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is TapishButton && w.label == label);
Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is TapishField && w.label == label),
  matching: find.byType(TextField),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.last);
  await tester.pumpAndSettle();
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

Future<(ProviderContainer, DemoServer)> _open(
  WidgetTester tester,
  String path, {
  double width = 1440,
  double textScale = 1,
}) async {
  final demo = readDemo();
  final app = await openApp(
    tester,
    path,
    demo: demo,
    width: width,
    textScale: textScale,
    height: 1800,
  );
  for (final provider in [
    automationsProvider,
    doneProvider,
    noticesProvider,
    enrolmentsProvider,
  ]) {
    app.listen(provider, (_, _) {});
  }
  // The scores are told after two seconds.
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
  return (app, demo);
}

Map<String, Object?> _row(DemoServer demo, SyncTable table, String id) =>
    demo.backend.tables[table]![id]!;

void main() {
  test('the built-in automations are the ones of the database', () {
    final sql = File('../supabase/migrations/20270101000009_automations.sql')
        .readAsStringSync();
    for (final (key, name, trigger, step) in builtInAutomations) {
      expect(sql, contains("('$key', '$name', '${jsonEncode(trigger)}'"));
      if (step['title'] ?? step['text'] case final String words) {
        expect(sql, contains(words));
      }
    }
  });

  testWidgets('a sent proposal asks to follow up, and a yes starts it', (
    tester,
  ) async {
    final (app, demo) = await _open(tester, '/leads/lead-4');
    await demo.backend.signIn(DemoServer.person).push([
      OutgoingChange(
        key: 'move',
        kind: ChangeKind.update,
        table: SyncTable.leads,
        recordId: 'lead-4',
        workspaceId: DemoServer.workspace,
        fields: const {'stage': 'proposalSent'},
        seen: const {},
        madeAt: DateTime.now(),
      ),
    ]);
    await tester.pumpAndSettle();
    expect(app.read(questionsProvider), hasLength(1));
    await _tap(tester, find.text(_s.today));
    await _tap(
      tester,
      find.text(
        _s.questionStart('After a proposal', 'E-commerce site speed-up'),
      ),
    );
    await _tap(tester, _button(_s.startYes));
    expect(app.read(questionsProvider), isEmpty);
    expect(
      app
          .read(enrolmentsProvider)
          .value!
          .where((e) => e.leadId == 'lead-4' && e.isGoing),
      hasLength(1),
    );
    await tester.pump(const Duration(minutes: 31));
  });

  testWidgets('a line dismisses weak leads, and Undo brings them back', (
    tester,
  ) async {
    final (app, demo) = await _open(tester, '/automations');
    await demo.rows.update(
      'autopilot',
      where: {'workspace_id': DemoServer.workspace},
      fields: {'dismiss_below': 79},
    );
    await demo.automation.noteScores(DemoServer.workspace, [
      {'id': 'lead-8', 'score': 12, 'band': 'cold'},
    ]);
    await tester.pumpAndSettle();
    expect(_row(demo, SyncTable.leads, 'lead-8')['stage'], 'dismissed');
    await _tap(tester, find.text(_s.autoActivity));
    expect(
      find.text(_s.doneDismissed(r'Build me a ride-hailing app for $300')),
      findsOne,
    );
    await _tap(tester, _button(_s.undo).first);
    expect(_row(demo, SyncTable.leads, 'lead-8')['stage'], 'fresh');
    expect(app.read(doneProvider).value!.where((d) => d.undone), hasLength(1));
  });

  testWidgets('an own automation is built, runs, and is deleted', (
    tester,
  ) async {
    final (app, demo) = await _open(tester, '/automations');
    await _tap(tester, _button(_s.autoNew));
    await tester.enterText(_field(_s.nameWord), 'Welcome');
    await _tap(tester, _button(_s.saveChanges));
    expect(find.text(_s.autoNoSteps), findsOne);
    await _tap(tester, _button(_s.autoAddCondition));
    for (final kind in [_s.doTask, _s.doTag]) {
      await _tap(
        tester,
        find.byWidgetPredicate((w) => w is PickChip && w.text == kind),
      );
    }
    await _tap(tester, _button(_s.saveChanges));
    expect(find.text(_s.autoNotFinished), findsOne);
    await tester.enterText(
      _field(_s.seqTaskTitle),
      'Read {{lead.title}} today',
    );
    await tester.enterText(_field(_s.doTagName), 'Fresh');
    await _tap(tester, _button(_s.saveChanges));
    expect(find.text('Welcome'), findsOne);

    await demo.backend.signIn(DemoServer.person).push([
      OutgoingChange(
        key: 'new',
        kind: ChangeKind.insert,
        table: SyncTable.leads,
        recordId: 'lead-new',
        workspaceId: DemoServer.workspace,
        fields: const {'title': 'A shop', 'stage': 'fresh'},
        seen: const {},
        madeAt: DateTime.now(),
      ),
    ]);
    await tester.pumpAndSettle();
    expect(_row(demo, SyncTable.leads, 'lead-new')['tags'], ['Fresh']);
    expect(
      demo.backend.tables[SyncTable.tasks]!.values.map((t) => t['title']),
      contains('Read A shop today'),
    );

    await _tap(tester, find.text('Welcome'));
    await _tap(tester, _button(_s.autoDelete));
    await _tap(tester, _button(_s.autoDelete));
    expect(
      app.read(automationsProvider).value!.where((a) => a.builtIn == null),
      isEmpty,
    );
  });

  testWidgets('switches are kept, and a built-in one keeps its words', (
    tester,
  ) async {
    final (app, demo) = await _open(tester, '/automations');
    await _tap(tester, find.text(_s.autoTellHot));
    Automation hot() => app
        .read(automationsProvider)
        .value!
        .firstWhere((a) => a.builtIn == 'tellHot');
    expect(hot().isOn, isFalse);
    await _tap(tester, find.text(_s.levelManual));
    expect(demo.rows.tables['autopilot']!.single['level'], 'manual');
    final answer = await demo.backend.signIn(DemoServer.person).push([
      OutgoingChange(
        key: 'words',
        kind: ChangeKind.update,
        table: SyncTable.automations,
        recordId: hot().id,
        workspaceId: DemoServer.workspace,
        fields: const {'name': 'Mine'},
        seen: const {},
        madeAt: DateTime.now(),
      ),
    ]);
    expect(answer.single.refusal, RefusalReason.valueNotAllowed);
  });

  testWidgets('notifications are read, and lead to their settings', (
    tester,
  ) async {
    final (app, demo) = await _open(tester, '/notifications');
    expect(app.read(unreadNoticesProvider), 3);
    await _tap(tester, _button(_s.noticesRead));
    expect(app.read(unreadNoticesProvider), 0);
    demo.mail.receive(
      workspaceId: DemoServer.workspace,
      email: 'amelia@hollinhome.example',
      name: 'Amelia Clarke',
      leadId: 'lead-4',
      body: 'Yes.',
    );
    await tester.pumpAndSettle();
    expect(app.read(unreadNoticesProvider), 1);
    await _tap(tester, _button(_s.noticeSettings));
    expect(find.text(_s.alertsDemo), findsOneWidget);
    app.read(routerProvider).go('/notifications');
    await tester.pumpAndSettle();
    await _tap(tester, find.text(_s.noticeReplied('Sanne de Wit')));
    expect(
      find.text('React dashboard rebuild for an energy company'),
      findsWidgets,
    );
  });

  for (final (width, scale) in [
    (320.0, 1.0),
    (320.0, 2.0),
    (700.0, 1.0),
    (1440.0, 1.0),
  ]) {
    testWidgets('the screens fit $width at $scale', (tester) async {
      for (final path in [
        '/automations',
        '/automations/activity',
        '/automations/sequences',
        '/automations/new',
        '/notifications',
        '/more',
      ]) {
        await _open(tester, path, width: width, textScale: scale);
        expect(tester.takeException(), isNull, reason: path);
      }
    });
  }
}
