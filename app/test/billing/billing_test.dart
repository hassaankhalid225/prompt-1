import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/billing/data/stores.dart';
import 'package:tapish/features/billing/domain/billing.dart';

import '../app/onboarding_test.dart' show press, tap;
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
  });

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String path = '/settings/billing',
    bool onWeb = true,
    Stream<bool>? online,
    double width = 390,
  }) => openApp(
    tester,
    path,
    auth: auth,
    rows: rows,
    onWeb: onWeb,
    online: online,
    width: width,
  );
  Map<String, Object?> plan() => rows.tables['entitlements']!.single;

  test('the saving of a year is rounded down', () {
    expect(
      savedPercent(const Money(1500, 'USD'), const Money(14400, 'USD')),
      20,
    );
    expect(
      savedPercent(const Money(3900, 'USD'), const Money(37200, 'USD')),
      20,
    );
    expect(
      savedPercent(const Money(1000, 'USD'), const Money(10001, 'USD')),
      16,
    );
  });

  test('a period ends on the same day or the last of a shorter month', () {
    DateTime after(int y, int m, int d, [PlanPeriod p = PlanPeriod.month]) =>
        periodAfter(DateTime(y, m, d), p);
    expect(after(2026, 12, 26), DateTime(2027, 1, 26));
    expect(after(2027, 1, 31), DateTime(2027, 2, 28));
    expect(after(2028, 2, 29, PlanPeriod.year), DateTime(2029, 2, 28));
  });

  testWidgets('buys a plan, moves up, and down later', (tester) async {
    final app = await open(tester);
    expect(find.text('Pro trial'), findsWidgets);
    expect(find.textContaining('21 days left.'), findsOne);
    expect(find.text('Cancel plan'), findsNothing);

    await press(tester, 'See plans');
    expect(find.text('USD\u00a015.00 a month'), findsOne);
    expect(find.textContaining('Save 20%'), findsOne);
    await press(tester, 'Choose Pro');
    expect(find.text('Pro, monthly, for Northlight'), findsOne);
    expect(find.textContaining('are not added'), findsOne);
    expect(find.textContaining('never sees your card number'), findsOne);
    await press(tester, 'Continue to payment');
    expect(pathOf(app), '/settings/billing/return');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('You are on Pro. Thank you.'), findsOne);
    await press(tester, 'Done');
    expect(find.textContaining('Monthly. USD\u00a015.00. Renews on'), findsOne);
    expect(find.text('Billed by Test payments'), findsOne);

    await press(tester, 'See plans');
    expect(find.text('Choose Pro'), findsNothing);
    await press(tester, 'Choose Team');
    expect(find.textContaining('Today you pay USD\u00a024.00.'), findsOne);
    await press(tester, 'Change plan');
    expect(plan()['paid_plan'], 'team');

    await press(tester, 'See plans');
    await press(tester, 'Choose Pro');
    expect(find.textContaining('Until then you keep Team'), findsOne);
    await press(tester, 'Change plan');
    expect(find.textContaining('Changes to Pro on'), findsOne);
    await press(tester, 'Keep Team');
    expect(find.textContaining('Changes to Pro on'), findsNothing);
  });

  testWidgets('cancels in two steps and comes back', (tester) async {
    plan().addAll({
      'paid_plan': 'pro',
      'period': 'year',
      'channel': 'web',
      'price_minor': 14400,
      'currency': 'USD',
      'access_until': DateTime.now()
          .add(const Duration(days: 200))
          .toIso8601String(),
    });
    await open(tester);
    await press(tester, 'Cancel plan');
    expect(find.textContaining('It does not refund the time left.'), findsOne);
    await press(tester, 'Continue');
    await tester.tap(find.text('Cancel plan').last);
    await tester.pumpAndSettle();
    expect(plan()['state'], 'cancelled');
    expect(find.textContaining('It will not renew.'), findsOne);
    expect(find.text('Cancel plan'), findsNothing);
    await press(tester, 'Resume plan');
    expect(plan()['state'], 'active');

    await press(tester, 'Billing history');
    expect(find.text('No payments yet.'), findsOne);
  });

  testWidgets('a member sees no price and changes nothing', (tester) async {
    plan().addAll({
      'paid_plan': 'team',
      'period': 'month',
      'channel': 'web',
      'price_minor': 3900,
      'currency': 'USD',
      'access_until': DateTime.now()
          .add(const Duration(days: 20))
          .toIso8601String(),
    });
    rows.tables['memberships']!.single['role'] = 'member';
    await open(tester);
    expect(find.textContaining('Only the owner and admins'), findsOne);
    expect(find.textContaining('39.00'), findsNothing);
    expect(find.text('Cancel plan'), findsNothing);
    await press(tester, 'See plans');
    expect(find.textContaining('Choose'), findsNothing);
    await open(tester, path: '/settings/billing/history');
    expect(find.textContaining('can see payments'), findsOne);
  });

  testWidgets('leaving the payment page changes nothing', (tester) async {
    await open(tester, path: '/settings/billing/return?left');
    expect(find.text('No payment was taken.'), findsOne);
  });

  testWidgets('the last answer is kept for a day without a connection', (
    tester,
  ) async {
    final online = StreamController<bool>()..add(true);
    final app = await open(tester, online: online.stream);
    rows.failure = const NoConnection();
    online.add(false);
    await tester.pumpAndSettle();
    expect(find.text('Pro trial'), findsWidgets);
    expect(app.read(billingProvider).value!.plan, PlanName.pro);
    await press(tester, 'See plans');
    expect(find.textContaining('You are offline.'), findsOne);
    expect(find.textContaining('Choose'), findsNothing);
    unawaited(online.close());
  });

  group('in a phone app', () {
    testWidgets('without a store there is no price and no way to pay', (
      tester,
    ) async {
      await open(tester, onWeb: false, path: '/settings/billing/plans');
      expect(find.textContaining('USD'), findsNothing);
      expect(find.textContaining('Choose'), findsNothing);
    });

    testWidgets('the store takes the payment', (tester) async {
      final app = await open(tester, onWeb: false);
      final server = app.read(billingServerProvider)!;
      final store = SampleStore(server, PayChannel.playStore);
      expect(
        await store.buy('w', PlanName.pro, PlanPeriod.month),
        StoreAnswer.bought,
      );
      expect(plan()['channel'], 'play_store');
      await app.read(billingProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(find.text('Billed through Google Play'), findsOne);
    });
  });

  testWidgets('a plan of a store is not changed on the web', (tester) async {
    plan().addAll({
      'paid_plan': 'pro',
      'period': 'month',
      'channel': 'app_store',
      'access_until': DateTime.now()
          .add(const Duration(days: 20))
          .toIso8601String(),
    });
    await open(tester);
    expect(find.textContaining('through your the App Store'), findsNothing);
    expect(find.textContaining('This plan is billed through'), findsOne);
    expect(find.text('Cancel plan'), findsNothing);
    await tap(tester, find.text('Billing history'));
    expect(find.textContaining('Your receipts are in'), findsOne);
  });

  testWidgets('the demo shows plans and sells nothing', (tester) async {
    await openApp(
      tester,
      '/settings/billing/plans',
      demo: readDemo(),
      width: 1280,
    );
    expect(find.text('List prices in US dollars'), findsOne);
    expect(find.textContaining('Choose'), findsNothing);
  });
}
