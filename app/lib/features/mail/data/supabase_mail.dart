import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/mail/domain/mail.dart';

/// The mail functions of the database, and supabase/functions/mail.
class SupabaseMail implements MailServer {
  SupabaseMail(this._client);

  final SupabaseClient _client;
  bool? _simulated;

  Future<T> _call<T>(String name, Map<String, Object?> params) =>
      callSupabase(() => _client.rpc<T>(name, params: params));

  @override
  Future<MailState> state(String workspaceId) async {
    _simulated ??= await callSupabase(() async {
      try {
        final answer = await _client.functions.invoke('mail/about');
        return (answer.data as Map?)?['simulated'] as bool? ?? true;
      } on FunctionException {
        throw const ServerTrouble();
      }
    });
    return MailState(
      await _call('mail_state', {'workspace': workspaceId}),
      simulated: _simulated!,
    );
  }

  @override
  Future<MailAnswer> send(
    String messageId, {
    bool confirmed = false,
    WriteReason? why,
    DateTime? at,
  }) async => MailAnswer(
    await _call('send_message', {
      'message': messageId,
      'confirmed': confirmed,
      'why': why?.name,
      'at': at?.toUtc().toIso8601String(),
    }),
  );

  @override
  Future<bool> stop(String messageId) =>
      _call('stop_message', {'message': messageId});

  @override
  Future<bool> skip(String messageId) =>
      _call('skip_message', {'message': messageId});

  @override
  Future<SequencePlan> preview(SequenceStart start) async =>
      SequencePlan(await _call('preview_sequence', start.toJson()));

  @override
  Future<MailAnswer> start(SequenceStart start) async =>
      MailAnswer(await _call('start_sequence', start.toJson()));

  @override
  Future<bool> change(String enrolmentId, String action) =>
      _call('change_enrolment', {'enrolment': enrolmentId, 'action': action});
}
