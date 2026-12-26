import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/features/boards/domain/boards.dart';

class SupabaseBoards implements BoardsServer {
  SupabaseBoards(this._client);

  final SupabaseClient _client;

  Future<Json> _ask(String name, Json values) async {
    final answer = await callSupabase(
      () => _client.rpc<Json>(name, params: values),
    );
    if (answer['refused'] case final String why) throw BoardRefused(why);
    return answer;
  }

  @override
  Future<JobBoards> all(String workspaceId) async =>
      JobBoards(await _ask('job_boards', {'workspace': workspaceId}));

  @override
  Future<void> changeBoard(
    String workspaceId,
    String board, {
    required bool on,
  }) => callSupabase(
    () => _client.rpc<void>(
      'change_board',
      params: {'workspace': workspaceId, 'board': board, 'turned_on': on},
    ),
  );

  @override
  Future<JobSearch> changeSearch(
    String workspaceId,
    String action, {
    String? id,
    JobSearch? search,
  }) async => JobSearch.of(
    (await _ask('change_search', {
          'workspace': workspaceId,
          'action': action,
          'search': id,
          'data': search?.toJson() ?? const <String, Object?>{},
        }))['search']!
        as Json,
  );

  @override
  Future<SearchPreview> preview(String workspaceId, JobSearch search) async {
    final answer = await _ask('preview_search', {
      'workspace': workspaceId,
      'data': search.toJson(),
    });
    return (
      count: answer['count']! as int,
      listings: [
        for (final l in (answer['listings']! as List).cast<Json>()) Listing(l),
      ],
    );
  }

  @override
  Future<String?> changeSuggestion(
    String workspaceId,
    String listing,
    String action,
  ) async =>
      (await _ask('change_suggestion', {
            'workspace': workspaceId,
            'listing': listing,
            'action': action,
          }))['lead']
          as String?;
}
