import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/alerts/domain/alerts.dart';

/// The functions of supabase/migrations/20270113000023_alerts.sql and the
/// function `alerts`.
class SupabaseAlerts implements AlertServer {
  SupabaseAlerts(this._client);

  final SupabaseClient _client;
  AlertServices? _services;

  Future<Json> _ask(String action, {String? item, Json data = const {}}) async {
    final answer = await callSupabase(
      () => _client.rpc<Json>(
        'change_alerts',
        params: {'action': action, 'item': item, 'data': data},
      ),
    );
    if (answer['refused'] case final String why) throw AlertRefused(why);
    return answer;
  }

  Future<Json> _function(String path, [Json body = const {}]) =>
      callSupabase(() async {
        try {
          final answer = await _client.functions.invoke(
            'alerts/$path',
            body: body,
          );
          return (answer.data as Map).cast<String, Object?>();
        } on FunctionException {
          throw const ServerTrouble();
        }
      });

  @override
  Future<AlertSetup> all(String workspaceId) async {
    final found = await callSupabase(
      () => _client.rpc<Json>('my_alerts', params: {'workspace': workspaceId}),
    );
    // Without the function there is nothing but email.
    try {
      _services ??= AlertServices.of(await _function('about'));
    } on ServerTrouble {
      _services = null;
    }
    return AlertSetup(
      _services ?? const AlertServices(),
      devices: [
        for (final row in found['devices']! as List) AlertDevice(row as Json),
      ],
      chats: [
        for (final row in found['chats']! as List) AlertChat(row as Json),
      ],
    );
  }

  @override
  Future<String> addDevice(Json ticket) async =>
      (await _ask('device', data: ticket))['id']! as String;

  @override
  Future<void> forget({String? id, String? address}) =>
      _ask('forget', item: id, data: {'address': address});

  @override
  Future<void> setDetails(String id, {required bool on}) =>
      _ask('details', item: id, data: {'on': on});

  @override
  Future<void> disconnect(String chatId) => _ask('disconnect', item: chatId);

  @override
  Future<String> code(String workspaceId, String channel) async =>
      (await _ask(
            'code',
            data: {'workspace': workspaceId, 'channel': channel},
          ))['code']!
          as String;

  @override
  Future<String> finishSlack(String code, String state) async {
    final answer = await _function('slack', {'code': code, 'state': state});
    if (answer['name'] case final String name) return name;
    throw AlertRefused(answer['problem'] as String? ?? 'failed');
  }

  @override
  Future<void> test(String workspaceId) =>
      _ask('test', data: {'workspace': workspaceId});
}
