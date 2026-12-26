import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/assistant/domain/assistant_server.dart';
import 'package:tapish/features/assistant/domain/chat.dart';

/// The task "assist" of supabase/functions/ai.
class SupabaseAssistant implements AssistantServer {
  SupabaseAssistant(this._client);

  final SupabaseClient _client;

  static const _patience = Duration(seconds: 130);

  @override
  Stream<AssistantEvent> ask({
    required String workspaceId,
    required String chatId,
    required String messageId,
    required String words,
    About? about,
  }) => _stream({
    'workspace': workspaceId,
    'chat': chatId,
    'message': messageId,
    'words': words,
    'about': about?.json,
  });

  @override
  Stream<AssistantEvent> goOn(String task, Json results) =>
      _stream({'go_on': task, 'results': results});

  Stream<AssistantEvent> _stream(Json body) async* {
    final data = await callSupabase(patience: _patience, () async {
      try {
        final response = await _client.functions.invoke(
          'ai',
          body: {'task': 'assist', ...body},
        );
        return response.data;
      } on FunctionException catch (error) {
        if (error.status == 409) return null;
        throw error.status == 401
            ? const SignInNeeded()
            : const ServerTrouble();
      }
    });
    if (data == null) {
      yield const AssistantRefused('sample');
      return;
    }
    if (data is! Stream<List<int>>) throw const ServerTrouble();
    var ended = false;
    try {
      await for (final event in readAssistantEvents(data)) {
        ended = event is! AssistantStage && event is! AssistantText;
        yield event;
      }
    } on ClientException {
      throw const NoConnection();
    }
    if (!ended) throw const NoConnection();
  }

  @override
  Future<void> stop(String chatId) => callSupabase(
    () => _client.rpc<void>('assistant_stop', params: {'chat': chatId}),
  );
}

/// Reads "server-sent events" as the function writes them.
Stream<AssistantEvent> readAssistantEvents(Stream<List<int>> bytes) async* {
  final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lines) {
    if (!line.startsWith('data: ')) continue;
    final json = jsonDecode(line.substring(6)) as Json;
    final reason = json['reason'] as String? ?? '';
    switch (json['event']) {
      case 'status':
        yield AssistantStage(writing: json['stage'] == 'writing');
      case 'text':
        yield AssistantText(json['text']! as String);
      case 'look':
        yield AssistantLooks(json['task']! as String, [
          for (final call in (json['calls']! as List).cast<Json>())
            Lookup(
              call['id']! as String,
              call['name']! as String,
              (call['args']! as Map).cast(),
            ),
        ]);
      case 'refused':
        yield AssistantRefused(reason);
      case 'failed':
        yield AssistantFailed(reason);
      case 'done':
        yield const AssistantDone();
    }
  }
}
