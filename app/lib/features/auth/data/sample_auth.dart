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

  @override
  Account? account;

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
    final known = _accounts[email];
    final held =
        known ??
        (account: Account(id: const Uuid().v4(), email: email), password: null);
    _accounts[email] = held;
    _set(held.account);
    return SignedIn(held.account, isNew: known == null);
  }

  void _set(Account? next) {
    account = next;
    _changes.add(next);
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
    _links.remove(token);
    final result = _enter(link!.email);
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
  Future<void> signOutOthers() async => _call();

  @override
  Future<void> signOut({bool everywhere = false}) async => _set(null);
}
