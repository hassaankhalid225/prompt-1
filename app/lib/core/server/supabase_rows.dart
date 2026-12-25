import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// The rows of a Supabase project. What a person may read and write is decided
/// by the row-level security there, not here.
class SupabaseRows implements RowServer {
  SupabaseRows(this._client);

  final SupabaseClient _client;

  @override
  Future<void> createWorkspace({
    required String id,
    required String name,
    required String timeZone,
    String? country,
  }) => callSupabase(
    () => _client.rpc<void>(
      'create_workspace',
      params: {
        'id': id,
        'name': name,
        'time_zone': timeZone,
        'country': country,
      },
    ),
  );

  @override
  Future<List<Map<String, Object?>>> read(
    String table, {
    Map<String, Object> where = const {},
  }) =>
      callSupabase(() async => await _client.from(table).select().match(where));

  @override
  Future<void> insert(String table, Map<String, Object?> row) =>
      callSupabase(() async => await _client.from(table).insert(row));

  @override
  Future<void> update(
    String table, {
    required Map<String, Object> where,
    required Map<String, Object?> fields,
  }) => callSupabase(() async {
    // Row-level security hides a row without an error, so ask what changed.
    final changed = await _client
        .from(table)
        .update(fields)
        .match(where)
        .select(where.keys.first);
    if (changed.isEmpty) throw const AccessEnded();
  });
}
