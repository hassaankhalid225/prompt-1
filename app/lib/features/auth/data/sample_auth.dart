import 'dart:async';

import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:uuid/uuid.dart';

/// Sign-in without a server, for tests and for building the app without keys.
/// Accounts live in memory and are gone when the app closes.
class SampleAuth implements AuthService {
  SampleAuth({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const code = '246810';

  /// A password that this service treats as found in a data leak.
  static const leakedPassword = 'password123';

  final DateTime Function() _now;
  final _changes = StreamController<Account?>.broadcast();
  final Map<String, ({Account account, String? password})> _accounts = {};
  final Map<String, DateTime> _codes = {};
  final Map<String, ({String email, DateTime sentAt})> _links = {};

  /// Set by a test to make the next call fail.
  AuthProblem? failNext;

  /// The tokens of the emails that would have been sent, newest last.
  final List<String> sentTokens = [];

  /// The account that passed the first step.
  Account? _inside;
  bool _owes = false;

  /// Accounts with two-step verification, and their unused recovery codes.
  final Map<String, Set<String>> _twoStep = {};
  final Map<String, bool> _kept = {};
  final Map<String, DateTime> _resets = {};
  int _wrongCodes = 0;
  String? _newEmail;

  /// The accounts elsewhere that a test offers.
  Set<Elsewhere> offered = {};

  List<Visit> _visits = [];

  @override
  Account? get account => _owes ? null : _inside;

  /// For the demo, where someone is inside from the start.
  set account(Account? account) => _inside = account;

  @override
  bool get secondStep => _owes;

  @override
  Future<bool> hasTwoStep() async {
    _call();
    return _twoStep.containsKey(_inside?.email);
  }

  @override
  Stream<Account?> get changes => _changes.stream;

  @override
  String get sampleCode => code;

  void _call() {
    final problem = failNext;
    failNext = null;
    if (problem != null) throw AuthFailure(problem);
  }

  bool _fresh(DateTime? sentAt) =>
      sentAt != null && _now().difference(sentAt) < AuthRules.codeLife;

  String _link(String email) {
    final token = const Uuid().v4();
    _links[token] = (email: email, sentAt: _now());
    sentTokens.add(token);
    return token;
  }

  SignedIn _enter(String email) {
    // A code for someone who is inside proves again who they are.
    final again = account?.email == email;
    final known = _accounts[email];
    final held =
        known ??
        (account: Account(id: const Uuid().v4(), email: email), password: null);
    _accounts[email] = held;
    _owes = _twoStep.containsKey(email) && !again;
    if (!again) {
      _visits = [
        _visit('this', 'Mozilla/5.0 (Windows NT 10.0) Chrome/140.0', 0),
        _visit('phone', 'Tapish (android)', 2),
      ];
    }
    _set(held.account);
    return SignedIn(held.account, isNew: known == null);
  }

  Visit _visit(String id, String agent, int days) => Visit(
    id: id,
    agent: agent,
    at: _now().subtract(Duration(days: days * 3)),
    seen: _now().subtract(Duration(days: days)),
    here: days == 0,
  );

  void _set(Account? next) {
    _inside = next;
    if (next == null) _owes = false;
    _changes.add(account);
  }

  void _check(String password) {
    if (password.length < AuthRules.passwordMin) {
      throw const AuthFailure(AuthProblem.passwordShort);
    }
    if (password == leakedPassword) {
      throw const AuthFailure(AuthProblem.passwordLeaked);
    }
  }

  @override
  Future<void> sendCode(String email) async {
    _call();
    _codes[email] = _now();
    _link(email);
  }

  @override
  Future<SignedIn> signInWithCode(String email, String code) async {
    _call();
    if (code != sampleCode || !_fresh(_codes[email])) {
      throw const AuthFailure(AuthProblem.codeRefused);
    }
    _codes.remove(email);
    return _enter(email);
  }

  @override
  Future<SignedIn> signInWithLink(String token) async {
    _call();
    final link = _links.remove(token);
    if (!_fresh(link?.sentAt)) {
      throw const AuthFailure(AuthProblem.linkRefused);
    }
    _codes.remove(link!.email);
    return _enter(link.email);
  }

  @override
  Future<SignedIn> signInWithPassword(String email, String password) async {
    _call();
    final held = _accounts[email];
    if (held == null || held.password == null || held.password != password) {
      throw const AuthFailure(AuthProblem.wrongPassword);
    }
    return _enter(email);
  }

  @override
  Future<void> sendReset(String email) async {
    _call();
    if (_accounts.containsKey(email)) _link(email);
  }

  @override
  Future<SignedIn> resetPassword(String token, String password) async {
    _call();
    final link = _links[token];
    if (!_fresh(link?.sentAt)) {
      throw const AuthFailure(AuthProblem.linkRefused);
    }
    _check(password);
    final result = _enter(link!.email);
    if (_owes) throw const AuthFailure(AuthProblem.secondStepNeeded);
    _links.remove(token);
    await setPassword(password);
    return result;
  }

  @override
  Future<void> setPassword(String password) async {
    _call();
    _check(password);
    final me = account!;
    _accounts[me.email] = (account: me, password: password);
  }

  @override
  Future<void> signOutOthers() async {
    _call();
    _visits.removeWhere((v) => !v.here);
  }

  @override
  Future<void> signOut({bool everywhere = false}) async => _set(null);

  void _app(String code) {
    _call();
    if (code != sampleCode) throw const AuthFailure(AuthProblem.codeRefused);
  }

  @override
  Future<bool> enterAppCode(String code) async {
    _app(code);
    _owes = false;
    _set(_inside);
    return _resets.remove(_inside!.email) != null;
  }

  @override
  Future<void> recover(String code) async {
    _call();
    final email = _inside!.email;
    final clean = code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    if (_wrongCodes >= AuthRules.wrongCodes) {
      throw const AuthFailure(AuthProblem.recoveryClosed);
    }
    if (!_twoStep[email]!.contains(clean)) {
      _wrongCodes++;
      throw const AuthFailure(AuthProblem.recoveryRefused);
    }
    _wrongCodes = 0;
    _stop(email);
    _set(_inside);
  }

  void _stop(String email) {
    _twoStep.remove(email);
    _kept.remove(email);
    _resets.remove(email);
    _owes = false;
  }

  @override
  Future<LostAccess> lostAccess() async {
    _call();
    final email = _inside!.email;
    return LostAccess(
      email: '${email[0]}•••${email.substring(email.indexOf('@'))}',
      resetAt: _resets[email],
    );
  }

  @override
  Future<LostAccess> startReset() {
    _resets[_inside!.email] = _now().add(const Duration(hours: 72));
    return lostAccess();
  }

  @override
  Future<LostAccess> cancelReset() {
    _resets.remove(_inside!.email);
    return lostAccess();
  }

  @override
  Future<Security> security() async {
    _call();
    final email = account!.email;
    return Security(
      twoStep: _twoStep.containsKey(email),
      codesSaved: _kept[email] ?? false,
      codesLeft: _twoStep[email]?.length ?? 0,
      visits: [..._visits],
    );
  }

  @override
  Future<NewApp> startTwoStep() async {
    _call();
    const key = 'JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP';
    return NewApp(
      id: 'app',
      key: key,
      address:
          'otpauth://totp/Tapish:${account!.email}?secret=$key&issuer=Tapish',
    );
  }

  @override
  Future<List<String>> finishTwoStep(NewApp app, String code) async {
    _app(code);
    _visits.removeWhere((v) => !v.here);
    return await makeRecoveryCodes();
  }

  @override
  Future<List<String>> makeRecoveryCodes() async {
    _call();
    final codes = [
      for (var i = 0; i < 10; i++)
        const Uuid().v4().replaceAll('-', '').substring(0, 10).toUpperCase(),
    ];
    _twoStep[account!.email] = codes.toSet();
    _kept[account!.email] = false;
    return [for (final c in codes) '${c.substring(0, 5)}-${c.substring(5)}'];
  }

  @override
  Future<void> keepRecoveryCodes() async => _kept[account!.email] = true;

  @override
  Future<void> stopTwoStep() async {
    _call();
    _stop(account!.email);
  }

  @override
  Future<void> endVisit(String id) async {
    _call();
    _visits.removeWhere((v) => v.id == id);
  }

  @override
  Future<void> startEmailChange(String email) async {
    _call();
    if (_accounts.containsKey(email)) {
      throw const AuthFailure(AuthProblem.emailTaken);
    }
    _newEmail = email;
  }

  @override
  Future<void> confirmEmailChange({
    required String email,
    required String oldCode,
    required String newCode,
  }) async {
    _app(oldCode);
    _app(newCode);
    if (_newEmail != email) throw const AuthFailure(AuthProblem.codeRefused);
    final held = _accounts.remove(account!.email)!;
    final moved = Account(id: held.account.id, email: email);
    _accounts[email] = (account: moved, password: held.password);
    _set(moved);
  }

  @override
  Future<Set<Elsewhere>> providers() async => offered;

  /// A test goes on with [returnFromProvider].
  @override
  Future<void> openProvider(Elsewhere provider) async => _call();

  @override
  Future<SignedIn> returnFromProvider(String code) async {
    _call();
    return _enter(code);
  }
}
