import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// Sync with a Supabase project, through the functions and the
/// sign to other devices in supabase/migrations.
class SupabaseSync implements SyncServer {
  SupabaseSync(this._client);

  final SupabaseClient _client;

  /// A full page of leads can be large.
  static const _patience = Duration(seconds: 30);

  @override
  Future<List<ChangeAnswer>> push(List<OutgoingChange> changes) =>
      callSupabase(patience: _patience, () async {
        final answers = await _client.rpc<List<Object?>>(
          'push_changes',
          params: {
            'changes': [for (final change in changes) change.toJson()],
          },
        );
        return [
          for (final answer in answers)
            ChangeAnswer.fromJson(answer! as Map<String, Object?>),
        ];
      });

  @override
  Future<PullPage> pull(
    String workspaceId,
    SyncTable table,
    PullPosition position,
  ) => callSupabase(
    patience: _patience,
    () async => PullPage.fromJson(
      await _client.rpc<Map<String, Object?>>(
        'pull_changes',
        params: {
          'workspace': workspaceId,
          'table_name': table.onServer,
          'since': position.since,
          'until': position.until,
          'after_sync': position.afterSync,
          'after_id': position.afterId,
        },
      ),
    ),
  );

  @override
  Stream<void> changes(String workspaceId) {
    late final RealtimeChannel channel;
    late final StreamController<void> signs;
    void tell() {
      if (!signs.isClosed) signs.add(null);
    }

    signs = StreamController<void>(
      onListen: () => channel =
          _client.channel(
              'workspace:$workspaceId',
              opts: const RealtimeChannelConfig(private: true),
            )
            ..onBroadcast(event: 'changed', callback: (_) => tell())
            // After a gap, something may have been missed.
            ..subscribe((status, _) {
              if (status == RealtimeSubscribeStatus.subscribed) tell();
            }),
      onCancel: () async {
        unawaited(signs.close());
        await _client.removeChannel(channel);
      },
    );
    return signs.stream;
  }
}
