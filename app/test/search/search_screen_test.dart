import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/calendar/presentation/calendar_screen.dart';
import 'package:tapish/features/search/data/recent.dart';
import 'package:tapish/features/search/presentation/search_view.dart';

import '../app/onboarding_test.dart' show tap;
import '../helpers.dart';

void main() {
  Future<void> keys(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool command = false,
    String? sign,
  }) async {
    if (command) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    }
    await tester.sendKeyEvent(key, character: sign);
    if (command) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(SearchView),
        matching: find.byType(EditableText),
      ),
      text,
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
  }

  testWidgets('Ctrl and K find a lead, Enter opens it', (tester) async {
    final app = await openApp(tester, '/today', demo: readDemo(), width: 1280);
    await keys(tester, LogicalKeyboardKey.keyK, command: true);
    expect(find.byType(SearchView), findsOne);
    expect(tester.testTextInput.hasAnyClients, isTrue);
    expect(find.text('Records you open will show here.'), findsOne);
    await write(tester, 'clinic booking');
    await keys(tester, LogicalKeyboardKey.enter);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byType(SearchView), findsNothing);
    expect(app.read(routerProvider).state.uri.path, startsWith('/leads/'));
    expect(app.read(recentProvider), hasLength(1));
    // It is among the recent ones now.
    await keys(tester, LogicalKeyboardKey.keyK, command: true);
    expect(
      find.descendant(
        of: find.byType(SearchView),
        matching: find.textContaining('clinic booking', findRichText: true),
      ),
      findsOne,
    );
    await tap(tester, find.text('Clear'));
    expect(app.read(recentProvider), isEmpty);
  });

  testWidgets('a command goes to a place, and none changes a record', (
    tester,
  ) async {
    final app = await openApp(tester, '/today', demo: readDemo(), width: 1280);
    await keys(tester, LogicalKeyboardKey.keyK, command: true);
    await write(tester, '>calendar');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(app.read(routerProvider).state.uri.path, '/calendar');
    expect(find.byType(CalendarScreen), findsOne);
    await keys(tester, LogicalKeyboardKey.keyK, command: true);
    await write(tester, 'zzqx');
    expect(find.textContaining('Nothing found for ‘zzqx’'), findsOne);
  });

  testWidgets('more results have a page with an address', (tester) async {
    final app = await openApp(tester, '/today', demo: readDemo(), width: 1280);
    await keys(tester, LogicalKeyboardKey.keyK, command: true);
    await write(tester, 'app');
    await tester.dragUntilVisible(
      find.textContaining('Show all '),
      find.descendant(
        of: find.byType(SearchView),
        matching: find.byType(ListView),
      ),
      const Offset(0, -100),
    );
    await tap(tester, find.textContaining('Show all ').first);
    expect('${app.read(routerProvider).state.uri}', '/search?q=app&type=lead');
    app.read(routerProvider).go('/search?q=harbour&type=client');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Harbour & Finch', findRichText: true),
      findsOne,
    );
  });

  testWidgets('single keys go to places, not while typing and not when off', (
    tester,
  ) async {
    final app = await openApp(
      tester,
      '/today',
      demo: readDemo(),
      width: 1280,
      height: 4000,
    );
    String path() => app.read(routerProvider).state.uri.path;
    await keys(tester, LogicalKeyboardKey.keyG);
    await keys(tester, LogicalKeyboardKey.keyL);
    expect(path(), '/leads');
    await keys(tester, LogicalKeyboardKey.keyJ);
    final first = path();
    expect(first, startsWith('/leads/'));
    await keys(tester, LogicalKeyboardKey.keyJ);
    expect(path(), isNot(first));
    await keys(tester, LogicalKeyboardKey.keyK);
    expect(path(), first);
    await tester.showKeyboard(find.byType(EditableText).first);
    await keys(tester, LogicalKeyboardKey.keyJ);
    expect(path(), first);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await keys(tester, LogicalKeyboardKey.slash, sign: '?');
    expect(find.text('Keyboard shortcuts'), findsOne);
    // A dialog keeps the keys from the page under it.
    await keys(tester, LogicalKeyboardKey.keyJ);
    expect(path(), first);
    await tap(
      tester,
      find.byWidgetPredicate(
        (w) => w is TapishCheck && w.label == 'Single-key shortcuts',
      ),
    );
    await tap(tester, find.text('Got it'));
    await keys(tester, LogicalKeyboardKey.keyJ);
    expect(path(), first);
    await keys(tester, LogicalKeyboardKey.keyK, command: true);
    expect(find.byType(SearchView), findsOne);
  });

  testWidgets('on a phone it fills the screen', (tester) async {
    await openApp(tester, '/today', demo: readDemo());
    await tap(
      tester,
      find.byWidgetPredicate(
        (w) => w is TapishIconButton && w.label == 'Search',
      ),
    );
    expect(tester.getSize(find.byType(SearchView)).width, 390);
    await write(tester, 'yoga');
    expect(find.textContaining('Landing page', findRichText: true), findsOne);
  });
}
