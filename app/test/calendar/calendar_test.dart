import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/demo/data/demo_server.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

import '../helpers.dart';

final _s = StringsEn();

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is TapishButton && w.label == label);
Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is TapishField && w.label == label),
  matching: find.byType(TextField),
);
Finder _spoken(String part) => find.byWidgetPredicate(
  (w) => w is Pressable && (w.label ?? '').contains(part),
);
Finder _toggle(String label) =>
    find.byWidgetPredicate((w) => w is TapishCheck && w.label == label);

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
    height: 1800,
    textScale: textScale,
  );
  return (app, demo);
}

Json _page(DemoServer demo) => demo.rows.tables['booking_pages']!.single;

typedef Json = Map<String, Object?>;

void main() {
  testWidgets('every view shows the booking, also with large text', (
    tester,
  ) async {
    for (final (width, scale) in [
      (1440.0, 1.0),
      (1440.0, 2.0),
      (700.0, 2.0),
      (390.0, 1.0),
      (390.0, 2.0),
      (320.0, 1.0),
    ]) {
      await _open(tester, '/calendar', width: width, textScale: scale);
      expect(tester.takeException(), isNull);
      final views = find.text(_s.viewMonth);
      for (final view in [
        if (views.evaluate().isNotEmpty) ...[
          _s.viewAgenda,
          _s.viewWeek,
          _s.viewMonth,
        ],
      ]) {
        await _tap(tester, find.text(view));
        expect(tester.takeException(), isNull, reason: '$view $width $scale');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the agenda has each kind and hides one', (tester) async {
    await _open(tester, '/calendar', width: 390);
    for (final part in [
      'Booking, Intro call: Sanne de Wit',
      'Busy, Dentist',
      'Task, Reply to Sanne',
      'Follow-up, Re-contact a past client: Noor Halabi',
    ]) {
      expect(_spoken(part), findsOneWidget, reason: part);
    }
    // The clock of the visitor is there too.
    expect(_spoken('for Sanne'), findsOneWidget);
    await _tap(
      tester,
      find.byWidgetPredicate((w) => w is PickChip && w.text == _s.kindBusy),
    );
    expect(_spoken('Busy, Dentist'), findsNothing);
  });

  testWidgets('a time is blocked, changed, removed and brought back', (
    tester,
  ) async {
    final (app, demo) = await _open(tester, '/calendar', width: 390);
    app.listen(busyTimesProvider, (_, _) {});
    Iterable<Json> held() => demo.backend.tables[SyncTable.busyTimes]!.values
        .where((r) => r['deleted_at'] == null);
    final before = held().length;
    await _tap(tester, _button(_s.blockTime));
    await _tap(tester, find.text(_s.allDay));
    await tester.enterText(_field(_s.busyLabel), 'Trip');
    await _tap(tester, _button(_s.blockTime));
    expect(held(), hasLength(before + 1));
    await _tap(tester, _spoken('Busy, Trip'));
    await _tap(tester, _button(_s.busyRemove));
    expect(held(), hasLength(before));
    await _tap(tester, find.text(_s.undo));
    expect(held(), hasLength(before + 1));
  });

  testWidgets('a click on an empty time makes a task there', (tester) async {
    final (_, demo) = await _open(tester, '/calendar');
    final grid = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.controller != null,
    );
    await tester.tapAt(tester.getTopRight(grid.last) + const Offset(-60, 20));
    await tester.pumpAndSettle();
    await _tap(tester, find.text(_s.addTaskHere));
    await tester.enterText(_field(_s.taskTitle), 'Quiet work');
    await _tap(tester, _button(_s.addTask));
    // The scores are told two seconds later.
    await tester.pump(const Duration(seconds: 3));
    final task = demo.backend.tables[SyncTable.tasks]!.values.firstWhere(
      (t) => t['title'] == 'Quiet work',
    );
    expect(task['due_at'], matches(r'^\d\d:[03]0'));
  });

  testWidgets('a booking is moved and cancelled', (tester) async {
    final (_, demo) = await _open(tester, '/calendar/booking/booking-1');
    Json row() => demo.backend.tables[SyncTable.bookings]!['booking-1']!;
    final was = row()['starts_at'];
    expect(find.text(_s.howKnown), findsOneWidget);
    await _tap(tester, _button(_s.moveBooking));
    await tester.tap(
      find
          .descendant(
            of: find.byType(TapishDialog),
            matching: find.byWidgetPredicate(
              (w) => w is TapishButton && RegExp(r'\d:\d\d').hasMatch(w.label),
            ),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await _tap(tester, _button(_s.moveOnly));
    expect(row()['starts_at'], isNot(was));
    expect(row()['moves'], 2);
    await _tap(tester, _button(_s.cancelBooking));
    await tester.enterText(_field(_s.cancelReason), 'Ill');
    await _tap(tester, _button(_s.cancelBooking));
    expect(row()['state'], 'cancelled');
    expect(find.text(_s.bookingReason('Ill')), findsOneWidget);
    expect(_button(_s.moveBooking), findsNothing);
  });

  testWidgets('the page: hours, a new type and the switch', (tester) async {
    final (_, demo) = await _open(tester, '/settings/booking');
    expect(find.text(_s.bookingNoSite), findsOneWidget);
    await _tap(tester, find.text(_s.pageOn));
    expect(_page(demo)['is_on'], isFalse);

    await _tap(tester, _button(_s.addType));
    await _tap(tester, _button(_s.addType));
    expect(find.text(_s.typeNameMissing), findsOneWidget);
    expect(find.text(_s.httpsBad), findsOneWidget);
    await tester.enterText(_field(_s.typeName), 'Intro call');
    await tester.enterText(_field(_s.typeVideo), 'https://meet.example/x');
    await _tap(tester, _button(_s.addQuestion));
    await tester.enterText(_field(_s.question), 'Your deadline?');
    await tester.pump();
    await _tap(tester, _button(_s.addType));
    final added = (_page(demo)['types']! as List).last as Json;
    expect(added['slug'], 'intro-call-2');
    expect(added['questions'], [
      {'kind': 'short', 'label': 'Your deadline?', 'required': false},
    ]);

    await _tap(tester, find.text(_s.hoursTitle));
    await _tap(tester, find.textContaining('Mon to Fri'));
    await _tap(tester, find.text(_s.saturday));
    expect((_page(demo)['hours']! as Json)['6'], [
      ['10:00', '17:00'],
    ]);
    await _tap(tester, find.text(_s.saturday));
    expect(_page(demo)['hours'], isNot(contains('6')));
  });

  testWidgets('a new person sets the page up', (tester) async {
    final demo = readDemo();
    demo.rows.tables['booking_pages']!.clear();
    await openApp(tester, '/settings/booking', demo: demo, height: 1800);
    await _tap(tester, _button(_s.bookingStart));
    expect(_page(demo)['slug'], 'lena-fischer');
    // It cannot go on before the emails were seen.
    expect(tester.widget<TapishCheck>(_toggle(_s.pageOn)).onChanged, isNull);
    await _tap(tester, _button(_s.seeEmails));
    await _tap(tester, _button(_s.gotIt));
    await _tap(tester, find.text(_s.pageOn));
    expect(_page(demo)['is_on'], isTrue);
  });

  testWidgets('the calendar file of a booking', (tester) async {
    late String file;
    await openApp(
      tester,
      '/calendar/booking/booking-1',
      demo: readDemo(),
      width: 1440,
      saveFile: (name, bytes, type) async => file = utf8.decode(bytes),
    );
    await _tap(tester, _button(_s.calendarFile));
    expect(file, contains('SUMMARY:Intro call: Sanne'));
  });

  test('two pages cannot have one address', () async {
    final rows = MemoryRows(() => 'a');
    await rows.insert('booking_pages', {'slug': 'x'});
    expect(
      rows.insert('booking_pages', {'slug': 'x'}),
      throwsA(isA<ValueRefused>()),
    );
  });
}
