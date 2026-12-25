/// Records that are read and changed online only: the account, the workspace
/// and its profile. Each call throws a SyncFailure when it fails.
abstract interface class RowServer {
  /// Makes a workspace with its owner, its trial and its empty records. A
  /// repeated call with the same [id] changes nothing.
  Future<void> createWorkspace({
    required String id,
    required String name,
    required String timeZone,
    String? country,
  });

  /// The rows of [table] whose fields equal [where].
  Future<List<Map<String, Object?>>> read(
    String table, {
    Map<String, Object> where = const {},
  });

  Future<void> insert(String table, Map<String, Object?> row);

  /// Changes the one row that [where] names.
  Future<void> update(
    String table, {
    required Map<String, Object> where,
    required Map<String, Object?> fields,
  });
}
