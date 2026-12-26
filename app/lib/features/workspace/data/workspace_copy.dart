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

  /// The copy of the open workspace, and one of each that was opened here, to
  /// switch without a connection.
  void keep(MyWorkspace workspace) {
    final text = jsonEncode(workspace.toJson());
    unawaited(_store.setString(_key, text));
    unawaited(_store.setString('$_key.${workspace.id}', text));
  }

  /// Null when there is none, or one from another version of the app.
  MyWorkspace? read([String? id]) {
    final text = _store.getString(id == null ? _key : '$_key.$id');
    if (text == null) return null;
    try {
      return MyWorkspace.fromJson(jsonDecode(text) as Map<String, Object?>);
    } on Object {
      return null;
    }
  }

  Future<void> forget(String id) => _store.remove('$_key.$id');

  Future<void> remove() async {
    for (final key in _store.getKeys().toList()) {
      if (key.startsWith(_key)) await _store.remove(key);
    }
  }
}
