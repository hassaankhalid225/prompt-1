import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/features/automation/domain/automation.dart';

class SupabaseAutomation implements AutomationServer {
  SupabaseAutomation(this._client);

  final SupabaseClient _client;

  @override
  Future<void> noteScores(String workspaceId, List<Json> scores) =>
      callSupabase(
        () => _client.rpc<void>(
          'note_scores',
          params: {'workspace': workspaceId, 'scores': scores},
        ),
      );

  @override
  Future<bool> undo(String doneId) => callSupabase(
    () => _client.rpc<bool>('undo_activity', params: {'entry': doneId}),
  );
}
