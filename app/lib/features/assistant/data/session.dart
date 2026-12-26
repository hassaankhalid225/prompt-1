import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/data/desk.dart';
import 'package:tapish/features/assistant/data/look_up.dart';
import 'package:tapish/features/assistant/data/sample_assistant.dart';
import 'package:tapish/features/assistant/domain/assistant_server.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:uuid/uuid.dart';

enum Phase { idle, sending, thinking, looking, writing, checking }

/// A question that is asked now.
typedef Asked = ({String id, String words, About? about});

/// Where the newest question of a conversation stands.
@immutable
class Turn {
  const Turn({
    this.phase = Phase.idle,
    this.asked,
    this.lookup,
    this.text = '',
    this.startedAt,
    this.movedAt,
    this.problem,
  });

  final Phase phase;

  /// Null once its answer is there. Kept when it did not work.
  final Asked? asked;

  /// The name of the lookup that runs.
  final String? lookup;

  /// The answer so far.
  final String text;
  final DateTime? startedAt;

  /// When something came last.
  final DateTime? movedAt;

  /// Why there is no answer: a reason of the server, or "lost".
  final String? problem;

  bool get busy => phase != Phase.idle;
}

/// Asks the assistant and runs its lookups. It goes on when the person leaves
/// the screen.
class AssistantSession extends Notifier<Turn> {
  AssistantSession(this.chatId);

  final String chatId;

  static const _longest = Duration(seconds: 125);
  static const _sampleTakes = Duration(milliseconds: 500);

  int _run = 0;

  @override
  Turn build() {
    // Another person or workspace: what comes now is not theirs.
    ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    ref.onDispose(() => _run++);
    return const Turn();
  }

  Future<void> again() async {
    if (state.asked case final asked?) await _ask(asked);
  }

  Future<void> ask(String words, {About? about}) =>
      _ask((id: const Uuid().v4(), words: words.trim(), about: about));

  void forget() => state = const Turn();

  Future<void> _ask(Asked asked) async {
    if (state.busy) return;
    final run = ++_run;
    final started = DateTime.now();
    void show(Phase phase, {String? lookup, String? text, String? problem}) {
      if (run != _run) return;
      state = Turn(
        phase: phase,
        asked: asked,
        lookup: lookup,
        text: text ?? state.text,
        startedAt: started,
        movedAt: DateTime.now(),
        problem: problem,
      );
    }

    state = Turn(
      phase: Phase.sending,
      asked: asked,
      startedAt: started,
      movedAt: started,
    );
    // Both live only as long as somebody watches them.
    final desk = ref.listen(deskProvider, (_, _) {});
    final chats = ref.listen(chatChangesProvider, (_, _) {});
    final server = ref.read(assistantServerProvider);
    final late = Timer(_longest, () {
      if (run != _run || state.phase == Phase.checking) return;
      show(Phase.idle, text: '', problem: 'timed_out');
      _run++;
      unawaited(server?.stop(chatId).onError<SyncFailure>((_, _) {}));
    });
    try {
      final changes = chats.read();
      if (changes == null) return show(Phase.idle, problem: 'unavailable');
      final before = await changes.countAnswers(chatId);
      final sample = ref.read(aiStateProvider).value?.sample ?? false;
      if (server == null || sample) {
        await _sample(run, asked, changes, desk, show);
        return;
      }
      try {
        final end = await _listen(run, server, asked, desk, show);
        if (run != _run) return;
        if (end is AssistantRefused && end.reason == 'sample') {
          await _sample(run, asked, changes, desk, show);
        } else if (end case AssistantRefused(:final reason)) {
          show(Phase.idle, text: '', problem: reason);
        } else if (end case AssistantFailed(:final reason)) {
          show(Phase.idle, text: '', problem: reason);
        } else {
          await _arrive(run, changes, before, show, tries: 4);
        }
      } on NoConnection {
        // The server finishes and keeps the answer.
        show(Phase.checking);
        await _arrive(run, changes, before, show, tries: 24);
      } on SyncFailure {
        show(Phase.idle, text: '', problem: 'unavailable');
      }
    } finally {
      late.cancel();
      ref.invalidate(aiStateProvider);
      desk.close();
      chats.close();
    }
  }

