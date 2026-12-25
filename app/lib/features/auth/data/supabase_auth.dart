import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';

/// Accounts on a Supabase project.
class SupabaseAuth implements AuthService {
  SupabaseAuth(this._auth);

  /// Opens the project and the session kept on this device.
  static Future<SupabaseAuth> connect({
    required String url,
    required String publishableKey,
  }) async {
    final supabase = await Supabase.initialize(
      url: url,
      publishableKey: publishableKey,
      authOptions: const FlutterAuthClientOptions(
        // A browser has no safer place than its own storage.
        localStorage: kIsWeb ? null : _SecureSession(),
        // Links open the screens of this app, which ask before they sign in.
        detectSessionInUri: false,
      ),
    );
    return SupabaseAuth(supabase.client.auth);
  }

  final GoTrueClient _auth;

  /// Set while a reset link is used up but its new password is not kept yet.
  /// The person is not signed in before that.
  ({String token, User user})? _resetting;

  @override
  String? get sampleCode => null;

  @override
  Account? get account =>
      _resetting == null ? _toAccount(_auth.currentUser) : null;

  @override
  Stream<Account?> get changes =>
      _auth.onAuthStateChange.map((_) => account).distinct();

  static Account? _toAccount(User? user) {
    final email = user?.email;
    return user == null || email == null
        ? null
        : Account(id: user.id, email: email);
  }

  SignedIn _signedIn(User? user) {
    final account = _toAccount(user);
    if (user == null || account == null) {
      throw const AuthFailure(AuthProblem.serverTrouble);
    }
    // Both times are the server's. They are the same moment only at the
    // sign-in that confirmed the address, which is the first one.
    final confirmed = DateTime.tryParse(user.emailConfirmedAt ?? '');
    final signedIn = DateTime.tryParse(user.lastSignInAt ?? '');
    final isNew =
        confirmed != null &&
        signedIn != null &&
        signedIn.difference(confirmed).abs() < const Duration(seconds: 5);
    return SignedIn(account, isNew: isNew);
  }

  /// Runs a call and turns the library's errors into ours. [refused] is what
  /// a wrong or expired code means for this call.
  Future<T> _call<T>(
    Future<T> Function() call, {
    AuthProblem refused = AuthProblem.codeRefused,
  }) async {
    try {
      return await call();
    } on AuthException catch (error) {
      throw AuthFailure(problemOf(error, refused: refused));
    }
  }

  @visibleForTesting
  static AuthProblem problemOf(
    AuthException error, {
    AuthProblem refused = AuthProblem.codeRefused,
  }) {
    if (error is AuthWeakPasswordException) {
      return error.reasons.contains('pwned')
          ? AuthProblem.passwordLeaked
          : AuthProblem.passwordShort;
    }
    if (error is AuthRetryableFetchException) {
      return error.statusCode == null
          ? AuthProblem.noConnection
          : AuthProblem.serverTrouble;
    }
    return switch (error.code) {
      'invalid_credentials' ||
      'email_not_confirmed' ||
      'user_not_found' => AuthProblem.wrongPassword,
      'otp_expired' || 'otp_disabled' || 'validation_failed' => refused,
      'over_request_rate_limit' => AuthProblem.tooManyTries,
      // The same code stands for "wait a minute" and for the hourly limit.
      'over_email_send_rate_limit' =>
        error.message.contains('after')
            ? AuthProblem.waitToSend
            : AuthProblem.emailLimit,
      'weak_password' => AuthProblem.passwordShort,
      _ => AuthProblem.serverTrouble,
    };
  }

  @override
  Future<void> sendCode(String email) =>
      _call(() => _auth.signInWithOtp(email: email));

  @override
  Future<SignedIn> signInWithCode(String email, String code) async => _signedIn(
    (await _call(
      () => _auth.verifyOTP(email: email, token: code, type: OtpType.email),
    )).user,
  );

  @override
  Future<SignedIn> signInWithLink(String token) async => _signedIn(
    (await _call(
      () => _auth.verifyOTP(tokenHash: token, type: OtpType.email),
      refused: AuthProblem.linkRefused,
    )).user,
  );

  @override
  Future<SignedIn> signInWithPassword(String email, String password) async =>
      _signedIn(
        (await _call(
          () => _auth.signInWithPassword(email: email, password: password),
        )).user,
      );

  @override
  Future<void> sendReset(String email) =>
      _call(() => _auth.resetPasswordForEmail(email));

  @override
  Future<SignedIn> resetPassword(String token, String password) async {
    // The link works once. When the password is refused, the next try goes on
    // with the session that the link opened.
    if (_resetting?.token != token) {
      _resetting = (token: token, user: _placeholder);
      try {
        final user = (await _call(
          () => _auth.verifyOTP(tokenHash: token, type: OtpType.recovery),
          refused: AuthProblem.linkRefused,
        )).user;
        _resetting = (token: token, user: user!);
      } on AuthFailure {
        _resetting = null;
        rethrow;
      }
    }
    await setPassword(password);
    await _call(() => _auth.signOut(scope: SignOutScope.others));
    final user = _resetting!.user;
    _resetting = null;
    // Tells the listeners of [changes] that the person is signed in now.
    await _call(_auth.refreshSession);
    return SignedIn(_toAccount(user)!, isNew: false);
  }

  static const _placeholder = User(
    id: '',
    appMetadata: {},
    userMetadata: {},
    aud: '',
    createdAt: '',
  );

  @override
  Future<void> setPassword(String password) async {
    try {
      await _auth.updateUser(UserAttributes(password: password));
    } on AuthException catch (error) {
      // The old password again. Tapish does not ask for a different one.
      if (error.code == 'same_password') return;
      throw AuthFailure(problemOf(error));
    }
  }

  @override
  Future<void> signOutOthers() =>
      _call(() => _auth.signOut(scope: SignOutScope.others));

  @override
  Future<void> signOut({bool everywhere = false}) async {
    _resetting = null;
    try {
      await _auth.signOut(
        scope: everywhere ? SignOutScope.global : SignOutScope.local,
      );
    } on AuthException {
      // The session on this device is gone even when the server cannot be
      // reached.
    }
  }
}

/// Keeps the session in the phone's own safe: Keystore or Keychain.
class _SecureSession extends LocalStorage {
  const _SecureSession();

  static const _key = 'tapish.session';
  static const _store = FlutterSecureStorage();

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() => _store.read(key: _key);

  @override
  Future<bool> hasAccessToken() => _store.containsKey(key: _key);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _store.write(key: _key, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _store.delete(key: _key);
}
