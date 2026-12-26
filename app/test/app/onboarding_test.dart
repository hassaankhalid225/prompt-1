import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

import '../helpers.dart';

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is TapishField && w.label == label),
  matching: find.byType(EditableText),
);

Finder chip(String text) =>
    find.byWidgetPredicate((w) => w is PickChip && w.text == text);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, String label) => tap(
  tester,
  find.byWidgetPredicate((w) => w is TapishButton && w.label == label),
);

/// Opens the form for a typed lead.
Future<void> openForm(WidgetTester tester) async {
  await press(tester, 'Add lead');
  await tap(tester, find.text('Type a lead'));
}

Future<void> type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.enterText(field(label), text);
  await tester.pumpAndSettle();
}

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
    WidgetTester tester, [
    String path = '/',
    Stream<bool>? online,
  ]) => openApp(tester, path, auth: auth, rows: rows, online: online);

  MyWorkspace now(ProviderContainer app) =>
      app.read(myWorkspaceProvider).requireValue;

  testWidgets('a new person fills in the three steps', (tester) async {
    final app = await open(tester);
    expect(pathOf(app), '/onboarding/skills');
    expect(find.text('Step 1 of 3'), findsOne);
    expect(now(app).name, 'ana');
    expect(rows.tables['workspaces']!.single['time_zone'], 'Asia/Karachi');

    await type(tester, 'Your name', 'Ana Silva');
    await type(tester, 'Your role', 'web dev');
    await tap(tester, chip('Web developer'));
    for (final skill in ['HTML', 'CSS', 'React']) {
      await tap(tester, chip(skill));
    }
    await type(tester, 'Add a skill', 'Svelte, html');
    await press(tester, 'Continue');
    // "html" is there already, so the page stays and says so.
    expect(pathOf(app), '/onboarding/skills');
    expect(find.text('This is already in your list.'), findsOne);
    await type(tester, 'Add a skill', '');
    await press(tester, 'Continue');

    expect(pathOf(app), '/onboarding/rates');
    expect(now(app).name, 'Ana Silva');
    expect(now(app).fact(FactKind.role)!.name, 'Web developer');
    expect(
      [for (final fact in now(app).all(FactKind.skill)) fact.name],
      ['HTML', 'CSS', 'React', 'Svelte'],
    );
    expect(chip('PKR'), findsOne);
    await type(tester, 'Smallest project you would take', '1,500');
    await type(tester, 'Your hourly rate', '25.50');
    await type(tester, 'Hours a week you can give to new work', '20');
    await type(tester, 'Income you are aiming for each month', '4000');
    await type(tester, 'Projects you want to win each month', '2');
    await press(tester, 'Continue');

    expect(pathOf(app), '/onboarding/sources');
    expect(now(app).fact(FactKind.minimumProject)!.amount.minor, 150000);
    expect(now(app).fact(FactKind.hourlyRate)!.amount.minor, 2550);
    expect(now(app).incomeGoal!.minor, 400000);
    expect(now(app).projectsGoal, 2);
    await tap(tester, chip('Upwork'));
    expect(find.textContaining('stay on that marketplace'), findsOne);
    await tap(tester, chip('Other'));
    await type(tester, 'What is it called?', 'Local meetups');
    await press(tester, 'Continue');

    expect(pathOf(app), '/leads');
    await tap(tester, find.text('More'));
    await tap(tester, find.text('Settings'));
    expect(now(app).origins, ['upwork', 'other', 'Local meetups']);
    expect(find.textContaining('Pro trial. 21 days left.'), findsOne);
    expect(find.text('Finish setting up'), findsNothing);

    // Everything is on the server: another device sees the same.
    await tester.pumpWidget(const SizedBox());
    final other = await open(tester);
    expect(pathOf(other), '/leads');
    expect(now(other).name, 'Ana Silva');
    expect(now(other).all(FactKind.skill), hasLength(4));
    expect(rows.tables['workspaces'], hasLength(1));
    // Weekly capacity is never given to a draft.
    expect(
      rows.tables['profile_facts']!.singleWhere(
        (row) => row['kind'] == 'capacity',
      )['use_in_proposals'],
      'private',
    );
  });

  testWidgets('skipping keeps what was typed and moves on', (tester) async {
    final app = await open(tester);
    await type(tester, 'Your role', 'Juggler');
    await press(tester, 'Skip for now');
    expect(pathOf(app), '/onboarding/rates');
    expect(now(app).fact(FactKind.role)!.name, 'Juggler');
    expect(now(app).setup['about_you'], 'skipped');
    // The next start goes on from the step reached.
    await tester.pumpWidget(const SizedBox());
    final later = await open(tester);
    expect(pathOf(later), '/onboarding/rates');
    await press(tester, 'Skip setup');
    expect(pathOf(later), '/leads');
    await tap(tester, find.text('More'));
    await tap(tester, find.text('Settings'));
    await press(tester, 'Finish setting up');
    expect(pathOf(later), '/onboarding/skills');
    expect(find.text('Juggler'), findsOne);
  });

  testWidgets('a removed skill can be put back', (tester) async {
    final app = await open(tester);
    await type(tester, 'Add a skill', 'Juggling, Chess');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tap(tester, chip('Juggling'));
    expect(now(app).all(FactKind.skill).single.name, 'Chess');
    expect(find.text('Juggling removed.'), findsOne);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(
      [for (final fact in now(app).all(FactKind.skill)) fact.name],
      ['Juggling', 'Chess'],
    );
  });

  testWidgets('the optional part is stored in the profile', (tester) async {
    final app = await open(tester);
    await tap(tester, find.text('More about your work (optional)'));
    await type(tester, 'A link to your work', 'ftp://ana.example');
    await type(tester, 'A sample of your writing', 'Too short.');
    await press(tester, 'Continue');
    expect(find.text('This does not look like a web address.'), findsOne);
    expect(find.text('Add a little more: at least 50 characters.'), findsOne);
    expect(pathOf(app), '/onboarding/skills');
    final sample = 'Thank you for the clear brief. ' * 3;
    await type(tester, 'A link to your work', 'https://ana.example/work');
    await type(tester, 'A sample of your writing', sample);
    await type(tester, 'Add a service', 'Logo design');
    await press(tester, 'Continue');
    expect(pathOf(app), '/onboarding/rates');
    expect(now(app).fact(FactKind.sampleWork)!.fields, {
      'title': 'My work',
      'url': 'https://ana.example/work',
    });
    expect(now(app).sample!.body, sample.trim());
    expect(now(app).fact(FactKind.service)!.name, 'Logo design');
  });

  testWidgets('a team names its workspace', (tester) async {
    final app = await open(tester);
    await tester.tap(find.text('With a team'));
    await tester.pumpAndSettle();
    await type(tester, 'Team or company name', 'Acme <Studio>');
    await press(tester, 'Continue');
    expect(find.textContaining('Use 2 to 80 letters'), findsOne);
    await type(tester, 'Team or company name', 'Čapek & Söhne');
    await type(tester, 'Your name', 'Ana Silva');
    await press(tester, 'Continue');
    expect(now(app).name, 'Čapek & Söhne');
    expect(now(app).accountName, 'Ana Silva');
  });

  testWidgets('another currency keeps the numbers and says so', (tester) async {
    final app = await open(tester, '/onboarding/rates');
    await type(tester, 'Smallest project you would take', '300');
    await type(tester, 'Your hourly rate', '25.50');
    await tap(tester, chip('More'));
    await type(tester, 'Search currencies', 'yen');
    await tester.tap(find.textContaining('JPY'));
    await tester.pumpAndSettle();
    expect(now(app).currency, 'JPY');
    expect(find.textContaining('were not converted'), findsOne);
    final minimum = now(app).fact(FactKind.minimumProject)!.amount;
    expect((minimum.minor, minimum.currency), (300, 'JPY'));
    // Yen have no decimals, so this one has to be typed again.
    expect(find.text('JPY has 0 decimal places.'), findsOne);
  });

  testWidgets('amounts that make no sense are explained', (tester) async {
    await open(tester, '/onboarding/rates');
    for (final (typed, message) in [
      ('a lot', 'Enter the amount as a number, for example 1,500.'),
      ('1,5', 'Enter the amount as a number, for example 1,500.'),
      ('0', 'Enter an amount above zero, or leave this empty.'),
      ('1.555', 'USD has 2 decimal places.'),
      ('1000000000', 'Enter 999,999,999 or less.'),
    ]) {
      await type(tester, 'Your hourly rate', typed);
      await press(tester, 'Continue');
      expect(find.text(message), findsOne, reason: typed);
    }
    await type(tester, 'Your hourly rate', '');
    await type(tester, 'Hours a week you can give to new work', '169');
    await press(tester, 'Continue');
    expect(find.text('Enter a number from 1 to 168.'), findsOne);
  });

  testWidgets('a value that was not stored stays and can be sent again', (
    tester,
  ) async {
    final app = await open(tester);
    rows.failure = const ServerTrouble();
    await type(tester, 'Your role', 'Juggler');
    await press(tester, 'Continue');
    expect(pathOf(app), '/onboarding/skills');
    expect(
      find.text('We could not save your change. It is still here.'),
      findsOne,
    );
    expect(find.text('Juggler'), findsOne);
    rows.failure = null;
    await press(tester, 'Try again');
    expect(now(app).fact(FactKind.role)!.name, 'Juggler');
    expect(find.text('Saved'), findsOne);
  });

  testWidgets('without the server there is a way to try again', (tester) async {
    rows.failure = const NoConnection();
    final app = await open(tester);
    expect(find.textContaining('We could not load this.'), findsOne);
    rows.failure = null;
    await press(tester, 'Try again');
    expect(pathOf(app), '/onboarding/skills');
  });

  testWidgets('offline the fields wait and setup can be left', (tester) async {
    final app = await open(tester, '/onboarding/skills', Stream.value(false));
    expect(find.text('Needs a connection'), findsOne);
    expect(
      tester
          .widget<TapishField>(
            find.byWidgetPredicate(
              (w) => w is TapishField && w.label == 'Your role',
            ),
          )
          .enabled,
      isFalse,
    );
    rows.failure = const NoConnection();
    await press(tester, 'Skip setup');
    expect(pathOf(app), isNot('/onboarding/skills'));
  });

  testWidgets('the setup steps fit every width and text size', (tester) async {
    for (final path in ['skills', 'rates', 'sources']) {
      for (final (width, scale) in [
        (320.0, 2.0),
        (390.0, 1.0),
        (1440.0, 1.3),
      ]) {
        await openApp(
          tester,
          '/onboarding/$path',
          auth: auth,
          rows: rows,
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: '$path $width');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
