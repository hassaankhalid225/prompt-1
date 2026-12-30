import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';

typedef Json = Map<String, Object?>;

/// Accounts on a Supabase project.
class SupabaseAuth implements AuthService {
  SupabaseAuth(this._auth, {this.client, this.url = '', this.key = ''});

  /// Opens the project and the session kept on this device.
  static Future<SupabaseAuth> connect({
    required String url,
    required String publishableKey,
  }) async {
    final supabase = await Supabase.initialize(
      url: url,
      publishableKey: publishableKey,
      // The list of signed-in devices names it. A browser names itself.
      headers: kIsWeb
          ? null
          : {'User-Agent': 'Tapish (${defaultTargetPlatform.name})'},
      authOptions: const FlutterAuthClientOptions(
        // A browser has no safer place than its own storage.
        localStorage: kIsWeb ? null : _SecureSession(),
        // Links open the screens of this app, which ask before they sign in.
        detectSessionInUri: false,
      ),
    );
    final client = supabase.client;
    return SupabaseAuth(
      client.auth,
      client: client,
      url: url,
      key: publishableKey,
    );
  }

  final GoTrueClient _auth;

  /// For the functions of the database about this account.
  final SupabaseClient? client;
  final String url;
  final String key;

  /// Set while a reset link is used up but its new password is not kept yet.
  /// The person is not signed in before that.
  ({String token, User user})? _resetting;

  @override
  String? get sampleCode => null;

  @override
  Account? get account =>
      _resetting == null && !secondStep ? _toAccount(_auth.currentUser) : null;

  static bool _hasApp(User? user) =>
      user?.factors?.any((f) => f.status == FactorStatus.verified) ?? false;

