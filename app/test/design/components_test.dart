import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/features/gallery/presentation/gallery_sections.dart';
import 'package:tapish/features/gallery/presentation/text_page.dart';

import '../helpers.dart';

void main() {
  testWidgets('a button works by touch, Enter and Space', (tester) async {
    var presses = 0;
    await tester.pumpWidget(
      page(
        Center(
          child: TapishButton(label: 'Go', onPressed: () => presses++),
        ),
      ),
    );
    await tester.tap(find.text('Go'));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(presses, 3);
  });

  testWidgets('a loading or disabled button does nothing', (tester) async {
    var presses = 0;
    await tester.pumpWidget(
      page(
        Column(
          children: [
            TapishButton(
              label: 'Busy',
              loading: true,
              onPressed: () => presses++,
            ),
            const TapishButton(label: 'Off', onPressed: null),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Busy'));
    await tester.tap(find.text('Off'));
    expect(presses, 0);
  });

  testWidgets('screen reader names', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      page(
        Column(
          children: [
            const ScoreMark(86),
            const StageStepper(LeadStage.proposalSent),
            BandFilter(counts: const {}, value: null, onChanged: (_) {}),
            const StageStamp(LeadStage.lost),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Score 86 of 100, Hot'), findsOne);
    expect(find.bySemanticsLabel('Stage: Proposal sent, 3 of 5'), findsOne);
    expect(find.bySemanticsLabel('Hot, 0 leads'), findsOne);
    expect(find.bySemanticsLabel('Lost'), findsOne);
    semantics.dispose();
  });

  testWidgets('touch targets and labels meet the guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    setWindow(tester, 1100, 6000);
    await tester.pumpWidget(
      page(const SingleChildScrollView(child: GallerySections())),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  // The flutter_test binding fails a test on any overflow.
  for (final width in [320.0, 390.0, 768.0]) {
    for (final size in [1.0, 1.3, 2.0]) {
      for (final long in [false, true]) {
        testWidgets('nothing overflows at $width, text ×$size, long: $long', (
          tester,
        ) async {
          setWindow(tester, width + 10, 900);
          await tester.pumpWidget(
            page(
              SingleChildScrollView(
                child: TextFrame(long: long, size: size, width: width),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
