import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';

/// Null in a build without a server: then only the demo is there. Set in
/// main().
final authServiceProvider = Provider<AuthService?>((ref) => null);

/// The signed-in account.
class AccountNotifier extends Notifier<Account?> {
  @override
  Account? build() {
    final service = ref.watch(authServiceProvider);
    if (service == null) return null;
    final listening = service.changes.listen(
      (account) => state = account,
      // A renewal without a connection. The account stays signed in.
      onError: (_) {},
    );
    ref.onDispose(listening.cancel);
    return service.account;
  }
}

final accountProvider = NotifierProvider<AccountNotifier, Account?>(
  AccountNotifier.new,
);

/// An email with a code that is on its way.
@immutable
class SentCode {
  const SentCode({
    required this.email,
    required this.sentAt,
    required this.wantsPassword,
  });

  final String email;
  final DateTime sentAt;

  /// The person typed a password when they asked for an account.
  final bool wantsPassword;
}

/// What the person has to do after a first step worked.
enum AfterSignIn { goOn, choosePassword }

/// The steps from an email address to a signed-in account.
class SignInFlow extends Notifier<SentCode?> {
  static const _email = 'auth.sentTo';
  static const _sentAt = 'auth.sentAt';
  static const _wants = 'auth.wantsPassword';
  static const _known = 'auth.signedInBefore';

  /// Held in memory only, until the address is confirmed.
  String? _password;

  AuthService get _service => ref.read(authServiceProvider)!;

  /// Someone has signed in on this device before.
  bool get signedInBefore =>
      ref.read(preferencesProvider).getBool(_known) ?? false;

  @override
  SentCode? build() {
    final store = ref.watch(preferencesProvider);
    final email = store.getString(_email);
    final sentAt = store.getInt(_sentAt);
    if (email == null || sentAt == null) return null;
    return SentCode(
      email: email,
      sentAt: DateTime.fromMillisecondsSinceEpoch(sentAt),
      wantsPassword: store.getBool(_wants) ?? false,
    );
  }

  Future<void> sendCode(String email, {String? password}) async {
    await _service.sendCode(email);
    _password = password;
    await _keep(email, wantsPassword: password != null);
  }

  /// Sends the same email again. A password that was typed is kept.
  Future<void> sendAgain() async {
    final sent = state!;
    await _service.sendCode(sent.email);
    await _keep(sent.email, wantsPassword: sent.wantsPassword);
  }

  Future<AfterSignIn> enterCode(String code) async =>
      await _finish(await _service.signInWithCode(state!.email, code));

  Future<AfterSignIn> openLink(String token, String shownEmail) async {
    final result = await _service.signInWithLink(token);
    // The address on the screen came from the link itself. Someone could send
    // a link to their own account that names another one.
    if (result.account.email != shownEmail) {
      await _service.signOut();
      throw const AuthFailure(AuthProblem.linkRefused);
    }
    return await _finish(result);
  }

  Future<void> signInWithPassword(String email, String password) async {
    await _service.signInWithPassword(email, password);
    await _forget();
  }

  Future<void> resetPassword(String token, String password) async {
    await _service.resetPassword(token, password);
    await _forget();
  }

  Future<void> returnFromProvider(String code) async {
    await _service.returnFromProvider(code);
    await _forget();
  }

  Future<AfterSignIn> _finish(SignedIn result) async {
    final password = _password;
    final wanted =
        result.isNew &&
        (state?.wantsPassword ?? false) &&
        state?.email == result.account.email;
    await _forget();
    // An account that was there already keeps the password it has.
    if (!wanted) return AfterSignIn.goOn;
    if (password == null) return AfterSignIn.choosePassword;
    try {
      await _service.setPassword(password);
      return AfterSignIn.goOn;
    } on AuthFailure {
      // Found in a leak, or no connection. The account is ready; the person
      // picks a password on the next screen or skips it.
      return AfterSignIn.choosePassword;
    }
  }

  Future<void> _keep(String email, {required bool wantsPassword}) async {
    final store = ref.read(preferencesProvider);
    final now = DateTime.now();
    await store.setString(_email, email);
    await store.setInt(_sentAt, now.millisecondsSinceEpoch);
    await store.setBool(_wants, wantsPassword);
    state = SentCode(email: email, sentAt: now, wantsPassword: wantsPassword);
  }

  Future<void> _forget() async {
    _password = null;
    final store = ref.read(preferencesProvider);
    for (final key in [_email, _sentAt, _wants]) {
      await store.remove(key);
    }
    await store.setBool(_known, true);
    state = null;
  }

  /// A code that is still good: the person comes back to it after closing the
  /// app.
  bool get waiting =>
      state != null &&
      DateTime.now().difference(state!.sentAt) < AuthRules.codeLife;
}

final signInFlowProvider = NotifierProvider<SignInFlow, SentCode?>(
  SignInFlow.new,
);

/// How the signed-in account is protected.
final FutureProvider<Security?> securityProvider =
    FutureProvider.autoDispose<Security?>((ref) async {
      final service = ref.watch(authServiceProvider);
      if (service == null || ref.watch(accountProvider) == null) return null;
      return await service.security();
    });

/// The accounts elsewhere that people can sign in with.
final elsewhereProvider = FutureProvider<Set<Elsewhere>>(
  (ref) async => await ref.watch(authServiceProvider)?.providers() ?? const {},
);
