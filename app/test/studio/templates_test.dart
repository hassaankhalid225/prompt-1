import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/domain/starter_mail.dart';
import 'package:tapish/core/sync/domain/starter_texts.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

import '../helpers.dart';
import 'studio_test.dart' show button, tap;

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is TapishField && w.label == label),
  matching: find.byType(EditableText),
);

void main() {
  late SampleAuth auth;

  setUp(() async {
    auth = SampleAuth();
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
  });

  Future<ProviderContainer> open(
    WidgetTester tester,
    String path, {
    double width = 390,
    double textScale = 1,
  }) async {
    final app = await openApp(
      tester,
      path,
      width: width,
      height: 1800,
      textScale: textScale,
      auth: auth,
      rows: MemoryRows(() => auth.account?.id),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    return app;
  }

  List<ReusableText> texts(ProviderContainer app) =>
      app.read(textsProvider).value!;

  testWidgets('a snippet is made, copied, deleted and brought back', (
    tester,
  ) async {
    final app = await open(tester, Routes.templates);
    await tap(tester, find.text('Snippets'));
    await tap(tester, find.text('New snippet'));
    await tap(tester, find.text('Save'));
    expect(find.text('Give it a name.'), findsOne);
    expect(find.text('A snippet needs some text.'), findsOne);
    await tester.enterText(field('Name'), 'Hours');
    await tester.enterText(field('Text'), 'I answer within a day, ');
    await tap(tester, find.text('Your name'));
    await tap(tester, find.text('Save'));
    expect(pathOf(app), Routes.snippets);
    final made = texts(app).singleWhere((text) => text.name == 'Hours');
    expect(made.isSnippet, isTrue);
    expect(made.body, 'I answer within a day, {{my.name}}');

    await tap(tester, byTooltip('Duplicate “Hours”'));
    expect(find.text('Hours (copy)'), findsOne);
    await tap(tester, byTooltip('Remove Hours'));
    expect(find.text('Hours'), findsNothing);
    await tap(tester, find.text('Undo'));
    expect(find.text('Hours'), findsOne);
  });

  testWidgets('an edited starter can be restored beside it', (tester) async {
    final app = await open(tester, Routes.templates);
    await tap(tester, find.text('Short reply').first);
    await tester.enterText(field('Name'), 'My short one');
    await tester.pumpAndSettle();
    app.read(routerProvider).go(Routes.templates);
    await tester.pumpAndSettle();
    // Leaving asks first.
    expect(find.text('Keep editing'), findsOne);
    await tap(tester, find.text('Keep editing'));
    await tap(tester, find.text('Save'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tap(tester, find.text('Restore starter set'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(
      texts(app),
      hasLength(starterTexts.length + starterEmails.length + 1),
    );
  });

  testWidgets('a result, a client and the years join the profile', (
    tester,
  ) async {
    final app = await open(tester, Routes.profilePart('work'));
    MyWorkspace held() => app.read(myWorkspaceProvider).value!;
    await tester.enterText(field('Years of experience (optional)'), '8');
    await tap(tester, find.text('Add a result'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(held().fact(FactKind.experience)!.fields['years'], 8);

    await tester.enterText(field('Title'), 'Rebuilt a checkout');
    await tester.enterText(field('Number 1: what it is'), 'Sales');
    await tester.enterText(field('Value 1'), '+38%');
    await tester.enterText(field('Year (optional)'), '2999');
    await tap(tester, find.text('Save'));
    expect(find.textContaining('Enter a year from 1950'), findsOne);
    await tester.enterText(field('Year (optional)'), '2024');
    await tap(tester, find.text('Save'));
    expect(pathOf(app), Routes.profilePart('work'));
    expect(held().all(FactKind.result).single.words, contains('Sales: +38%'));

    await tap(tester, find.text('Rebuilt a checkout'));
    await tester.enterText(field('Title'), 'Rebuilt the checkout');
    await tap(tester, find.text('Save'));
    expect(
      held().all(FactKind.result).single.fields['title'],
      'Rebuilt the checkout',
    );

    await tap(tester, find.text('Add a client'));
    await tester.enterText(field('Client’s name or company'), 'Rosa’s Bakery');
    await tap(tester, find.text('Save'));
    expect(
      find.text('Add a description, or this client will not be mentioned.'),
      findsOne,
    );
    await tap(tester, byTooltip('Remove Rosa’s Bakery'));
    expect(held().all(FactKind.client), isEmpty);
    await tap(tester, find.text('Undo'));
    expect(held().all(FactKind.client), hasLength(1));
    expect(button(tester, 'Add a client').onPressed, isNotNull);
  });

  testWidgets('a rate typed last is stored when the page closes', (
    tester,
  ) async {
    final app = await open(tester, Routes.profilePart('rates'));
    await tester.enterText(field('Your hourly rate'), '85');
    app.read(routerProvider).go(Routes.myLeads);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    final rate = app.read(myWorkspaceProvider).value!.fact(FactKind.hourlyRate);
    expect(rate?.fields['minor'], 8500);
  });

  testWidgets('the new settings fit every width and text size', (tester) async {
    for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (1280.0, 1.0)]) {
      for (final path in [
        Routes.templates,
        Routes.snippets,
        Routes.newTemplate,
        Routes.newSnippet,
        Routes.ai,
        Routes.profilePart('work'),
        Routes.workEntry('result', 'new'),
        Routes.workEntry('client', 'new'),
      ]) {
        await open(tester, path, width: width, textScale: scale);
        expect(tester.takeException(), isNull, reason: '$path $width $scale');
      }
    }
  });
}
