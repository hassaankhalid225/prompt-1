import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/boards/data/memory_boards.dart';
import 'package:tapish/features/boards/domain/boards.dart';
import 'package:tapish/features/boards/presentation/board_words.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

import '../app/onboarding_test.dart' show press, tap, type;
import '../helpers.dart';

void main() {
  late SampleAuth auth;
  late MemoryRows rows;
  late MemoryBackend records;
  late MemoryBoards boards;

  setUp(() async {
    auth = SampleAuth();
    rows = MemoryRows(() => auth.account?.id);
    records = MemoryBackend();
    boards = MemoryBoards(records, rows)..learn();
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
    records: records,
    boards: boards,
    width: 390,
    height: 6000,
  );

  Iterable<Map<String, Object?>> leads() =>
      (records.tables[SyncTable.leads] ?? const {}).values.where(
        (l) => l['deleted_at'] == null,
      );

  testWidgets('without a board there is no way to one', (tester) async {
    boards.boards = [];
    await open(tester, Routes.capture);
    expect(find.text('Job boards'), findsNothing);
    await open(tester, Routes.suggestions);
    expect(find.text('This page is not available.'), findsOneWidget);
  });

  testWidgets('a search is made, seen before, paused and deleted', (
    tester,
  ) async {
    boards.searches.clear();
    final app = await open(tester, Routes.boards);
    await press(tester, 'New search');
    await press(tester, 'Create search');
    expect(find.text('Add at least one keyword to look for.'), findsOneWidget);
    await type(tester, 'Add a keyword', 'Figma');
    await press(tester, 'Create search');
    expect(pathOf(app), Routes.boards);
    expect(boards.searches.single['look_for'], ['Figma']);
    expect(find.textContaining('Inbox at 60 or more'), findsOneWidget);

    await press(tester, 'Open');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('1 listing of the last 7 days matches.'),
      findsOneWidget,
    );
    await type(tester, 'Estimated score of at least', '900');
    await press(tester, 'Save');
    expect(find.text('Enter a score from 0 to 100.'), findsOneWidget);
    await type(tester, 'Estimated score of at least', '75');
    await press(tester, 'Save');
    expect(boards.searches.single['line'], 75);

    await press(tester, 'Pause');
    expect(find.textContaining('Paused'), findsOneWidget);
    await press(tester, 'Resume');
    await press(tester, 'Delete');
    expect(find.textContaining('No saved search yet'), findsOneWidget);
    await tap(tester, find.text('Undo'));
    expect(find.textContaining('No saved search yet'), findsNothing);
  });

  testWidgets('no search without a board', (tester) async {
    await open(tester, Routes.boards);
    await tap(tester, find.text('Sample board').first);
    expect(
      find.text('Switch on at least one board to search it.'),
      findsOneWidget,
    );
    expect(find.text('New search'), findsNothing);
  });

  testWidgets('a suggestion becomes a lead, another is hidden', (tester) async {
    final app = await open(tester, Routes.myLeads);
    await tap(tester, find.text('6 job board suggestions'));
    expect(pathOf(app), Routes.suggestions);
    await type(tester, 'Filter by a word', 'tutor');
    expect(find.text('Freelance mobile designer and developer'), findsNothing);
    await press(tester, 'Hide');
    expect(find.text('Nothing here matches your filter.'), findsOneWidget);
    await tap(tester, find.text('Undo'));
    await press(tester, 'Open');
    expect(pathOf(app), Routes.suggestion('demo-6'));
    expect(
      find.text('From Sample board. View the original listing.'),
      findsOneWidget,
    );
    await press(tester, 'Save as lead');
    expect(leads().single['via'], 'Sample board');
    expect(leads().single['value_minor'], 2500);
    await tap(tester, find.text('Open lead'));
    expect(find.text('From Sample board'), findsOneWidget);
  });

  testWidgets('a closed listing is said on its lead', (tester) async {
    records.serverWrites(SyncTable.leads, 'l', 'w', {
      'title': 'Closed listing on Jobicy',
      'source': 'jobBoard',
      'via': 'Jobicy',
      'stage': 'fresh',
      'listing_closed_at': '2026-12-20T00:00:00Z',
    });
    await open(tester, Routes.myLead('l'));
    expect(find.text('This listing has closed.'), findsOneWidget);
    expect(find.textContaining('Jobicy closed it'), findsOneWidget);
  });

  test('pay is written as the board gave it', () {
    final s = StringsEn();
    const f = Formats();
    String words(Json pay) => payWords(s, f, ListingPay.of(pay)!);
    expect(
      words({'min_minor': 4000000, 'currency': 'EUR', 'per': 'year'}),
      'From EUR\u00a040,000.00 a year',
    );
    expect(ListingPay.of({'currency': 'EUR', 'per': 'year'}), isNull);
    expect(ListingPay.of({'min_minor': 1, 'per': 'day'}), isNull);
  });

  test('a listing is matched by whole words', () {
    const search = JobSearch(name: 'a', boards: ['sample'], lookFor: ['C']);
    Listing listing(String title) => Listing({
      'id': 'a',
      'board': 'sample',
      'title': title,
      'work': 'Contract',
      'posted_at': '2026-12-20T00:00:00Z',
    });
    expect(listingMatches(listing('C developer'), search), isTrue);
    expect(listingMatches(listing('C++ developer'), search), isFalse);
    expect(listingMatches(listing('React developer'), search), isFalse);
    expect(
      listingMatches(listing('C'), search.copyWith(leaveOut: ['c'])),
      isFalse,
    );
  });
}
