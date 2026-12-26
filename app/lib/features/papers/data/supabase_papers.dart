import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/features/papers/domain/paper.dart';

/// The functions of the database for papers, and supabase/functions/papers.
class SupabasePapers implements PapersServer {
  SupabasePapers(this._client, {required this.url});

  final SupabaseClient _client;

  /// Where the project is.
  final String url;

  Future<Json> _call(String name, Json params) =>
      callSupabase(() => _client.rpc<Json>(name, params: params));

  @override
  Future<SentPaper> send(String paperId, Json details) async => SentPaper(
    await _call('send_paper', {'paper': paperId, 'details': details}),
  );

  @override
  Future<String?> change(
    String paperId,
    PaperAction action, [
    Json details = const {},
  ]) async =>
      (await _call('change_paper', {
            'paper': paperId,
            'action': action.stored,
            'details': details,
          }))['refused']
          as String?;

  @override
  Future<String?> key(String paperId) async =>
      (await _call('change_paper', {
            'paper': paperId,
            'action': 'link',
            'details': const <String, Object?>{},
          }))['key']
          as String?;

  @override
  Future<PortalState> portal(String clientId, String action) async {
    final found = await _call('client_portal', {
      'client': clientId,
      'action': action,
    });
    return PortalState(
      on: found['on'] == true,
      key: found['key'] as String?,
      openedAt: switch (found['opened_at']) {
        final String at => DateTime.parse(at),
        _ => null,
      },
      refused: found['refused'] as String?,
    );
  }

  @override
  Uri? signedCopy(String key) =>
      Uri.parse('$url/functions/v1/papers?key=$key&want=signed');

  @override
  Json? record(String paperId) => null;
}
