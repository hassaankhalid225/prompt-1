import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// An account whose data is still on this device although it is signed out
/// here: its sign-in ran out, or was ended from elsewhere.
@immutable
class LeftBehind {
  const LeftBehind({
    required this.accountId,
    this.email,
    this.changes = 0,
    this.at,
  });

  final String accountId;

  /// Known only while [changes] is above zero.
  final String? email;

  /// How many changes were never sent.
  final int changes;

  /// When the account was last seen here.
  final DateTime? at;

  /// How long unsent changes wait for their owner.
  static const Duration kept = Duration(days: 30);

  bool get tooOld => at != null && DateTime.now().difference(at!) > kept;
}

/// Remembers whose database is on this device, outside of that database, so
/// that it can be known before anyone signs in. Signing out clears it.
class DeviceHolder {
  const DeviceHolder(this._store);

  static const _account = 'device.account';
  static const _unsent = 'device.unsent';
  static const _filled = 'device.filled';

  final SharedPreferences _store;

  LeftBehind? read() {
    final id = _store.getString(_account);
    if (id == null) return null;
    final text = _store.getString(_unsent);
    if (text == null) return LeftBehind(accountId: id);
    final json = jsonDecode(text) as Map<String, Object?>;
    return LeftBehind(
      accountId: id,
      email: json['email']! as String,
      changes: json['changes']! as int,
      at: DateTime.parse(json['at']! as String),
    );
  }

  void opened(String accountId) =>
      unawaited(_store.setString(_account, accountId));

  void setUnsent(String email, int changes) => unawaited(
    changes == 0
        ? _store.remove(_unsent)
        : _store.setString(
            _unsent,
            jsonEncode({
              'email': email,
              'changes': changes,
              'at': DateTime.now().toUtc().toIso8601String(),
            }),
          ),
  );

  /// Whether the database of this account was full once. If it is empty at
  /// the next start, something cleared it.
  bool wasFilled(String accountId) => _store.getString(_filled) == accountId;

  void filled(String accountId) =>
      unawaited(_store.setString(_filled, accountId));

  Future<void> forget() async {
    for (final key in [_account, _unsent, _filled]) {
      await _store.remove(key);
    }
  }
}
