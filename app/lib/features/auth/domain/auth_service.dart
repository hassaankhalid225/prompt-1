import 'package:flutter/foundation.dart';

@immutable
class Account {
  const Account({required this.id, required this.email});

  final String id;
  final String email;

  @override
  bool operator ==(Object other) =>
      other is Account && other.id == id && other.email == email;

  @override
  int get hashCode => Object.hash(id, email);
}

/// The account that signed in, and whether this sign-in made it.
class SignedIn {
  const SignedIn(this.account, {required this.isNew});

  final Account account;
  final bool isNew;
}

enum AuthProblem {
  noConnection,
  serverTrouble,
  tooManyTries,

  /// An email was sent less than a minute ago.
  waitToSend,
  emailLimit,
  wrongPassword,

  /// Wrong, expired or used. The sign-in service does not say which.
  codeRefused,
  linkRefused,
  passwordShort,
  passwordLeaked,
}

class AuthFailure implements Exception {
  const AuthFailure(this.problem);

  final AuthProblem problem;
}

/// Accounts and sign-in. Every call throws an [AuthFailure] when it fails, and
/// none tells whether an address has an account.
abstract interface class AuthService {
  /// The signed-in account, or null.
  Account? get account;

  /// Each change of [account].
  Stream<Account?> get changes;

  /// The code that a build without an email service accepts. Null in a build
  /// that sends real email.
  String? get sampleCode;

  /// Sends one email with a code and a link. The account is made when the
  /// address is confirmed, if it has none.
  Future<void> sendCode(String email);
  Future<SignedIn> signInWithCode(String email, String code);
  Future<SignedIn> signInWithLink(String token);
  Future<SignedIn> signInWithPassword(String email, String password);

  Future<void> sendReset(String email);

  /// Uses a reset link up and keeps the new password. Every other session of
  /// the account ends.
  Future<SignedIn> resetPassword(String token, String password);

  /// Sets the first password of the signed-in account.
  Future<void> setPassword(String password);

  /// Ends the session on this device, or on every device.
  Future<void> signOut({bool everywhere = false});

  /// Ends every session except the one on this device.
  Future<void> signOutOthers();
}
