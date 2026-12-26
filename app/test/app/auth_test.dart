import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';

import '../helpers.dart';

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is TapishField && w.label == label),
  matching: find.byType(EditableText),
);

Finder button(String label) =>
    find.byWidgetPredicate((w) => w is TapishButton && w.label == label);

bool enabled(WidgetTester tester, String label) =>
    tester.widget<TapishButton>(button(label)).onPressed != null;

Future<void> press(WidgetTester tester, String label) async {
  await tester.ensureVisible(button(label));
  await tester.pumpAndSettle();
  await tester.tap(button(label));
  await tester.pumpAndSettle();
}

/// An account that exists before the test starts.
Future<SampleAuth> withAccount(String email, {String? password}) async {
  final auth = SampleAuth();
  await auth.sendCode(email);
  await auth.signInWithCode(email, SampleAuth.code);
  if (password != null) await auth.setPassword(password);
  await auth.signOut();
  auth.sentTokens.clear();
  return auth;
}

void main() {
  late SampleAuth auth;
  setUp(() => auth = SampleAuth());

  testWidgets('the terms are named only when they are in force', (
    tester,
  ) async {
    await openApp(tester, '/create-account', auth: auth);
    expect(button('Terms of service'), findsNothing);
    final opened = <String>[];
    await openApp(
      tester,
      '/create-account',
      auth: auth,
      legalSite: Uri.parse('https://site.example'),
      openLink: (address) async {
        opened.add('$address');
        return true;
      },
    );
    expect(find.textContaining('you agree to the terms'), findsOne);
    await press(tester, 'Terms of service');
    await press(tester, 'Privacy policy');
    expect(opened, [
      'https://site.example/terms',
      'https://site.example/privacy',
    ]);
  });

  testWidgets('a new person makes an account, signs out and in again', (
    tester,
  ) async {
    final app = await openApp(tester, '/welcome', auth: auth);
    await press(tester, 'Create free account');
    await tester.enterText(field('Email'), ' Ana@Example.com ');
    await tester.enterText(field('Password'), 'a long password');
    await press(tester, 'Create account');
    expect(pathOf(app), '/check-email');
    expect(find.textContaining('ana@example.com'), findsOne);
    // The sixth digit signs in without a button. Spaces are allowed.
    await tester.enterText(field('Code'), '246 810');
    await tester.pumpAndSettle();
    expect(pathOf(app), '/onboarding/skills');
    await press(tester, 'Skip setup');
    expect(pathOf(app), '/leads');
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('You are signed in as ana@example.com.'), findsOne);
    await press(tester, 'Sign out');
    expect(pathOf(app), '/sign-in');
    expect(find.text('You are signed out.'), findsOne);
    await tester.enterText(field('Email'), 'ana@example.com');
    await tester.enterText(field('Password'), 'a long password');
    await press(tester, 'Sign in');
    expect(pathOf(app), '/leads');
  });

  testWidgets('fields say what is wrong and take the focus', (tester) async {
    await openApp(tester, '/create-account', auth: auth);
    await press(tester, 'Create account');
    expect(find.text('Enter your email address.'), findsOne);
    expect(
      tester.widget<EditableText>(field('Email')).focusNode.hasFocus,
      isTrue,
    );
    await tester.enterText(field('Email'), 'ana@');
    await tester.enterText(field('Password'), 'short');
    await press(tester, 'Create account');
    expect(find.text('This does not look like an email address.'), findsOne);
    expect(find.text('Use at least 10 characters.'), findsOne);
    expect(auth.sentTokens, isEmpty);
  });

  testWidgets('a leaked password is asked for again, not lost', (tester) async {
    final app = await openApp(tester, '/create-account', auth: auth);
    await tester.enterText(field('Email'), 'ana@example.com');
    await tester.enterText(field('Password'), SampleAuth.leakedPassword);
    await press(tester, 'Create account');
    await tester.enterText(field('Code'), SampleAuth.code);
    await tester.pumpAndSettle();
    expect(pathOf(app), '/set-password');
    await tester.enterText(field('New password'), SampleAuth.leakedPassword);
    await press(tester, 'Save password');
    expect(find.textContaining('has appeared in a data leak'), findsOne);
    await tester.enterText(field('New password'), 'a better password');
    await press(tester, 'Save password');
    expect(pathOf(app), '/onboarding/skills');
    await auth.signOut();
    await auth.signInWithPassword('ana@example.com', 'a better password');
  });

  testWidgets('an address that has an account looks the same and keeps its '
      'password', (tester) async {
    auth = await withAccount('ana@example.com', password: 'the old password');
    final app = await openApp(tester, '/create-account', auth: auth);
    await tester.enterText(field('Email'), 'ana@example.com');
    await tester.enterText(field('Password'), 'another password');
    await press(tester, 'Create account');
    expect(pathOf(app), '/check-email');
    await tester.enterText(field('Code'), SampleAuth.code);
    await tester.pumpAndSettle();
    expect(pathOf(app), '/onboarding/skills');
    await auth.signOut();
    await auth.signInWithPassword('ana@example.com', 'the old password');
  });

  testWidgets('a wrong password and an unknown address get the same words', (
    tester,
  ) async {
    auth = await withAccount('ana@example.com', password: 'a long password');
    await openApp(tester, '/sign-in', auth: auth);
    for (final email in ['ana@example.com', 'nobody@example.com']) {
      await tester.enterText(field('Email'), email);
      await tester.enterText(field('Password'), 'something else');
      await press(tester, 'Sign in');
      expect(
        find.text(
          'The email or password is not right. Try again, or use an email '
          'link.',
        ),
        findsOne,
      );
    }
  });

  testWidgets('five wrong codes end the code', (tester) async {
    await openApp(tester, '/sign-in', auth: auth);
    await tester.enterText(field('Email'), 'ana@example.com');
    await press(tester, 'Email me a sign-in link');
    for (var i = 0; i < 5; i++) {
      await tester.enterText(field('Code'), '00000$i');
      await tester.pumpAndSettle();
      if (i < 4) {
        expect(
          find.text('That code is not right. Check it and try again.'),
          findsOne,
        );
      }
    }
    expect(find.text('Too many wrong codes. Ask for a new one.'), findsOne);
    expect(button('Continue'), findsNothing);
  });

  testWidgets('a waiting code is there again after the app was closed', (
    tester,
  ) async {
    final app = await openApp(
      tester,
      '/',
      auth: auth,
      stored: {
        'auth.sentTo': 'ana@example.com',
        'auth.sentAt': DateTime.now().millisecondsSinceEpoch - 5000,
      },
    );
    expect(pathOf(app), '/check-email');
    expect(find.textContaining('Send again in 0:5'), findsOne);
    expect(
      tester
          .widgetList<TapishButton>(find.byType(TapishButton))
          .firstWhere((b) => b.label.startsWith('Send again'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('a code older than 15 minutes leads back to signing in', (
    tester,
  ) async {
    final app = await openApp(
      tester,
      '/check-email',
      auth: auth,
      stored: {
        'auth.sentTo': 'ana@example.com',
        'auth.sentAt': DateTime.now()
            .subtract(const Duration(minutes: 16))
            .millisecondsSinceEpoch,
      },
    );
    expect(pathOf(app), '/sign-in');
  });

  testWidgets('a link asks first, works once and names its account', (
    tester,
  ) async {
    await auth.sendCode('ana@example.com');
    final token = auth.sentTokens.single;
    // The wrong name: a link to someone else's account.
    final trap = await openApp(
      tester,
      '/auth/link?token=$token&email=mia%40example.com',
      auth: auth,
    );
    expect(find.text('Sign in as mia@example.com?'), findsOne);
    expect(auth.account, isNull);
    await press(tester, 'Continue');
    expect(auth.account, isNull);
    expect(pathOf(trap), '/auth/link');
    expect(find.textContaining('This link has expired'), findsOne);
  });

  testWidgets('a good link signs in', (tester) async {
    await auth.sendCode('ana@example.com');
    final app = await openApp(
      tester,
      '/auth/link?token=${auth.sentTokens.single}&email=ana%40example.com',
      auth: auth,
    );
    await press(tester, 'Continue');
    expect(pathOf(app), '/onboarding/skills');
  });

  testWidgets('a forgotten password is set with the emailed link', (
    tester,
  ) async {
    auth = await withAccount('ana@example.com', password: 'the old password');
    final app = await openApp(tester, '/forgot-password', auth: auth);
    for (final email in ['nobody@example.com', 'ana@example.com']) {
      app.read(routerProvider).go('/forgot-password');
      await tester.pumpAndSettle();
      if (button('Back to sign in').evaluate().isNotEmpty &&
          field('Email').evaluate().isEmpty) {
        await press(tester, 'Back to sign in');
        await press(tester, 'Forgot password?');
      }
      await tester.enterText(field('Email'), email);
      await press(tester, 'Send reset email');
      expect(
        find.textContaining('If there is an account for $email'),
        findsOne,
      );
    }
    app
        .read(routerProvider)
        .go('/set-password?token=${auth.sentTokens.single}');
    await tester.pumpAndSettle();
    expect(auth.account, isNull);
    await tester.enterText(field('New password'), 'the new password');
    await press(tester, 'Save and sign in');
    expect(pathOf(app), '/onboarding/skills');
    await auth.signOut();
    await auth.signInWithPassword('ana@example.com', 'the new password');
  });

  testWidgets('an address that needs an account comes back after signing in', (
    tester,
  ) async {
    auth = await withAccount('ana@example.com', password: 'a long password');
    final app = await openApp(tester, '/onboarding/skills', auth: auth);
    expect(pathOf(app), '/sign-in');
    expect(find.text('Sign in to open that page.'), findsOne);
    await tester.enterText(field('Email'), 'ana@example.com');
    await tester.enterText(field('Password'), 'a long password');
    await press(tester, 'Sign in');
    expect(pathOf(app), '/onboarding/skills');
    // Someone who is signed in has no use for the sign-in screens.
    app.read(routerProvider).go('/create-account');
    await tester.pumpAndSettle();
    expect(pathOf(app), '/onboarding/skills');
  });

  testWidgets('offline, only the sample data can be opened', (tester) async {
    await openApp(tester, '/welcome', auth: auth, online: Stream.value(false));
    expect(
      find.text('You are offline. You can still try the sample data.'),
      findsOne,
    );
    expect(enabled(tester, 'Create free account'), isFalse);
    expect(enabled(tester, 'Try with sample data'), isTrue);
    expect(find.text('Needs a connection'), findsOne);
  });

  testWidgets('a failed call keeps what was typed', (tester) async {
    await openApp(tester, '/create-account', auth: auth);
    await tester.enterText(field('Email'), 'ana@example.com');
    await tester.enterText(field('Password'), 'a long password');
    auth.failNext = AuthProblem.noConnection;
    await press(tester, 'Create account');
    expect(find.textContaining('We could not reach Tapish.'), findsOne);
    expect(find.text('ana@example.com'), findsOne);
    await press(tester, 'Create account');
    expect(find.text('Check your email'), findsOne);
  });

  testWidgets('a build without a server has no sign-in screens', (
    tester,
  ) async {
    for (final path in ['/sign-in', '/create-account', '/onboarding/skills']) {
      final app = await openApp(tester, path);
      expect(pathOf(app), '/welcome');
      expect(find.textContaining('sample data only'), findsOne);
      expect(button('Create free account'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('every sign-in screen fits every width and text size', (
    tester,
  ) async {
    const token = 'token=x&email=a-rather-long-name%40a-long-company.example';
    for (final path in [
      '/welcome', '/create-account', '/sign-in', '/forgot-password', //
      '/set-password?token=x', '/auth/link?$token', '/check-email',
    ]) {
      for (final (width, scale) in [
        (320.0, 2.0),
        (390.0, 1.0),
        (1440.0, 1.3),
      ]) {
        await openApp(
          tester,
          path,
          auth: SampleAuth(),
          width: width,
          textScale: scale,
          stored: {
            'auth.sentTo': 'a-rather-long-name@a-long-company.example',
            'auth.sentAt': DateTime.now().millisecondsSinceEpoch,
          },
        );
        expect(tester.takeException(), isNull, reason: '$path $width');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  test('only an address inside the app is kept', () {
    expect(AuthRules.safeNext('/leads/1?tab=notes'), '/leads/1?tab=notes');
    for (final bad in [
      null, '', 'leads', '//evil.example', r'/\evil.example', //
      'https://evil.example', '/a\nb', 'javascript:alert(1)',
    ]) {
      expect(AuthRules.safeNext(bad), isNull, reason: '$bad');
    }
  });
}
