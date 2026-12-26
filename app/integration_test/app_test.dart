// Runs the real app, with its real files and storage, on a device.
import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tapish/features/my_leads/presentation/my_leads_screen.dart';
import 'package:tapish/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('from the welcome screen to a lead and back', (tester) async {
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(finder, findsWidgets);
    }

    await app.main();
    await waitFor(find.text('Try with sample data'));
    await tester.tap(find.text('Try with sample data'));
    await waitFor(find.text('3 things need you today.'));

    await tester.tap(find.text('Leads').hitTestable());
    await waitFor(find.byType(LeadRow));
    await tester.tap(find.byType(LeadRow).hitTestable().first);
    await waitFor(find.text('WHY 89'));
    await tester.binding.handlePopRoute();
    await waitFor(find.byType(LeadRow));

    await tester.tap(find.text('Pipeline').hitTestable());
    await waitFor(
      find.text('React dashboard rebuild for an energy company').hitTestable(),
    );
    // The last stage is below the fold on a phone.
    final won = find.text('Marketplace MVP for a US startup').hitTestable();
    await tester.scrollUntilVisible(
      won,
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    expect(won, findsOne);
  });
}
