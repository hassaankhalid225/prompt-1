import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';

/// The functions of supabase/migrations/20270110000020_arriving.sql.
class SupabaseWays implements WaysServer {
  SupabaseWays(this._client);

  final SupabaseClient _client;

  Future<T> _call<T>(String name, Json values) =>
      callSupabase(() => _client.rpc<T>(name, params: values));

  Future<Json> _ask(String name, Json values) async {
    final answer = await _call<Json>(name, values);
    if (answer['refused'] case final String why) throw WayRefused(why);
    return answer;
  }

  @override
  Future<LeadWays> all(String workspaceId) async =>
      LeadWays(await _ask('lead_ways', {'workspace': workspaceId}));

  @override
  Future<LeadForm> changeForm(
    String workspaceId,
    String action, {
    String? id,
    Json data = const {},
  }) async => LeadForm(
    (await _ask('change_form', {
          'workspace': workspaceId,
          'action': action,
          'form': id,
          'data': data,
        }))['form']!
        as Json,
  );

  @override
  Future<HookKeys?> changeHook(
    String workspaceId,
    String action, {
    String? id,
    String? label,
  }) async {
    final answer = await _ask('change_hook', {
      'workspace': workspaceId,
      'action': action,
      'hook': id,
      'label': label,
    });
    return answer['token'] == null
        ? null
        : (
            id: answer['hook']! as String,
            token: answer['token']! as String,
            secret: answer['secret']! as String,
          );
  }

  @override
  Future<List<HookRequest>> hookLog(String id) async => [
    for (final row in await _call<List<Object?>>('hook_log', {'hook': id}))
      HookRequest(row! as Json),
  ];

  @override
  Future<void> changeMail(String workspaceId, String action, [String? value]) =>
      _ask('change_intake', {
        'workspace': workspaceId,
        'action': action,
        'value': value,
      });

  @override
  Future<String?> takeHeld(String id, String action) async =>
      (await _ask('take_held', {'item': id, 'action': action}))['lead']
          as String?;

  @override
  Future<int> clearHeld(String workspaceId) =>
      _call('clear_held', {'workspace': workspaceId});

  @override
  Future<void> startImport(
    String workspaceId, {
    required String id,
    required String file,
    required int total,
    required String tag,
    required bool contacted,
    required String declaration,
  }) => _ask('start_import', {
    'workspace': workspaceId,
    'import': id,
    'file': file,
    'total': total,
    'tag': tag,
    'stage': contacted ? 'contacted' : 'fresh',
    'declaration': declaration,
  });

  @override
  Future<void> importRows(String id, List<Json> rows) =>
      _ask('import_rows', {'import': id, 'rows': rows});

  @override
  Future<({int removed, int kept})> undoImport(
    String id, {
    bool again = false,
  }) async {
    final answer = await _ask('undo_import', {'import': id, 'again': again});
    return (
      removed: answer['removed'] as int? ?? 0,
      kept: answer['kept'] as int? ?? 0,
    );
  }

  @override
  Future<void> setHandout(
    String workspaceId,
    HandoutMode mode,
    List<String> people,
  ) => _call<void>('set_handout', {
    'workspace': workspaceId,
    'mode': mode.name,
    'people': people,
  });
}
