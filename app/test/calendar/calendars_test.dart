import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/platform/shared_text.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/calendar/data/memory_calendars.dart';
import 'package:tapish/features/calendar/domain/calendars.dart';

import '../app/onboarding_test.dart' show press, tap, type;
import '../helpers.dart';

void main() {
  late SampleAuth auth;
  late MemoryRows rows;

  setUp(() async {
    auth = SampleAuth();
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    rows = MemoryRows(() => auth.account?.id);
    await rows.createWorkspace(id: 'w', name: 'Northlight', timeZone: 'UTC');
    rows.tables['onboarding']!.single['finished_at'] = '2027-01-01T00:00:00Z';
    rows.tables['accounts']!.single['name'] = 'Ana Reyes';
  });

  Future<void> open(
    WidgetTester tester,
    String path, [
    MemoryCalendars? server,
  ]) => openApp(
    tester,
    path,
    auth: auth,
    rows: rows,
    records: MemoryBackend(),
    calendars: server,
    height: 6000,
  );
  Future<void> last(WidgetTester tester, String label) => tap(
    tester,
    find.byWidgetPredicate((w) => w is TapishButton && w.label == label).last,
  );

  test('a chat link needs a number with its country', () {
    expect(
      '${whatsAppChat('+44 (0)20 7946-0958')}',
      'https://wa.me/442079460958',
    );
    expect('${whatsAppChat('0049 151 2345678')}', 'https://wa.me/491512345678');
    expect(whatsAppChat('0151 2345678'), isNull);
    expect(whatsAppChat('+12'), isNull);
    expect(whatsAppChat(null), isNull);
  });

  test('shared words come once, whichever place an app puts them in', () {
    expect(
      sharedWords({
        'title': 'A job',
        'text': 'A job https://a.example/1',
        'url': 'https://a.example/1',
      }),
      'A job\nA job https://a.example/1',
    );
    expect(sharedWords({'text': ' ', 'url': ''}), isNull);
  });

  testWidgets('a shared text waits in the box for a pasted lead', (
    tester,
  ) async {
    await open(tester, '${Routes.pasteLead}?title=Shop+app&text=Budget+%24900');
    expect(find.text('Shop app\nBudget \$900'), findsOneWidget);
  });

  testWidgets('a private address is made once, chosen, renewed and ended', (
    tester,
  ) async {
    final server = MemoryCalendars();
    await open(tester, Routes.calendars, server);
    await press(tester, 'Create my private address');
    expect(find.textContaining('sample-1.ics'), findsOneWidget);
    await press(tester, 'I have copied it');
    expect(find.text('Not read yet'), findsOneWidget);
    await tap(tester, find.text('Follow-ups'));
    await tap(tester, find.text('Show names and titles'));
    expect(server.feed!['parts'], ['bookings', 'tasks', 'followUps']);
    expect(server.feed!['names'], false);
    await press(tester, 'Make a new address');
    await last(tester, 'Make a new address');
    expect(find.textContaining('sample-2.ics'), findsOneWidget);
    await press(tester, 'I have copied it');
    expect(server.feed!['names'], false);
    await press(tester, 'Turn off');
    await last(tester, 'Turn off');
    expect(server.feed, isNull);
  });

  testWidgets('another calendar is added, and says when it can not be read', (
    tester,
  ) async {
    final server = MemoryCalendars();
    await open(tester, Routes.calendars, server);
    await press(tester, 'Add a calendar');
    await press(tester, 'Add calendar');
    expect(find.text('Give this calendar a name.'), findsOneWidget);
    await type(tester, 'Name', 'Family');
    await type(tester, 'Calendar address', 'family');
    await press(tester, 'Add calendar');
    expect(find.textContaining('Enter the whole address'), findsOneWidget);
    await type(tester, 'Calendar address', 'webcal://calendar.example/x.ics');
    await press(tester, 'Add calendar');
    expect(find.text('calendar.example'), findsOneWidget);
    server.outside.single['problem'] = 'gone';
    await press(tester, 'Read now');
    expect(find.textContaining('no longer works'), findsOneWidget);
    expect(find.textContaining('still block'), findsOneWidget);
    await press(tester, 'Remove');
    await last(tester, 'Remove');
    expect(server.outside, isEmpty);
  });

  test('an unknown problem is still a problem', () {
    expect(
      const OutsideCalendar({'problem': 'timeout'}).problem,
      OutsideProblem.other,
    );
    expect(const OutsideCalendar({}).problem, isNull);
  });
}
