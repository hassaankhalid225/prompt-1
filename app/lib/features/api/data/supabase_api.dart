import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/features/api/domain/api.dart';

/// The functions of supabase/migrations/20270112000022_api_and_events.sql.
class SupabaseApi implements ApiServer {
  SupabaseApi(this._client);

  final SupabaseClient _client;

  Future<Json> _ask(String name, Json values) async {
    final answer = await callSupabase(
      () => _client.rpc<Json>(name, params: values),
    );
    if (answer['refused'] case final String why) throw ApiRefused(why);
    return answer;
  }

  @override
  Future<ApiSetup> all(String workspaceId) async =>
      ApiSetup(await _ask('my_api', {'workspace': workspaceId}));

  @override
  Future<String> makeKey(
    String workspaceId,
    String name,
    Set<KeyRight> may, {
    int? days,
  }) async =>
      (await _ask('change_key', {
            'workspace': workspaceId,
            'action': 'new',
            'data': {
              'name': name,
              'may': [for (final right in may) right.name],
              'days': days,
            },
          }))['secret']!
          as String;

  @override
  Future<void> revokeKey(String workspaceId, String id) => _ask('change_key', {
    'workspace': workspaceId,
    'action': 'revoke',
    'key': id,
  });

  @override
  Future<({String? id, String? secret})> changeEndpoint(
    String workspaceId,
    String action, {
    String? id,
    Json data = const {},
  }) async {
    final answer = await _ask('change_endpoint', {
      'workspace': workspaceId,
      'action': action,
      'endpoint': id,
      'data': data,
    });
    return (
      id: answer['endpoint'] as String?,
      secret: answer['secret'] as String?,
    );
  }

  @override
  Future<List<Delivery>> log(String endpoint) async => [
    for (final row in await callSupabase(
      () => _client.rpc<List<Object?>>(
        'delivery_log',
        params: {'endpoint': endpoint},
      ),
    ))
      Delivery(row! as Json),
  ];

  @override
  Future<bool> sendAgain(String delivery) => callSupabase(
    () => _client.rpc<bool>('send_again', params: {'delivery': delivery}),
  );
}
