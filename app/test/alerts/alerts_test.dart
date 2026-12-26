import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/platform/push_state.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/features/alerts/data/memory_alerts.dart';
import 'package:tapish/features/alerts/domain/alerts.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/sync/presentation/sign_out.dart';

import '../app/onboarding_test.dart' show press, tap;
import '../helpers.dart';

/// A device that says yes, or no.
class FakePush implements DevicePush {
  FakePush({this.allows = true});

  final bool allows;
  bool on = false;
  final pressed = StreamController<String>.broadcast();

  @override
  Future<PushState> state() async => on
      ? PushState.on
      : allows
      ? PushState.off
      : PushState.blocked;
  @override
  Future<String?> address() async => on ? 'https://push.example/1' : null;
  @override
  Future<PushTicket?> turnOn(String? key) async {
    if (!allows) return null;
    on = true;
    return const PushTicket(
      kind: 'phone',
      address: 'https://push.example/1',
      name: 'Android phone',
    );
  }

  @override
  Future<void> turnOff() async => on = false;
  @override
  Stream<String> get opened => pressed.stream;
}

void main() {
  group('choices', () {
    test('without a choice the starting settings count', () {
      final choices = AlertChoices.of(null);
      expect(choices.on(AlertWay.push, AlertKind.hot), isTrue);
      expect(choices.on(AlertWay.email, AlertKind.hot), isFalse);
      expect(choices.on(AlertWay.chat, AlertKind.connection), isFalse);
      expect(choices.quiet, isFalse);
      expect((choices.quietFrom, choices.quietTo), (22 * 60, 7 * 60));
      expect(choices.quietDays, [1, 2, 3, 4, 5, 6, 7]);
      expect((choices.digest, choices.weekly), (true, true));
      expect(choices.digestAt, 8 * 60);
    });

    test('a choice is kept beside the others, in the words of the server', () {
      final choices = AlertChoices.of(null)
          .set(AlertWay.email, AlertKind.hot, on: true)
          .set(AlertWay.email, AlertKind.paid, on: false)
          .setQuiet(on: true, from: 21 * 60 + 5)
          .setQuiet(still: ['hot'])
          .setDigest(at: 9 * 60, weekdays: true)
          .setWeekly(on: false);
      expect(choices.json, {
        'email': {'hot': true, 'paid': false},
        'quiet': {
          'on': true,
          'from': '21:05',
          'still': ['hot'],
        },
        'digest': {'at': '09:00', 'weekdays': true},
        'weekly': false,
      });
      expect(choices.quietFrom, 21 * 60 + 5);
    });
  });

  group('the settings', () {
    late SampleAuth auth;
    late MemoryRows rows;
    late MemoryAlerts alerts;

    setUp(() async {
      auth = SampleAuth();
      rows = MemoryRows(() => auth.account?.id);
      alerts = MemoryAlerts(
        services: const AlertServices(
          pushKey: 'key',
          phone: true,
          slack: 'number',
          telegram: 'tapish_bot',
        ),
      );
      await auth.sendCode('ana@example.com');
      await auth.signInWithCode('ana@example.com', SampleAuth.code);
      await rows.createWorkspace(id: 'w', name: 'Northlight', timeZone: 'UTC');
      rows.tables['onboarding']!.single['finished_at'] = '2027-01-01T00:00:00Z';
      rows.tables['accounts']!.single['name'] = 'Ana Reyes';
    });

    Future<ProviderContainer> open(
      WidgetTester tester, {
      DevicePush push = const NoPush(),
      String path = Routes.alerts,
      Future<bool> Function(Uri)? openLink,
    }) => openApp(
      tester,
      path,
      auth: auth,
      rows: rows,
      records: MemoryBackend(),
      alerts: alerts,
      push: push,
      openLink: openLink,
      height: 6000,
    );

    Object? stored() => rows.tables['accounts']!.single['alerts'];

    Finder chip(String spoken) =>
        find.byWidgetPredicate((w) => w is PickChip && w.spoken == spoken);

    testWidgets('a kind is switched for one channel, and reset undoes', (
      tester,
    ) async {
      await open(tester);
      // This device cannot show push, so it is not offered.
      expect(chip('Hot leads: Push'), findsNothing);
      await tap(tester, chip('Hot leads: Email'));
      expect(stored(), {
        'email': {'hot': true},
      });
      expect(tester.widget<PickChip>(chip('Hot leads: Email')).selected, true);
      await press(tester, 'Reset to the starting settings');
      expect(stored(), isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(stored(), {
        'email': {'hot': true},
      });
    });

    testWidgets('quiet hours open their choices', (tester) async {
      await open(tester);
      expect(find.text('Still tell me about'), findsNothing);
      await tap(tester, find.text('Keep quiet hours'));
      await tap(tester, chip('Sunday'));
      expect(stored(), {
        'quiet': {
          'on': true,
          'days': [1, 2, 3, 4, 5, 6],
        },
      });
    });

    testWidgets('push says why first, and signing out ends it', (tester) async {
      final push = FakePush();
      final app = await open(tester, push: push);
      await press(tester, 'Turn on for this device');
      expect(find.textContaining('never show client names'), findsOneWidget);
      await press(tester, 'Turn on');
      expect(alerts.devices.single['kind'], 'phone');
      expect(find.text('On for this device'), findsOneWidget);
      await tap(tester, find.text('Show client names and amounts').first);
      expect(alerts.devices.single['details'], isTrue);

      push.pressed.add(Routes.calendar);
      await tester.pumpAndSettle();
      expect(app.read(routerProvider).state.uri.path, Routes.calendar);

      await clearAndSignOut(app);
      await tester.pumpAndSettle();
      expect(alerts.devices, isEmpty);
      expect(push.on, isFalse);
    });

    testWidgets('a blocked device says where to allow it', (tester) async {
      await open(tester, push: FakePush(allows: false));
      expect(find.textContaining('Blocked in your'), findsOneWidget);
      expect(find.text('Turn on for this device'), findsNothing);
    });

    testWidgets('Telegram is connected by pressing Start there', (
      tester,
    ) async {
      Uri? went;
      await open(
        tester,
        openLink: (address) async {
          went = address;
          return true;
        },
      );
      await press(tester, 'Connect Telegram');
      await press(tester, 'Open Telegram');
      expect('$went', 'https://t.me/tapish_bot?start=${alerts.given}');
      alerts.pressStart('Ana');
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Connected. Alerts will go to Ana.'), findsOneWidget);
      await press(tester, 'Disconnect');
      expect(alerts.chats, isEmpty);
    });

    testWidgets('Slack comes back with a code that works once', (tester) async {
      final secret = await alerts.code('w', 'slack');
      await open(tester, path: '${Routes.slackBack}?code=c&state=$secret');
      expect(find.text('Alerts go to #leads'), findsOneWidget);
    });

    testWidgets('an old code from Slack says so', (tester) async {
      await open(tester, path: '${Routes.slackBack}?code=c&state=other');
      expect(find.text('That code has expired. Start again.'), findsOneWidget);
      expect(alerts.chats, isEmpty);
    });

    testWidgets('a test is sent', (tester) async {
      await open(tester);
      await press(tester, 'Send a test notification');
      expect(alerts.tests, 1);
    });
  });
}
