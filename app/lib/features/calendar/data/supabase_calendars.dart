import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/calendar/domain/calendars.dart';

/// The functions of supabase/migrations/20270114000024_calendars.sql and the
/// function `calendar`.
class SupabaseCalendars implements CalendarServer {
  SupabaseCalendars(this._client, {required String url})
    : _address = '$url/functions/v1/calendar/feed';

  final SupabaseClient _client;
  final String _address;

  Future<Json> _ask(
    String workspace,
    String action, {
    String? item,
    Json data = const {},
  }) async {
    final answer = await callSupabase(
      () => _client.rpc<Json>(
        'change_calendars',
        params: {
          'workspace': workspace,
          'action': action,
          'item': item,
          'data': data,
        },
      ),
    );
    if (answer['refused'] case final String why) throw CalendarRefused(why);
    return answer;
  }

  @override
  Future<CalendarLinks> all(String workspaceId) async => CalendarLinks.of(
    await callSupabase(
      () =>
          _client.rpc<Json>('my_calendars', params: {'workspace': workspaceId}),
    ),
  );

  @override
  Future<String> makeFeed(String workspaceId) async =>
      '$_address/${(await _ask(workspaceId, 'make'))['key']}.ics';

  @override
  Future<void> setFeed(
    String workspaceId, {
    Set<FeedPart>? parts,
    bool? names,
  }) => _ask(
    workspaceId,
    'set',
    data: {
      if (parts != null) 'parts': [for (final part in parts) part.name],
      'names': ?names,
    },
  );

  @override
  Future<void> endFeed(String workspaceId) => _ask(workspaceId, 'end');

  @override
  Future<String> add(String workspaceId, String name, String address) async =>
      (await _ask(
            workspaceId,
            'add',
            data: {'name': name, 'address': address},
          ))['id']!
          as String;

  @override
  Future<void> remove(String workspaceId, String id) =>
      _ask(workspaceId, 'remove', item: id);

  @override
  Future<void> read(String id) => callSupabase(() async {
    try {
      await _client.functions.invoke('calendar/read', body: {'id': id});
    } on FunctionException {
      throw const ServerTrouble();
    }
  });
}
