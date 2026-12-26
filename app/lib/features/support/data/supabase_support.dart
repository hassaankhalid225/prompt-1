import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/features/support/domain/support.dart';

/// The functions of supabase/migrations/20270109000018_staff.sql and
/// 20270109000019_audit.sql.
class SupabaseSupport implements SupportServer {
  SupabaseSupport(this._client);

  final SupabaseClient _client;

  Future<T> _call<T>(String name, [Map<String, Object?> values = const {}]) =>
      callSupabase(() async {
        try {
          return await _client.rpc<T>(name, params: values);
        } on PostgrestException catch (error) {
          if (const {'words', 'address', 'too_many'}.contains(error.message)) {
            throw SupportRefused(error.message);
          }
          rethrow;
        }
      });

  static List<Map<String, Object?>> _rows(Object? of) =>
      (of! as List).cast<Map<String, Object?>>();

  @override
  Future<RoomState> room(String workspaceId, String version) async => RoomState(
    await _call('workspace_state', {
      'workspace': workspaceId,
      'version': version,
    }),
  );

  @override
  Future<String> ask(
    SupportTopic topic,
    String words, {
    String? address,
    String? workspaceId,
    Map<String, String> about = const {},
  }) => _call('ask_support', {
    'topic': topic.name,
    'words': words,
    'address': address,
    'workspace': workspaceId,
    'about': about,
  });

  @override
  Future<List<SupportTicket>> tickets() async => [
    for (final t in _rows(await _call<Object?>('my_tickets'))) SupportTicket(t),
  ];

  @override
  Future<void> answer(String ticketId, String words) =>
      _call<void>('answer_ticket', {'ticket': ticketId, 'words': words});

  @override
  Future<SupportAccess> access(String workspaceId) async =>
      SupportAccess(await _call('support_access', {'workspace': workspaceId}));

  @override
  Future<SupportAccess> allow(String workspaceId, Duration? time) async =>
      SupportAccess(
        await _call('set_support_access', {
          'workspace': workspaceId,
          'hours': time?.inHours,
        }),
      );

  @override
  Future<List<AuditRow>> audit(
    String workspaceId,
    Map<String, Object?> ask,
  ) async {
    final found = await _call<Map<String, Object?>>('audit_log', {
      'workspace': workspaceId,
      'ask': ask,
    });
    return [for (final row in _rows(found['rows'])) AuditRow(row)];
  }

  @override
  Future<List<Map<String, Object?>>> wholeAudit(String workspaceId) async =>
      _rows(await _call<Object?>('audit_all', {'workspace': workspaceId}));
}
