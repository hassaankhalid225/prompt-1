import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/studio/domain/draft.dart';

/// supabase/functions/ai, and the functions of the database around it.
class SupabaseAi implements AiServer {
  SupabaseAi(this._client);

  final SupabaseClient _client;

  /// Longer than the 90 seconds a draft can take.
  static const _patience = Duration(seconds: 120);

  bool? _sample;
  bool _byGrok = false;

  Future<Object?> _ask(Map<String, Object?> body) =>
      callSupabase(patience: _patience, () async {
        try {
          final response = await _client.functions.invoke('ai', body: body);
          return response.data;
        } on FunctionException catch (error) {
          throw error.status == 401
              ? const SignInNeeded()
              : const ServerTrouble();
        }
      });

  @override
  Future<AiState> state(String workspaceId) async {
    if (_sample == null) {
      final about = await _ask({'task': 'about'}) as Map?;
      _byGrok = about?['maker'] == 'xai';
      _sample = about?['sample'] as bool? ?? true;
    }
    return AiState.fromJson(
      await callSupabase(
        () => _client.rpc<Map<String, Object?>>(
          'ai_state',
          params: {'workspace': workspaceId},
        ),
      ),
      sample: _sample!,
      byGrok: _byGrok,
    );
  }

  @override
  Stream<AiEvent> draft(String leadId, Brief brief) =>
      _stream({'task': 'draft', 'lead': leadId, 'brief': brief.json});

  @override
  Stream<AiEvent> change(
    String leadId,
    AiChange change, {
    bool useDraft = false,
  }) => _stream({
    'task': 'change',
    'lead': leadId,
    'change': change.json,
    'use_draft': useDraft,
  });

  Stream<AiEvent> _stream(Map<String, Object?> body) async* {
    final data = await _ask(body);
    if (data is! Stream<List<int>>) throw const ServerTrouble();
    var ended = false;
    try {
      await for (final event in readEvents(data)) {
        ended = event is AiDone || event is AiFailed || event is AiRefused;
        yield event;
      }
    } on ClientException {
      throw const NoConnection();
    }
    if (!ended) throw const NoConnection();
  }

  @override
  Future<void> stop(String leadId) => callSupabase(
    () => _client.rpc<void>('ai_stop', params: {'lead': leadId}),
  );

  @override
  Future<AiEvent> check(String leadId) async =>
      _answer(await _ask({'task': 'check', 'lead': leadId}));

  @override
  Future<AiEvent> read(String leadId) async =>
      _answer(await _ask({'task': 'read', 'lead': leadId}));

  static AiEvent _answer(Object? data) => switch (data) {
    {'refused': final String reason} => AiRefused(reason),
    {'failed': final String reason} => AiFailed(reason),
    {'done': true} => const AiDone(),
    _ => throw const ServerTrouble(),
  };

  @override
  Future<void> restoreStarters(String workspaceId) => callSupabase(
    () => _client.rpc<void>(
      'restore_starters',
      params: {'workspace': workspaceId},
    ),
  );
}

/// Reads "server-sent events" as the function writes them.
Stream<AiEvent> readEvents(Stream<List<int>> bytes) async* {
  final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lines) {
    if (!line.startsWith('data: ')) continue;
    final json = jsonDecode(line.substring(6)) as Map<String, Object?>;
    final reason = json['reason'] as String? ?? '';
    switch (json['event']) {
      case 'status':
        final stage = AiStage.values.asNameMap()[json['stage']];
        if (stage != null) yield AiProgress(stage);
      case 'text':
        yield AiText((json['paragraphs']! as List<Object?>).cast());
      case 'refused':
        yield AiRefused(reason, left: json['left'] as int?);
      case 'failed':
        yield AiFailed(reason);
      case 'done':
        yield const AiDone();
    }
  }
}
