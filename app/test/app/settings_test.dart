import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

import '../helpers.dart';

Finder button(String label) =>
    find.byWidgetPredicate((w) => w is TapishButton && w.label == label);

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is TapishField && w.label == label),
  matching: find.byType(EditableText),
);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens the list of a field and picks a row of it.
Future<void> pick(
  WidgetTester tester,
  String label,
  String row, [
  String? search,
]) async {
  await tap(
    tester,
    find
        .descendant(
          of: find.byWidgetPredicate(
            (w) => w is ChoiceField && w.label == label,
          ),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  if (search != null) {
    await tester.enterText(find.byType(EditableText).last, search);
    await tester.pumpAndSettle();
  }
  await tap(
    tester,
    find.descendant(
      of: find.byWidgetPredicate((w) => w is ChoiceDialog),
      matching: find.text(row),
    ),
  );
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
    WidgetTester tester,
    String path, {
    double width = 390,
    Stream<bool>? online,
  }) => openApp(
    tester,
    path,
    auth: auth,
    rows: rows,
    width: width,
    online: online,
  );

  testWidgets('every row of the list opens its screen and leads back', (
    tester,
  ) async {
    final app = await open(tester, '/settings');
    for (final (row, path) in [
      ('Account', 'account'),
      ('Security', 'security'),
      ('Region and formats', 'region'),
      ('Appearance', 'appearance'),
      ('Sync', 'sync'),
      ('Profile', 'profile'),
      ('Workspace details', 'workspace'),
      ('Data', 'data'),
    ]) {
      await tap(tester, find.text(row));
      expect(pathOf(app), '/settings/$path');
      await tap(tester, byTooltip('Back to Settings'));
      expect(pathOf(app), '/settings');
    }
    for (final (row, path) in [
      ('What you do', 'about'),
      ('Rates and goals', 'rates'),
      ('Where your leads come from', 'sources'),
    ]) {
      await tap(tester, find.text('Profile'));
      await tap(tester, find.text(row));
      expect(pathOf(app), '/settings/profile/$path');
      expect(find.text('Skip setup'), findsNothing);
      await tap(tester, byTooltip('Back to Profile'));
      await tap(tester, byTooltip('Back to Settings'));
    }
  });

  testWidgets('a wide window shows the list beside the screen', (tester) async {
    final app = await open(tester, '/settings', width: 1280);
    expect(find.text('Your name'), findsOne);
    await tap(tester, find.text('Data'));
    expect(pathOf(app), '/settings/data');
    expect(find.text('Security'), findsOne);
    expect(byTooltip('Back to Settings'), findsNothing);
  });

  testWidgets('a new person starts with the formats of their region', (
    tester,
  ) async {
    final app = await open(tester, '/settings/region');
    expect(app.read(myFormatsProvider).clock24, isFalse);
    expect(app.read(myFormatsProvider).weekStart, DateTime.sunday);
    await pick(tester, 'Region', 'Germany', 'germ');
    expect(
      app.read(myFormatsProvider),
      const Formats(number: NumberStyle.pointComma),
    );
    expect(find.text('Formats set to the usual ones for Germany.'), findsOne);
    expect(find.textContaining('1.234,56'), findsWidgets);
    await tap(tester, find.text('Undo'));
    expect(app.read(myFormatsProvider).number, NumberStyle.commaPoint);
    expect(rows.tables['accounts']!.single['region'], 'PK');

    await pick(tester, 'Date format', '2026-12-24');
    await pick(tester, 'First day of the week', 'Saturday');
    final row = rows.tables['accounts']!.single;
    expect((row['date_style'], row['week_starts_on']), ('iso', 6));
    expect(find.textContaining('2026-12-24, 2:30'), findsOne);
  });

  testWidgets('without a connection formats can be read, not changed', (
    tester,
  ) async {
    await open(tester, '/settings/region');
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/settings/region', online: Stream.value(false));
    expect(find.text('Needs a connection'), findsOne);
    expect(
      tester
          .widgetList<ChoiceField>(
            find.byWidgetPredicate((w) => w is ChoiceField),
          )
          .every((field) => field.onPicked == null),
      isTrue,
    );
  });

  testWidgets('the country moves only formats that nobody changed', (
    tester,
  ) async {
    await open(tester, '/settings/workspace');
    final row = rows.tables['workspaces']!.single;
    row['number_style'] = 'apostrophePoint';
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/settings/workspace');
    await pick(tester, 'Country', 'United States', 'united st');
    expect(row['country'], 'US');
    expect(row['date_style'], 'monthNameDay');
    expect(row['paper_size'], 'letter');
    expect(row['number_style'], 'apostrophePoint');
    await pick(tester, 'Time zone', 'America/New York', 'new york');
    expect(row['time_zone'], 'America/New_York');
  });

  testWidgets('a new password needs a code and works afterwards', (
    tester,
  ) async {
    await open(tester, '/settings/security');
    await tester.enterText(field('New password'), 'short');
    await tap(tester, button('Save password'));
    expect(find.text('Use at least 10 characters.'), findsOne);
    await tester.enterText(field('New password'), 'a long password');
    await tap(tester, button('Save password'));
    expect(find.text('Confirm it is you'), findsOne);
    await tester.enterText(field('Code'), '111111');
    await tap(tester, button('Continue'));
    expect(find.textContaining('That code is not right'), findsOne);
    await tester.enterText(field('Code'), SampleAuth.code);
    await tap(tester, button('Continue'));
    expect(find.text('Your password is changed.'), findsOne);
    await auth.signInWithPassword('ana@example.com', 'a long password');
  });

  testWidgets('the exports hold the records', (tester) async {
    await open(tester, '/settings/data');
    rows.tables['leads'] = [
      {
        'id': '1',
        'workspace_id': rows.tables['workspaces']!.single['id'],
        'title': '=SUM(A1)',
        'description': 'Two\nlines, "quoted"',
        'budget_minor': -5,
        'versions': {'title': 1},
      },
    ];
    final saved = <String, Uint8List>{};
    await tester.pumpWidget(const SizedBox());
    await openApp(
      tester,
      '/settings/data',
      auth: auth,
      rows: rows,
      saveFile: (name, bytes, _) async => saved[name] = bytes,
    );
    await tap(tester, button('Export this workspace'));
    await tap(tester, button('Export my account data'));
    expect(saved.keys.first, matches(r'^tapish-ana-\d{4}-\d\d-\d\d\.zip$'));
    final zip = ZipDecoder().decodeBytes(saved.values.first);
    final csv = utf8.decode(zip.find('csv/leads.csv')!.content);
    expect(csv, contains("'=SUM(A1),\"Two\nlines, \"\"quoted\"\"\",-5"));
    expect(csv, isNot(contains('versions')));
    expect(zip.find('README.txt'), isNotNull);
    final account = jsonDecode(utf8.decode(saved.values.last)) as Map;
    expect(account['email'], 'ana@example.com');
    expect(account['workspaces'], hasLength(1));
  });

  testWidgets('an account is deleted after a code and can be kept', (
    tester,
  ) async {
    await open(tester, '/settings/data');
    await tap(tester, button('Delete my account'));
    expect(find.text('Delete your account?'), findsOne);
    await tap(tester, button('Delete my account').last);
    await tester.enterText(field('Code'), SampleAuth.code);
    await tap(tester, button('Continue'));
    expect(auth.account, isNull);
    expect(find.textContaining('will be deleted in 30 days'), findsOne);

    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    await tester.pumpWidget(const SizedBox());
    final later = await open(tester, '/leads');
    expect(find.text('Keep your account?'), findsOne);
    await tap(tester, button('Keep my account'));
    expect(find.text('Keep your account?'), findsNothing);
    expect(pathOf(later), startsWith('/onboarding'));
  });
}
