import 'dart:async';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// The rows of a Supabase project. What a person may read and write is decided
/// by the row-level security there, not here.
class SupabaseRows implements RowServer {
  SupabaseRows(this._client);

  final SupabaseClient _client;

  static const _patience = Duration(seconds: 15);

  Future<T> _call<T>(Future<T> Function() call) async {
    try {
      return await call().timeout(_patience);
    } on PostgrestException catch (error) {
      throw failureOf(error);
    } on AuthException {
      throw const SignInNeeded();
    } on TimeoutException {
      throw const NoConnection();
    } on ClientException {
      throw const NoConnection();
    }
  }

  static SyncFailure failureOf(PostgrestException error) {
    final code = error.code ?? '';
    return switch (code) {
      'PGRST301' || 'PGRST302' || 'PGRST303' || '401' => const SignInNeeded(),
      '42501' => const AccessEnded(),
      // Class 23 is "integrity constraint violation", 22 is "data exception".
      _ when code.startsWith('23') || code.startsWith('22') =>
        const ValueRefused(),
      _ => const ServerTrouble(),
    };
  }

  @override
  Future<void> createWorkspace({
    required String id,
    required String name,
    required String timeZone,
    String? country,
  }) => _call(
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
  }) => _call(() async => await _client.from(table).select().match(where));

  @override
  Future<void> insert(String table, Map<String, Object?> row) =>
      _call(() async => await _client.from(table).insert(row));

  @override
  Future<void> update(
    String table, {
    required Map<String, Object> where,
    required Map<String, Object?> fields,
  }) => _call(() async {
    // Row-level security hides a row without an error, so ask what changed.
    final changed = await _client
        .from(table)
        .update(fields)
        .match(where)
        .select(where.keys.first);
    if (changed.isEmpty) throw const AccessEnded();
  });
}