  static Json _claims(Session? session) {
    if (session == null) return const {};
    final middle = session.accessToken.split('.')[1];
    return jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(middle))),
    ) as Json;
  }

  @override
  Future<bool> hasTwoStep() async {
    final now = _hasApp((await _call(_auth.getUser)).user);
    if (now != _hasApp(_auth.currentUser)) await _renew();
    return now;
  }

  @override
  bool get secondStep =>
      _hasApp(_auth.currentUser) &&
      _claims(_auth.currentSession)['aal'] != 'aal2';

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
    // The way back from a provider was opened in another browser, or twice.
    if (error.message.startsWith('Code verifier')) return refused;
    return switch (error.code) {
      'invalid_credentials' ||
      'email_not_confirmed' ||
      'user_not_found' => AuthProblem.wrongPassword,
      'otp_expired' ||
      'otp_disabled' ||
      'bad_code_verifier' ||
      'flow_state_not_found' ||
      'flow_state_expired' ||
      'validation_failed' => refused,
      'over_request_rate_limit' => AuthProblem.tooManyTries,
      // The same code stands for "wait a minute" and for the hourly limit.
      'over_email_send_rate_limit' =>
        error.message.contains('after')
            ? AuthProblem.waitToSend
            : AuthProblem.emailLimit,
      'weak_password' => AuthProblem.passwordShort,
      'mfa_verification_failed' ||
      'mfa_challenge_expired' => AuthProblem.codeRefused,
      'insufficient_aal' => AuthProblem.secondStepNeeded,
      'email_exists' || 'user_already_exists' => AuthProblem.emailTaken,
      'reauthentication_needed' => AuthProblem.confirmAgain,
      _ => AuthProblem.serverTrouble,
    };
  }

  /// Where a link from outside comes back to: [returnFromProvider] ends it.
  static String get _back => kIsWeb
      ? '${Uri.base.resolve('/auth/return')}'
      : '$appScheme://auth/return';

  @override
  Future<void> sendCode(String email) => _call(
    // Our own email leads to a page that asks first. The address here is for
    // the plain email of a server that cannot send ours yet.
    () => _auth.signInWithOtp(email: email, emailRedirectTo: _back),
  );

  @override
  Future<SignedIn> signInWithCode(String email, String code) async {
    final before = account == null ? null : _visit;
    final result = _signedIn(
      (await _call(
        () => _auth.verifyOTP(email: email, token: code, type: OtpType.email),
      )).user,
    );
    await _leave(before);
    return result;
  }

  String? get _visit => _claims(_auth.currentSession)['session_id'] as String?;

  /// A code for someone who is signed in starts a new session. The one before
  /// it would stay in the list of devices.
  Future<void> _leave(String? visit) async {
    if (visit == null || secondStep) return;
    try {
      await endVisit(visit);
    } on AuthFailure {
      // It ends by itself when nobody uses it.
    }
  }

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
    // The new password needs the second step, and the screen asks for it.
    if (secondStep) throw const AuthFailure(AuthProblem.secondStepNeeded);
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

  Future<Json> _ask(String name, Json params) async {
    try {
      return await callSupabase(() => client!.rpc<Json>(name, params: params));
    } on SyncFailure catch (failure) {
      throw AuthFailure(switch (failure) {
        NoConnection() => AuthProblem.noConnection,
        AccessEnded() => AuthProblem.confirmAgain,
        _ => AuthProblem.serverTrouble,
      });
    }
  }

  static DateTime? _time(Object? value) =>
      value is String ? DateTime.parse(value).toLocal() : null;

  Future<Json> _change(String action, [String? item]) =>
      _ask('change_security', {'action': action, 'item': item});

  Future<Json> _second(String action, [String? code]) =>
      _ask('second_step', {'action': action, 'code': code});

  /// Tokens carry the level and the apps of the moment they were made.
  Future<void> _renew() => _call(_auth.refreshSession);

  Future<void> _prove(String app, String code) =>
      _call(() => _auth.mfa.challengeAndVerify(factorId: app, code: code));

  @override
  Future<bool> enterAppCode(String code) async {
    final app = _auth.currentUser!.factors!.firstWhere(
      (f) => f.status == FactorStatus.verified,
    );
    try {
      await _auth.mfa.challengeAndVerify(factorId: app.id, code: code);
    } on AuthException catch (error) {
      if (error.code != 'mfa_factor_not_found') {
        throw AuthFailure(problemOf(error));
      }
      // Turned off on another device in the meantime: nothing is owed.
      await _renew();
      return false;
    }
    try {
      return (await _change('in'))['cancelled'] == true;
    } on AuthFailure {
      return false;
    }
  }

  @override
  Future<void> recover(String code) async {
    final answer = await _second('recover', code);
    if (answer['no'] case final String why) {
      throw AuthFailure(
        why == 'wait'
            ? AuthProblem.recoveryClosed
            : AuthProblem.recoveryRefused,
      );
    }
    await _renew();
  }

  static LostAccess _lost(Json answer) => LostAccess(
    email: answer['email']! as String,
    resetAt: _time(answer['reset_at']),
  );

  @override
  Future<LostAccess> lostAccess() async => _lost(await _second('state'));

  @override
  Future<LostAccess> startReset() async => _lost(await _second('reset'));

  @override
  Future<LostAccess> cancelReset() async => _lost(await _second('keep'));

  @override
  Future<Security> security() async {
    final state = await _ask('security_state', const {});
    return Security(
      twoStep: state['on']! as bool,
      since: _time(state['since']),
      codesSaved: state['saved']! as bool,
      codesLeft: state['left']! as int,
      wasResetAt: _time(state['was_reset_at']),
      visits: [
        for (final visit in (state['sessions']! as List<Object?>).cast<Json>())
          Visit(
            id: visit['id']! as String,
            agent: visit['agent']! as String,
            at: _time(visit['at'])!,
            seen: _time(visit['seen'])!,
            here: visit['here']! as bool,
          ),
      ],
    );
  }

  @override
  Future<NewApp> startTwoStep() => _call(() async {
    // What an earlier, unfinished try left behind.
    final all = (await _auth.mfa.listFactors()).all;
    for (final old in all.where((f) => f.status == FactorStatus.unverified)) {
      await _auth.mfa.unenroll(old.id);
    }
    final made = await _auth.mfa.enroll(
      issuer: 'Tapish',
      friendlyName: 'Tapish',
    );
    return NewApp(id: made.id, key: made.totp!.secret, address: made.totp!.uri);
  });

  @override
  Future<List<String>> finishTwoStep(NewApp app, String code) async {
    await _prove(app.id, code);
    return _codes(await _change('on'));
  }

  static List<String> _codes(Json answer) =>
      (answer['codes']! as List<Object?>).cast<String>();

  @override
  Future<List<String>> makeRecoveryCodes() async =>
      _codes(await _change('codes'));

  @override
  Future<void> keepRecoveryCodes() => _change('saved');

  @override
  Future<void> stopTwoStep() async {
    await _change('off');
    await _renew();
  }

  @override
  Future<void> endVisit(String id) => _change('end', id);

  @override
  Future<void> startEmailChange(String email) =>
      _call(() => _auth.updateUser(UserAttributes(email: email)));

  @override
  Future<void> confirmEmailChange({
    required String email,
    required String oldCode,
    required String newCode,
  }) async {
    final before = _visit;
    // The first right code is used up, so a second try goes on with the other.
    for (final (address, code) in [
      (_auth.currentUser!.email!, oldCode),
      (email, newCode),
    ]) {
      if (_agreed.contains(address)) continue;
      await _call(
        () => _auth.verifyOTP(
          email: address,
          token: code,
          type: OtpType.emailChange,
        ),
      );
      _agreed.add(address);
    }
    _agreed.clear();
    await _leave(before);
  }

  final _agreed = <String>{};

  @override
  Future<Set<Elsewhere>> providers() async {
    try {
      final answer = await http
          .get(Uri.parse('$url/auth/v1/settings'), headers: {'apikey': key})
          .timeout(const Duration(seconds: 10));
      final external = (jsonDecode(answer.body) as Json)['external']! as Json;
      return {
        for (final provider in Elsewhere.values)
          if (external[provider.name] == true) provider,
      };
    } on Object {
      // Without an answer the other ways to sign in are there.
      return const {};
    }
  }

  @override
  Future<void> openProvider(Elsewhere provider) async {
    await _call(
      () => _auth.signInWithOAuth(
        switch (provider) {
          Elsewhere.google => OAuthProvider.google,
          Elsewhere.apple => OAuthProvider.apple,
        },
        redirectTo: _back,
        authScreenLaunchMode: LaunchMode.externalApplication,
      ),
    );
  }

  @override
  Future<SignedIn> returnFromProvider(String code) async => _signedIn(
    (await _call(
      () => _auth.exchangeCodeForSession(code),
      refused: AuthProblem.linkRefused,
    )).session.user,
  );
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