  Future<AssistantEvent> _listen(
    int run,
    AssistantServer server,
    Asked asked,
    ProviderSubscription<Desk?> desk,
    void Function(Phase phase, {String? lookup, String? text}) show,
  ) async {
    var stream = server.ask(
      workspaceId: ref.read(myWorkspaceProvider).value!.id,
      chatId: chatId,
      messageId: asked.id,
      words: asked.words,
      about: asked.about,
    );
    while (true) {
      AssistantLooks? looks;
      await for (final event in stream) {
        if (run != _run) return const AssistantFailed('cancelled');
        switch (event) {
          case AssistantStage(:final writing):
            show(writing ? Phase.writing : Phase.thinking);
          case AssistantText(:final text):
            show(Phase.writing, text: text);
          case AssistantLooks():
            looks = event;
          case AssistantDone() || AssistantRefused() || AssistantFailed():
            return event;
        }
        if (looks != null) break;
      }
      if (looks == null) throw const NoConnection();
      final results = <String, Object?>{};
      final held = await _deskOf(desk);
      for (final lookup in looks.lookups) {
        show(Phase.looking, lookup: lookup.name, text: '');
        if (held != null) {
          results[lookup.id] = LookUp(held).run(lookup.name, lookup.args);
        }
      }
      if (run != _run) return const AssistantFailed('cancelled');
      stream = server.goOn(looks.task, results);
    }
  }

  Future<Desk?> _deskOf(ProviderSubscription<Desk?> desk) async {
    for (var i = 0; i < 50; i++) {
      if (desk.read() case final held?) return held;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return null;
  }

  Future<void> _sample(
    int run,
    Asked asked,
    ChatChanges changes,
    ProviderSubscription<Desk?> desk,
    void Function(Phase phase, {String? text, String? problem}) show,
  ) async {
    await changes.keepSample(
      chatId: chatId,
      messageId: asked.id,
      words: asked.words,
      about: asked.about,
    );
    show(Phase.thinking);
    await Future<void>.delayed(_sampleTakes);
    final held = await _deskOf(desk);
    if (run != _run) return;
    if (held == null) return show(Phase.idle, problem: 'unavailable');
    final answer = SampleAssistant(held).answer(asked.words, asked.about);
    await changes.keepSampleAnswer(
      chatId: chatId,
      text: answer.text,
      used: answer.used,
      cards: answer.cards,
    );
    if (run == _run) state = const Turn();
  }

  /// Waits until sync has brought the answer.
  Future<void> _arrive(
    int run,
    ChatChanges changes,
    int before,
    void Function(Phase phase, {String? text, String? problem}) show, {
    required int tries,
  }) async {
    for (var i = 0; i < tries && run == _run; i++) {
      if (i > 0) await Future<void>.delayed(const Duration(seconds: 5));
      await changes.sync();
      if (await changes.countAnswers(chatId) > before) {
        if (run == _run) state = const Turn();
        return;
      }
    }
    show(Phase.idle, text: '', problem: 'lost');
  }

  /// The text so far stays: the server keeps it.
  Future<void> stop() async {
    if (!state.busy) return;
    final run = _run;
    final asked = state.asked;
    final server = ref.read(assistantServerProvider);
    if (server != null && state.phase == Phase.writing) {
      try {
        await server.stop(chatId);
        await Future<void>.delayed(const Duration(seconds: 6));
      } on SyncFailure {
        // It ends here, whatever the server does.
      }
      if (run != _run || !state.busy) return;
    } else {
      unawaited(server?.stop(chatId).onError<SyncFailure>((_, _) {}));
    }
    _run++;
    state = Turn(asked: asked, problem: 'cancelled');
  }
}

final NotifierProviderFamily<AssistantSession, Turn, String>
assistantSessionProvider = NotifierProvider.family(AssistantSession.new);
