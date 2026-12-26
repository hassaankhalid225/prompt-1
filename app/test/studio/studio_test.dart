import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/router/router.dart';

import '../helpers.dart';

/// Everything that was copied.
List<String> watchClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}

Finder get editor =>
    find.byWidgetPredicate((w) => w is TextField && w.maxLines == null);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

TapishButton button(WidgetTester tester, String label) => tester.widget(
  find.byWidgetPredicate((w) => w is TapishButton && w.label == label),
);

void main() {
  testWidgets('the demo writes a sample draft that can be copied', (
    tester,
  ) async {
    final copied = watchClipboard(tester);
    final app = await openApp(tester, demo: readDemo(), '/leads/lead-1');
    await tap(tester, find.text('Write a proposal'));
    expect(pathOf(app), '/leads/lead-1/proposal');
    expect(find.text('No draft yet'), findsOne);
    expect(button(tester, 'Copy proposal').onPressed, isNull);

    await tap(tester, find.text('Write a draft'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    final text = tester.widget<TextField>(editor).controller!.text;
    expect(text, startsWith('Hi Daniel,'));
    expect(find.textContaining('It was not written by AI.'), findsOne);

    await tap(tester, find.text('Copy proposal'));
    expect(copied.single, text);
    // The lead has no link, so the question comes at once.
    expect(find.text('Did you submit it on Upwork?'), findsOne);
    await tap(tester, find.text('Yes, I submitted it'));
    expect(find.text('Marked as submitted'), findsOne);
  });

  testWidgets('a claim that is not in the profile stops the copy', (
    tester,
  ) async {
    final app = await openApp(
      tester,
      demo: readDemo(),
      '/leads/lead-4/proposal',
      width: 1280,
      height: 1400,
    );
    await tester.enterText(
      editor,
      'Your shop loses buyers while it loads. I made one 73% faster. '
      'What is slow today?',
    );
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('“73%”'), findsOne);
    expect(button(tester, 'Copy text').onPressed, isNull);

    // Taking the sentence out clears it, and it can come back.
    await tap(tester, find.text('Remove'));
    expect(
      tester.widget<TextField>(editor).controller!.text,
      isNot(contains('73%')),
    );
    expect(button(tester, 'Copy text').onPressed, isNotNull);
    await tap(tester, find.text('Undo'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(button(tester, 'Copy text').onPressed, isNull);

    await tap(tester, find.text('Add to my profile'));
    expect(button(tester, 'Add to profile').onPressed, isNull);
    await tap(
      tester,
      find.text('This is true and I can show it if a client asks.'),
    );
    await tap(tester, find.text('Add to profile'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(button(tester, 'Copy text').onPressed, isNotNull);
    expect(pathOf(app), '/leads/lead-4/proposal');
  });

  testWidgets('a blank is asked about before the copy', (tester) async {
    final copied = watchClipboard(tester);
    await openApp(tester, demo: readDemo(), '/leads/lead-2/proposal');
    await tap(tester, find.text('Start from a template'));
    await tap(tester, find.text('Short reply').last);
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tap(tester, find.text('Copy text'));
    expect(find.text('Before you copy'), findsOne);
    await tap(tester, find.text('Show me'));
    expect(copied, isEmpty);
    final field = tester.widget<TextField>(editor).controller!;
    expect(field.selection.textInside(field.text), startsWith('[['));
    await tap(tester, find.text('Copy text'));
    await tap(tester, find.text('Copy anyway'));
    expect(copied.single, field.text);
  });

  testWidgets('another opening, and the text before it comes back', (
    tester,
  ) async {
    final app = await openApp(
      tester,
      demo: readDemo(),
      '/leads/lead-2/proposal',
    );
    await tap(tester, find.text('Write a draft'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    final before = tester.widget<TextField>(editor).controller!.text;
    await tap(tester, find.text('See 3 other angles'));
    await tap(tester, find.text('Use this opening'));
    final after = tester.widget<TextField>(editor).controller!.text;
    expect(after, isNot(before));
    expect(after.split('\n\n').skip(1), before.split('\n\n').skip(1));

    app.read(routerProvider).go('/leads/lead-2/proposal?panel=versions');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Version 1 · Sample draft'));
    await tap(tester, find.text('Restore'));
    expect(tester.widget<TextField>(editor).controller!.text, before);
  });

  testWidgets('AI is off for a lead whose client asked for none', (
    tester,
  ) async {
    await openApp(tester, demo: readDemo(), '/leads/lead-2/proposal');
    await tap(tester, byTooltip('More'));
    await tap(tester, find.text('The client asked for no AI'));
    expect(find.text('AI drafting is off for this lead'), findsOne);
    expect(button(tester, 'Write a draft').onPressed, isNull);
    await tap(tester, find.text('Turn AI on for this lead'));
    expect(button(tester, 'Write a draft').onPressed, isNotNull);
  });

  testWidgets('what needs an account says so in the demo', (tester) async {
    await openApp(tester, demo: readDemo(), '/leads/lead-2/proposal');
    await tap(tester, find.text('Write a draft'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tap(tester, find.text('Ask for changes'));
    expect(find.text('This needs an account'), findsOne);
  });

  testWidgets('the brief shapes the next draft', (tester) async {
    await openApp(
      tester,
      demo: readDemo(),
      '/leads/lead-2/proposal?panel=brief',
      width: 1280,
      height: 3000,
    );
    await tap(tester, find.textContaining('Detailed ('));
    await tap(tester, find.textContaining('A clear plan.'));
    await tester.enterText(
      find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is TapishField && w.label == 'Add a point',
        ),
        matching: find.byType(TextField),
      ),
      'We start on Monday',
    );
    await tester.pump();
    await tap(
      tester,
      find.byWidgetPredicate(
        (w) => w is TapishButton && w.label == 'Add a point',
      ),
    );
    await tap(tester, find.text('Write a draft'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    final text = tester.widget<TextField>(editor).controller!.text;
    expect(text, contains('We start on Monday.'));
    expect(text, contains('three steps'));
  });

  testWidgets('every panel fits every width and text size', (tester) async {
    for (final (width, scale) in [
      (320.0, 1.0),
      (320.0, 2.0),
      (700.0, 1.0),
      (840.0, 1.0),
      (1280.0, 2.0),
      (1700.0, 1.0),
    ]) {
      final app = await openApp(
        tester,
        demo: readDemo(),
        '/leads/lead-1/proposal',
        width: width,
        textScale: scale,
      );
      await tap(tester, find.text('Write a draft'));
      await tester.pumpAndSettle(const Duration(seconds: 3));
      for (final panel in [
        'claims', 'checklist', 'angles', 'snippets', 'versions', 'brief', //
      ]) {
        app.read(routerProvider).go('/leads/lead-1/proposal?panel=$panel');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$panel $width $scale');
      }
    }
  });
}
