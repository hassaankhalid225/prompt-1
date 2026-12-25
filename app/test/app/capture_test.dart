import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

import '../helpers.dart';
import 'onboarding_test.dart' show field, openForm, press, tap, type;

const post = r'''
Flutter app for a dental clinic
We need a booking app for our three clinics. Patients choose a dentist, pick a
time and get a reminder. The design is ready in Figma and the API exists.
Budget: $6,000 fixed price
Skills: Flutter, Firebase
Payment verified. 12 hires. 4.9 of 5 (10 reviews)''';

void main() {
  late SampleAuth auth;
  late MemoryRows rows;
  late MemoryBackend backend;
  late MemoryServer server;

  setUp(() async {
    auth = SampleAuth();
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    rows = MemoryRows(() => auth.account?.id);
    backend = MemoryBackend();
    server = backend.signIn(auth.account!.id);
  });

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String path = '/leads',
    double width = 390,
    bool online = true,
  }) => openApp(
    tester,
    path,
    width: width,
    auth: auth,
    rows: rows,
    sync: server,
    online: Stream.value(online),
  );

  Iterable<Map<String, Object?>> stored() =>
      backend.tables[SyncTable.leads]!.values;

  Future<void> paste(WidgetTester tester, String text) async {
    await press(tester, 'Add lead');
    await tap(tester, find.text('Paste a lead'));
    await type(tester, 'Paste the job post, message or email here', text);
    // In a wide window the list beside it has a button with the same words.
    await tap(tester, find.widgetWithText(TapishButton, 'Add lead').last);
  }

  int shownScore(WidgetTester tester) =>
      tester.widget<ScoreMark>(find.byType(ScoreMark).first).score;

  testWidgets('a pasted job becomes a scored lead with its reasons', (
    tester,
  ) async {
    final app = await open(tester);
    final change = app.read(myWorkspaceProvider.notifier);
    await change.addFact(FactKind.skill, {'name': 'Flutter'});
    await change.setFact(FactKind.minimumProject, {
      'name': 'Smallest project',
      'minor': 150000,
      'currency': 'USD',
    });
    await tester.pumpAndSettle();
    await paste(tester, post);

    expect(pathOf(app), startsWith('/leads/'));
    expect(find.text('Lead added.'), findsOne);
    final lead = stored().single;
    expect(lead['title'], 'Flutter app for a dental clinic');
    expect(lead['source'], 'pasted');
    expect(lead['captured_text'], post);
    expect(lead['value_minor'], 600000);
    expect(lead['budget_kind'], 'fixed');
    expect(lead['skills'], containsAll(['Flutter', 'Firebase']));
    expect(
      (lead['field_sources']! as Map).keys,
      containsAll(['value', 'skills', 'client_signals']),
    );
    expect(find.textContaining('Read from the text'), findsAtLeast(3));
    expect(
      find.textContaining('is at or above your target of USD\u00A03,000.00.'),
      findsOne,
    );
    expect(find.textContaining('You have 1 of the '), findsOne);
    expect(find.text('What holds this score back'.toUpperCase()), findsOne);
    final before = shownScore(tester);

    // A skill more in the profile counts at once.
    await change.addFact(FactKind.skill, {'name': 'Firebase'});
    await tester.pumpAndSettle();
    expect(shownScore(tester), greaterThan(before));

    // What a person changes is no longer marked as read from the text.
    await tap(tester, byTooltip('Edit lead'));
    await type(tester, 'Budget (optional)', '7000');
    await press(tester, 'Save');
    expect(stored().single['value_minor'], 700000);
    expect(
      (stored().single['field_sources']! as Map).keys,
      isNot(contains('value')),
    );
    expect(stored().single['captured_text'], post);
  });

  testWidgets('undo takes a pasted lead away', (tester) async {
    final app = await open(tester);
    await paste(tester, post);
    await tap(tester, find.text('Undo'));
    expect(pathOf(app), '/leads');
    expect(find.text('No leads yet'), findsOne);
  });

  testWidgets('a red flag shows its words and can be cleared', (tester) async {
    await open(tester);
    await paste(
      tester,
      '$post\nPlease do a free test project first so we can compare.',
    );
    expect(find.textContaining('Asks for free work: “'), findsOne);
    final before = shownScore(tester);
    await press(tester, 'Not a problem');
    expect(stored().single['cleared_flags'], ['freeWork']);
    expect(shownScore(tester), greaterThan(before));
    await press(tester, 'Count it again');
    expect(stored().single['cleared_flags'], isEmpty);
    expect(shownScore(tester), before);
  });

  testWidgets('the notice about a marketplace is asked once', (tester) async {
    final app = await open(tester);
    const link = 'https://www.upwork.com/jobs/~01';
    await paste(tester, '$post\n$link\nana@clinic.example');
    expect(find.text('Before you save leads from Upwork'), findsOne);
    await press(tester, 'Don’t save');
    expect(stored(), isEmpty);
    expect(tester.widget<EditableText>(field('Link')).controller.text, link);
    await press(tester, 'Add lead');
    await press(tester, 'I understand, save the lead');
    expect(stored().single['marketplace'], 'Upwork');
    expect(stored().single['marketplace_from'], 'link');
    expect(stored().single['client_email'], isNull);
    expect(rows.tables['accounts']!.single['marketplace_notice_version'], 1);
    expect(find.text('You submit this one yourself'), findsOne);

    await tap(tester, byTooltip('Back to Leads'));
    await paste(tester, 'Logo for a bakery\nhttps://www.upwork.com/jobs/~02');
    expect(find.text('Before you save leads from Upwork'), findsNothing);
    expect(stored(), hasLength(2));
    expect(pathOf(app), startsWith('/leads/'));
  });

  testWidgets('the answer to the notice waits for a connection', (
    tester,
  ) async {
    server.offline = true;
    final app = await open(tester);
    rows.failure = const NoConnection();
    await paste(tester, '$post\nhttps://www.fiverr.com/x');
    await press(tester, 'I understand, save the lead');
    expect(pathOf(app), startsWith('/leads/'));
    final kept = await SharedPreferences.getInstance();
    expect(
      kept.getKeys().where((key) => key.startsWith('notice.')),
      hasLength(1),
    );
    rows.failure = null;
    await tap(tester, byTooltip('Back to Leads'));
    await paste(tester, 'Logo for a bakery\nhttps://www.fiverr.com/y');
    expect(find.textContaining('Before you save'), findsNothing);
    expect(rows.tables['accounts']!.single['marketplace_notice_version'], 1);
  });

  testWidgets('nothing is taken from a site that forbids it', (tester) async {
    final app = await open(tester);
    await paste(tester, 'Web work\nhttps://newyork.craigslist.org/web/1.html');
    expect(
      find.textContaining('cannot take content from Craigslist'),
      findsOne,
    );
    expect(stored(), isEmpty);
    await press(tester, 'Type a lead');
    expect(pathOf(app), '/leads/new/type');
  });

  testWidgets('a lead that is there already is shown first', (tester) async {
    final app = await open(tester);
    await paste(tester, '$post\nhttps://clinic.example/job/1');
    final first = pathOf(app);
    await tap(tester, byTooltip('Back to Leads'));
    await paste(tester, '$post\nhttps://clinic.example/job/1');
    expect(find.text('You may already have this lead'), findsOne);
    await press(tester, 'Open existing lead');
    expect(pathOf(app), first);
    expect(stored(), hasLength(1));

    await tap(tester, byTooltip('Back to Leads'));
    await paste(tester, '$post\nhttps://clinic.example/job/1');
    await press(tester, 'Save as new lead');
    expect(stored(), hasLength(2));
  });

  testWidgets('a link alone needs details, and opens only by a tap', (
    tester,
  ) async {
    final opened = <Uri>[];
    await openApp(
      tester,
      '/leads',
      auth: auth,
      rows: rows,
      sync: server,
      openLink: (address) async {
        opened.add(address);
        return true;
      },
    );
    await paste(tester, 'https://clinic.example/job/1');
    expect(stored().single['title'], 'Lead from clinic.example');
    expect(stored().single['needs_details'], true);
    expect(find.textContaining('Tapish does not open links.'), findsOne);
    expect(opened, isEmpty);
    await press(tester, 'Open clinic.example in your browser');
    expect(opened.single, Uri.parse('https://clinic.example/job/1'));
  });

  testWidgets('several leads can be added one after the other', (tester) async {
    final app = await open(tester);
    await press(tester, 'Add lead');
    await tap(tester, find.text('Paste a lead'));
    await tap(tester, find.text('Stay here to add another'));
    const label = 'Paste the job post, message or email here';
    await type(tester, label, 'Logo for a bakery');
    await press(tester, 'Add lead');
    expect(pathOf(app), '/leads/new/paste');
    expect(tester.widget<EditableText>(field(label)).controller.text, '');
    expect(stored(), hasLength(1));
    await tap(tester, find.text('Open'));
    expect(pathOf(app), startsWith('/leads/'));
  });

  testWidgets('the clipboard is read only by a tap, and long text is cut', (
    tester,
  ) async {
    var reads = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method != 'Clipboard.getData') return null;
        reads++;
        return {'text': 'a' * 20001};
      },
    );
    await open(tester);
    await press(tester, 'Add lead');
    await tap(tester, find.text('Paste a lead'));
    expect(reads, 0);
    await press(tester, 'Paste from clipboard');
    expect(reads, 1);
    expect(find.textContaining('Tapish kept the first 20,000'), findsOne);
    // Leaving asks, also for a pasted text.
    await press(tester, 'Cancel');
    expect(find.text('Discard what you typed?'), findsOne);
  });

  testWidgets('leads stand by score, and a band can be chosen', (tester) async {
    await open(tester, width: 1280);
    await paste(tester, 'Logo');
    await paste(tester, post);
    List<int> scores() => [
      for (final mark in tester.widgetList<ScoreMark>(
        find.descendant(
          of: find.byType(CustomScrollView).first,
          matching: find.byType(ScoreMark),
        ),
      ))
        mark.score,
    ];
    final byScore = scores();
    expect(byScore, hasLength(2));
    expect(byScore.first, greaterThan(byScore.last));
    await tap(tester, find.text('Highest score first'));
    expect(find.text('Newest first'), findsOne);
  });

  testWidgets('a typed lead keeps everything the form asks for', (
    tester,
  ) async {
    await open(tester);
    await openForm(tester);
    await type(tester, 'Title', 'Shop redesign');
    await type(tester, 'Budget (optional)', '2000');
    await type(tester, 'Up to (optional)', '1000');
    await tap(tester, find.text('Fixed price'));
    await tap(tester, find.text('Not set').first);
    await tap(tester, find.text('Referral'));
    // A word that is still in the field is not lost.
    await type(tester, 'Add a skill', 'Shopify, CSS');
    await press(tester, 'More details');
    await tap(tester, find.text('Yes'));
    await type(tester, 'Past hires', '3');
    await type(tester, 'Rating, 0 to 5', '6');
    await press(tester, 'Add lead');
    expect(find.text('This must be more than the first amount.'), findsOne);
    expect(find.textContaining('Enter a rating from 0 to 5'), findsOne);
    await type(tester, 'Up to (optional)', '3000');
    await type(tester, 'Rating, 0 to 5', '4.5');
    await press(tester, 'Add lead');
    final lead = stored().single;
    expect(lead['source'], 'typed');
    expect(lead['value_minor'], 200000);
    expect(lead['budget_max_minor'], 300000);
    expect(lead['budget_kind'], 'fixed');
    expect(lead['relationship'], 'referral');
    expect(lead['skills'], ['Shopify', 'CSS']);
    expect(lead['client_signals'], {
      'payment_verified': true,
      'hires': 3,
      'rating_tenths': 45,
    });
    expect(find.textContaining('Payment verified. 3 past hires.'), findsAny);
    expect(find.textContaining('Read from the text'), findsNothing);
  });
}
