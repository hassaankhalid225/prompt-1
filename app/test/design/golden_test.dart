@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/gallery/presentation/gallery_sections.dart';
import 'package:tapish/features/gallery/presentation/text_page.dart';

import '../helpers.dart';

void main() {
  for (final dark in [false, true]) {
    final name = dark ? 'coal' : 'paper';
    testWidgets('gallery, $name', (tester) async {
      setWindow(tester, 1100, 7000);
      await tester.pumpWidget(
        page(
          dark: dark,
          const SingleChildScrollView(
            padding: EdgeInsets.all(TapishSpace.s6),
            child: GallerySections(),
          ),
        ),
      );
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/gallery_$name.png'),
      );
    });

    for (final (screen, path, width, height) in [
      ('leads_phone', '/leads', 390.0, 844.0),
      ('lead_phone', '/leads/lead-8', 390.0, 1500.0),
      ('leads_desktop', '/leads/lead-1', 1440.0, 900.0),
      ('pipeline_desktop', '/pipeline', 1440.0, 900.0),
    ]) {
      testWidgets('$screen, $name', (tester) async {
        await openApp(
          tester,
          path,
          demo: readDemo(),
          width: width,
          height: height,
          stored: {'demo.theme': dark ? 'dark' : 'light'},
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${screen}_$name.png'),
        );
      });
    }
  }

  testWidgets('long text at 320, text at 200%', (tester) async {
    setWindow(tester, 330, 17000);
    await tester.pumpWidget(
      page(
        const SingleChildScrollView(
          child: TextFrame(long: true, size: 2, width: 320),
        ),
      ),
    );
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/long_text_320.png'),
    );
  });
}
