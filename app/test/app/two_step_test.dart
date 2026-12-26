import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/settings/presentation/two_step_setup.dart';

import '../helpers.dart';
import 'onboarding_test.dart' show field, press, type;

const _ana = 'ana@example.com';

/// Signed in, with a password.
Future<SampleAuth> _inside() async {
  final auth = SampleAuth();
  await auth.sendCode(_ana);
  await auth.signInWithCode(_ana, SampleAuth.code);
  await auth.setPassword('a long password');
  return auth;
}

/// Signed out, with two-step verification. Gives the recovery codes too.
Future<(SampleAuth, List<String>)> _protected() async {
  final auth = await _inside();
  final codes = await auth.finishTwoStep(
    await auth.startTwoStep(),
    SampleAuth.code,
  );
  await auth.keepRecoveryCodes();
  await auth.signOut();
  return (auth, codes);
}

Future<void> _firstStep(WidgetTester tester) async {
  await tester.enterText(field('Email'), _ana);
  await tester.enterText(field('Password'), 'a long password');
  await press(tester, 'Sign in');
}

void main() {
  testWidgets('an app is added, its codes are kept, and it is asked for', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    final auth = await _inside();
    final app = await openApp(tester, '/settings/security', auth: auth);
    expect(find.text('This device'), findsOne);
    expect(find.text('Tapish on Android'), findsOne);
    await press(tester, 'Turn on');
    await type(tester, 'Code', SampleAuth.code);
    await press(tester, 'Continue');
    expect(pathOf(app), '/settings/security/two-step');
    await press(tester, 'Next');
    expect(find.byType(QrPicture), findsOne);
    expect(find.textContaining('JBSW Y3DP'), findsOne);
    await type(tester, '6-digit code from the app', '111111');
    await press(tester, 'Turn on');
    expect(find.textContaining('use the newest one'), findsOne);
    await type(tester, '6-digit code from the app', SampleAuth.code);
    await press(tester, 'Turn on');
    await press(tester, 'Copy all');
    expect(copied!.split('\n'), hasLength(10));
    // Not before the person said that the codes are kept.
    expect(await auth.hasTwoStep(), isTrue);
    await press(tester, 'Done');
    expect(pathOf(app), '/settings/security/two-step');
    await tester.tap(find.text('I have saved these codes'));
    await tester.pumpAndSettle();
    await press(tester, 'Done');
    expect(pathOf(app), '/settings/security');
    expect(find.textContaining('10 recovery codes left'), findsOne);
    expect(find.text('Tapish on Android'), findsNothing);

    // Turning it off needs the app, not an email.
    await press(tester, 'Turn off');
    await tester.tap(find.text('Turn off').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('from your authenticator app'), findsOne);
    await type(tester, 'Code', SampleAuth.code);
    await press(tester, 'Continue');
    expect(await auth.hasTwoStep(), isFalse);
  });

  testWidgets('without the second step no screen of the account opens', (
    tester,
  ) async {
    final (auth, _) = await _protected();
    final app = await openApp(tester, '/leads', auth: auth);
    await _firstStep(tester);
    expect(pathOf(app), '/two-step');
    expect(auth.account, isNull);
    for (final path in ['/leads', '/settings', '/', '/sign-in']) {
      app.read(routerProvider).go(path);
      await tester.pumpAndSettle();
      expect(pathOf(app), '/two-step', reason: path);
    }
    for (var i = 0; i < 5; i++) {
      await type(tester, 'Code', '000000');
      await press(tester, 'Continue');
    }
    expect(
      find.text('Too many tries. Wait 5 minutes and try again.'),
      findsOne,
    );
    await tester.pump(AuthRules.closed);
    await tester.pumpAndSettle();
    await type(tester, 'Code', SampleAuth.code);
    await press(tester, 'Continue');
    expect(auth.account?.email, _ana);
    expect(pathOf(app), isNot('/two-step'));
  });

  testWidgets('a recovery code lets in and turns the second step off', (
    tester,
  ) async {
    final (auth, codes) = await _protected();
    final app = await openApp(tester, '/sign-in', auth: auth);
    await _firstStep(tester);
    await press(tester, 'Use a recovery code');
    await type(tester, 'Recovery code', 'AAAAA-BBBBB');
    await press(tester, 'Continue');
    expect(find.textContaining('or it was already used'), findsOne);
    await type(tester, 'Recovery code', codes.first.toLowerCase());
    await press(tester, 'Continue');
    expect(pathOf(app), '/settings/security');
    expect(find.textContaining('You used a recovery code'), findsOne);
    expect(await auth.hasTwoStep(), isFalse);
  });

  testWidgets('without codes there is the slow way, which can be cancelled', (
    tester,
  ) async {
    final (auth, _) = await _protected();
    await openApp(tester, '/sign-in', auth: auth);
    await _firstStep(tester);
    await press(tester, 'Use a recovery code');
    await press(tester, 'I do not have my codes');
    expect(find.textContaining('a•••@example.com'), findsOne);
    await press(tester, 'Start the 72-hour reset');
    expect(find.textContaining('will be turned off on'), findsOne);
    await press(tester, 'Back');
    await press(tester, 'Back');
    await type(tester, 'Code', SampleAuth.code);
    await press(tester, 'Continue');
    expect(find.textContaining('The reset was cancelled'), findsOne);
  });

  testWidgets('a reset link asks for the second step too', (tester) async {
    final (auth, _) = await _protected();
    await auth.sendReset(_ana);
    await openApp(
      tester,
      '/set-password?token=${auth.sentTokens.last}',
      auth: auth,
    );
    await type(tester, 'New password', 'another long one');
    await press(tester, 'Save and sign in');
    expect(find.textContaining('has two-step verification'), findsOne);
    await type(tester, '6-digit code from the app', SampleAuth.code);
    await press(tester, 'Save and sign in');
    expect(auth.account?.email, _ana);
    await auth.signOut();
    await auth.signInWithPassword(_ana, 'another long one');
  });

  testWidgets('one device is signed out, the others stay', (tester) async {
    final auth = await _inside();
    await openApp(tester, '/settings/security', auth: auth);
    await press(tester, 'Sign out');
    expect(find.text('Tapish on Android'), findsNothing);
    expect(find.text('Chrome on Windows'), findsOne);
    expect(auth.account, isNotNull);
  });

  testWidgets('the email changes with a code from both addresses', (
    tester,
  ) async {
    final auth = await _inside();
    final app = await openApp(tester, '/settings/account', auth: auth);
    await press(tester, 'Change email');
    await type(tester, 'New email', _ana);
    await press(tester, 'Send the codes');
    expect(find.text('That is already your email.'), findsOne);
    await type(tester, 'New email', 'ana@studio.example');
    await press(tester, 'Send the codes');
    await type(tester, 'Code', SampleAuth.code);
    await press(tester, 'Continue');
    await type(tester, 'Code sent to $_ana', SampleAuth.code);
    await type(tester, 'Code sent to ana@studio.example', '000000');
    await press(tester, 'Change email');
    expect(find.textContaining('One of the codes is not right'), findsOne);
    expect(auth.account?.email, _ana);
    await type(tester, 'Code sent to ana@studio.example', SampleAuth.code);
    await press(tester, 'Change email');
    expect(pathOf(app), '/settings/account');
    expect(find.text('ana@studio.example'), findsWidgets);
  });

  testWidgets('Google and Apple are offered only where they work', (
    tester,
  ) async {
    final auth = SampleAuth();
    await openApp(tester, '/sign-in', auth: auth);
    expect(find.text('Continue with Google'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    final other = SampleAuth()..offered = {Elsewhere.google};
    final app = await openApp(tester, '/sign-in', auth: other);
    expect(find.text('Continue with Google'), findsOne);
    expect(find.text('Continue with Apple'), findsNothing);
    // A phone gets the person back with the address of the app.
    app.read(routerProvider).go('app.tapish://auth/return?code=$_ana');
    await tester.pumpAndSettle();
    expect(other.account?.email, _ana);
    await other.signOut();
    app.read(routerProvider).go('/auth/return?error=access_denied');
    await tester.pumpAndSettle();
    expect(find.text('Signing in did not finish. Try again.'), findsOne);
  });

  testWidgets('the screens fit every width and text size', (tester) async {
    for (final (width, scale) in [(320.0, 2.0), (390.0, 1.0), (1440.0, 1.3)]) {
      for (final path in ['/two-step', '/two-step/recovery']) {
        final (auth, _) = await _protected();
        await auth.signInWithPassword(_ana, 'a long password');
        await openApp(tester, path, auth: auth, width: width, textScale: scale);
        expect(tester.takeException(), isNull, reason: '$path $width');
        await tester.pumpWidget(const SizedBox());
      }
      for (final path in [
        '/settings/security', '/settings/account/email', //
        '/settings/security/two-step',
      ]) {
        await openApp(
          tester,
          path,
          auth: await _inside(),
          width: width,
          textScale: scale,
        );
        if (path.endsWith('two-step')) await press(tester, 'Next');
        expect(tester.takeException(), isNull, reason: '$path $width');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  test('devices are named by what they call themselves', () {
    const chrome =
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36';
    expect(AuthRules.device(chrome), ('Chrome', 'Windows'));
    expect(AuthRules.device('$chrome Edg/143.0'), ('Edge', 'Windows'));
    expect(
      AuthRules.device(
        'Mozilla/5.0 (iPhone; CPU iPhone OS 19_0 like Mac OS X) '
        'AppleWebKit/605.1.15 Version/19.0 Mobile/15E148 Safari/604.1',
      ),
      ('Safari', 'iPhone'),
    );
    expect(AuthRules.device('Tapish (iOS)'), ('Tapish', 'iPhone'));
    expect(AuthRules.device('curl/8.5'), isNull);
    expect(AuthRules.inGroups('ABCDEFGHIJ'), 'ABCD EFGH IJ');
  });
}
