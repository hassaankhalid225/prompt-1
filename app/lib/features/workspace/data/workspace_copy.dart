import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

/// The workspace as the device last saw it, so the app opens without a
/// connection. It is only read: changes to it need the server.
class WorkspaceCopy {
  const WorkspaceCopy(this._store, this._accountId);

  final SharedPreferences _store;
  final String _accountId;

  String get _key => 'workspace.$_accountId';

  void keep(MyWorkspace workspace) =>
      unawaited(_store.setString(_key, jsonEncode(workspace.toJson())));

  /// Null when there is none, or one from another version of the app.
  MyWorkspace? read() {
    final text = _store.getString(_key);
    if (text == null) return null;
    try {
      return MyWorkspace.fromJson(jsonDecode(text) as Map<String, Object?>);
    } on Object {
      return null;
    }
  }

  Future<void> remove() => _store.remove(_key);
}
