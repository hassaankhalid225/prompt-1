import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

import '../helpers.dart';
import 'onboarding_test.dart' show openForm, press, tap, type;

void main() {
  late SampleAuth auth;
  late MemoryRows rows;

  setUp(() async {
    auth = SampleAuth();
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    rows = MemoryRows(() => auth.account?.id);
  });

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String path = '/settings/scoring',
    double width = 390,
    bool online = true,
    MemoryServer? sync,
  }) => openApp(
    tester,
    path,
    width: width,
    auth: auth,
    rows: rows,
    sync: sync,
    online: Stream.value(online),
  );

  ScoringRules rules(ProviderContainer app) =>
      app.read(myWorkspaceProvider).requireValue.scoringRules;

  List<Map<String, Object?>> saved() => rows.tables['scoring_rules'] ?? [];

  Finder keep(String spoken) =>
      find.byWidgetPredicate((w) => w is PickChip && w.spoken == spoken);

  Finder slider(int i) => find.byType(Slider).at(i);

  void slide(WidgetTester tester, int i, double to) =>
      tester.widget<Slider>(slider(i)).onChanged!(to);

  testWidgets('weights stay at 100, a kept one does not move, and saving '
      'makes a version', (tester) async {
    final app = await open(tester);
    await tap(tester, keep('Keep Skills as it is'));
    slide(tester, 0, 60);
    await tester.pumpAndSettle();
    final shown = [
      for (final s in tester.widgetList<Slider>(find.byType(Slider))) s.value,
    ];
    expect(shown[0], 60);
    expect(shown[1], 25);
    expect(shown.reduce((a, b) => a + b), 100);
    expect(find.text('Unsaved changes'), findsOne);
    expect(saved(), isEmpty);
    await press(tester, 'Save rules');
    expect(saved().single['version'], 1);
    expect(rules(app).weights.first, 60);
    expect(find.text('Unsaved changes'), findsNothing);

    // The defaults come back only after they are saved.
    await press(tester, 'Reset to defaults');
    expect(rules(app).weights.first, 60);
    await press(tester, 'Save rules');
    expect(rules(app).weights, ScoringRules.usualWeights);

    // Let the message at the foot go.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await press(tester, 'Show earlier versions');
    expect(find.textContaining('Version 1, '), findsOne);
    await tap(
      tester,
      find.widgetWithText(TapishButton, 'Use this version').last,
    );
    expect(tester.widget<Slider>(slider(0)).value, 60);
    expect(rules(app).weights.first, 25);
  });

  testWidgets('a weight says when nothing else can give way', (tester) async {
    await open(tester);
    for (final part in ['Skills', 'Client', 'Clarity', 'Timing']) {
      await tap(tester, keep('Keep $part as it is'));
    }
    await tap(tester, keep('Keep Relationship as it is'));
    slide(tester, 0, 60);
    await tester.pumpAndSettle();
    expect(find.text('Unlock another part to change this one.'), findsOne);
    expect(tester.widget<Slider>(slider(0)).value, 25);
  });

  testWidgets('numbers, keywords, flags and countries change the rules', (
    tester,
  ) async {
    final app = await open(tester);
    await app.read(myWorkspaceProvider.notifier).setFact(
      FactKind.minimumProject,
      {'name': 'Smallest project', 'minor': 100000, 'currency': 'USD'},
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Empty means USD\u00A02,000.00.'), findsOne);
    await type(tester, 'Target for a project (optional)', '900');
    expect(
      find.text('Your target must be higher than your minimum.'),
      findsOne,
    );
    await type(tester, 'Target for a project (optional)', '4,000');
    await type(tester, 'Shortest notice I accept, in days', '99');
    expect(find.text('Enter a number of days from 0 to 60.'), findsOne);
    await type(tester, 'Shortest notice I accept, in days', '5');
    await tap(tester, find.text('Very little detail (−10)'));
    await tap(tester, find.text('Hourly work'));
    await press(tester, 'Add a country');
    await type(tester, 'Search countries and regions', 'Norway');
    await tap(tester, find.text('Norway').last);
    await press(tester, 'Save rules');
    final now = rules(app);
    expect(now.targetFixed, 400000);
    expect(now.minimumFixed, 100000);
    expect(now.shortestNotice, 5);
    expect(now.flagsOff, {RedFlag.littleDetail});
    expect(
      now.dealBreakers,
      containsAll([DealBreaker.hourlyWork, DealBreaker.country]),
    );
    expect(now.countries, ['NO']);
  });

  testWidgets('the preview shows the effect before saving', (tester) async {
    final app = await open(tester, path: '/leads');
    await openForm(tester);
    await type(tester, 'Title', 'Casino site');
    await press(tester, 'Add lead');
    await tap(tester, byTooltip('Back to Leads'));
    await tap(tester, find.text('More'));
    await tap(tester, find.text('Settings'));
    await tap(tester, find.text('Scoring rules'));
    expect(pathOf(app), '/settings/scoring');
    List<int> scores() => [
      for (final mark in tester.widgetList<ScoreMark>(find.byType(ScoreMark)))
        mark.score,
    ];
    expect(scores().first, scores().last);
    final field = find.descendant(
      of: find.ancestor(
        of: find.text('Keywords I do not want'),
        matching: find.byType(Column),
      ),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(field.first);
    await tester.enterText(field.first, 'casino');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(scores().last, lessThanOrEqualTo(20));
    expect(scores().first, greaterThan(20));
    expect(find.textContaining('1 would move down'), findsOne);

    // Leaving asks, and discarding keeps the old rules.
    await tester.drag(find.byType(ListView).first, const Offset(0, 9000));
    await tester.pumpAndSettle();
    await tap(tester, byTooltip('Back to Settings'));
    expect(find.text('Discard what you typed?'), findsOne);
    await tap(tester, find.text('Discard').last);
    expect(rules(app).blocked, isEmpty);
  });

  testWidgets('someone else saved first', (tester) async {
    final app = await open(tester);
    slide(tester, 0, 40);
    await tester.pumpAndSettle();
    rows.tables['scoring_rules'] = [
      {
        'workspace_id': app.read(myWorkspaceProvider).requireValue.id,
        'version': 1,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'rules': const ScoringRules(
          currency: 'USD',
          shortestNotice: 9,
        ).toJson(),
      },
    ];
    await press(tester, 'Save rules');
    expect(find.textContaining('Someone else changed the rules'), findsOne);
    expect(rules(app).shortestNotice, 9);
    expect(tester.widget<Slider>(slider(0)).value, 40);
    await press(tester, 'Save rules');
    expect(saved(), hasLength(2));
    expect(rules(app).weights.first, 40);
  });

  testWidgets('offline the rules can be tried but not saved', (tester) async {
    await open(tester, online: false);
    slide(tester, 0, 40);
    await tester.pumpAndSettle();
    expect(find.textContaining('Your changes are kept'), findsOne);
    expect(
      tester
          .widget<TapishButton>(find.widgetWithText(TapishButton, 'Save rules'))
          .onPressed,
      isNull,
    );
    rows.failure = const NoConnection();
    expect(saved(), isEmpty);
  });
}
