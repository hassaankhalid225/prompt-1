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

  /// The account has two-step verification; this needs a code of the app.
  secondStepNeeded,
  recoveryRefused,

  /// Too many wrong recovery codes. Wait 15 minutes.
  recoveryClosed,

  /// The person has to prove again who they are.
  confirmAgain,
  emailTaken,
  emailSame,
}

/// The address of the phone app, where a browser hands the person back.
const appScheme = 'app.tapish';

/// A way to sign in with an account elsewhere.
enum Elsewhere { google, apple }

/// A place where the account is signed in.
class Visit {
  const Visit({
    required this.id,
    required this.agent,
    required this.at,
    required this.seen,
    required this.here,
  });

  final String id;

  /// What the browser or the app calls itself.
  final String agent;
  final DateTime at;
  final DateTime seen;
  final bool here;
}

/// How the account is protected.
class Security {
  const Security({
    required this.twoStep,
    required this.visits,
    this.since,
    this.codesSaved = false,
    this.codesLeft = 0,
    this.wasResetAt,
  });

  final bool twoStep;
  final DateTime? since;

  /// The person said that they kept the recovery codes.
  final bool codesSaved;
  final int codesLeft;

  /// When the slow way turned two-step verification off, until it is on again.
  final DateTime? wasResetAt;

  /// This device first.
  final List<Visit> visits;
}

/// What a person sees who lost the second step.
class LostAccess {
  const LostAccess({required this.email, this.resetAt});

  /// Mostly hidden.
  final String email;
  final DateTime? resetAt;
}

/// An authenticator app that is about to be added.
class NewApp {
  const NewApp({required this.id, required this.key, required this.address});

  final String id;

  /// To type by hand.
  final String key;

  /// What the QR code holds.
  final String address;
}

class AuthFailure implements Exception {
  const AuthFailure(this.problem);

  final AuthProblem problem;
}

/// Accounts and sign-in. Every call throws an [AuthFailure] when it fails, and
/// none tells whether an address has an account.
abstract interface class AuthService {
  /// The signed-in account, or null. Null too while [secondStep] is needed.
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

  /// The first step of signing in is done, and a code of the authenticator
  /// app is needed.
  bool get secondStep;

  /// Whether the signed-in account has two-step verification. Asks the
  /// server, because another device may have changed it.
  Future<bool> hasTwoStep();

  /// Finishes signing in, or proves again who is there. True when it
  /// cancelled a reset that was running.
  Future<bool> enterAppCode(String code);

  /// Uses a recovery code up. Two-step verification is off afterwards.
  Future<void> recover(String code);
  Future<LostAccess> lostAccess();
  Future<LostAccess> startReset();
  Future<LostAccess> cancelReset();

  Future<Security> security();
  Future<NewApp> startTwoStep();

  /// Turns two-step verification on and gives the recovery codes.
  Future<List<String>> finishTwoStep(NewApp app, String code);
  Future<List<String>> makeRecoveryCodes();
  Future<void> keepRecoveryCodes();
  Future<void> stopTwoStep();
  Future<void> endVisit(String id);

  /// Sends a code to the address of the account and one to the new address.
  Future<void> startEmailChange(String email);

  /// The change happens with the second of the two codes.
  Future<void> confirmEmailChange({
    required String email,
    required String oldCode,
    required String newCode,
  });

  /// The accounts elsewhere that this project accepts.
  Future<Set<Elsewhere>> providers();

  /// Leaves for the page of the provider. It comes back to `/auth/return`.
  Future<void> openProvider(Elsewhere provider);
  Future<SignedIn> returnFromProvider(String code);
}
