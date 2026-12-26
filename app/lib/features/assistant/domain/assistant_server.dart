import 'package:flutter/foundation.dart';
import 'package:tapish/features/assistant/domain/chat.dart';

/// What the server says while it works on an answer.
sealed class AssistantEvent {
  const AssistantEvent();
}

class AssistantStage extends AssistantEvent {
  const AssistantStage({required this.writing});

  final bool writing;
}

/// The text so far.
class AssistantText extends AssistantEvent {
  const AssistantText(this.text);

  final String text;
}

/// A lookup the app runs on its own records.
@immutable
class Lookup {
  const Lookup(this.id, this.name, this.args);

  final String id;
  final String name;
  final Json args;
}

/// The server waits for the results of these.
class AssistantLooks extends AssistantEvent {
  const AssistantLooks(this.task, this.lookups);

  final String task;
  final List<Lookup> lookups;
}

/// The answer is stored; sync brings it.
class AssistantDone extends AssistantEvent {
  const AssistantDone();
}

/// It was not started, for a reason of public.assistant_start.
class AssistantRefused extends AssistantEvent {
  const AssistantRefused(this.reason);

  final String reason;
}

/// It did not work. Nothing was counted.
class AssistantFailed extends AssistantEvent {
  const AssistantFailed(this.reason);

  final String reason;
}

/// The side of the assistant that talks to the AI. Calls throw a SyncFailure
/// when they do not reach the server.
abstract interface class AssistantServer {
  Stream<AssistantEvent> ask({
    required String workspaceId,
    required String chatId,
    required String messageId,
    required String words,
    About? about,
  });

  Stream<AssistantEvent> goOn(String task, Json results);

  Future<void> stop(String chatId);
}
