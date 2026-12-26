import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/assistant/domain/assistant_server.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/sync/presentation/device.dart';

/// Null in a build without a server, and in the demo. Set in main().
final assistantServerProvider = Provider<AssistantServer?>((ref) => null);

StreamProvider<List<T>> _all<T>(
  SyncTable table,
  T Function(LocalRecord record) of,
) => StreamProvider.autoDispose<List<T>>((ref) {
  final device = ref.watch(deviceProvider);
  return device == null
      ? const Stream.empty()
      : device.store
            .watch(device.workspaceId, table)
            .map((records) => records.map(of).toList());
});

final StreamProvider<List<Chat>> _chatsProvider = _all(
  SyncTable.chats,
  Chat.of,
);
final StreamProvider<List<ChatMessage>> chatMessagesProvider = _all(
  SyncTable.chatMessages,
  ChatMessage.of,
);
final StreamProvider<List<ChatCard>> chatCardsProvider = _all(
  SyncTable.chatCards,
  ChatCard.of,
);

/// The one that was used last comes first.
final Provider<AsyncValue<List<Chat>>> chatsProvider =
    Provider.autoDispose<AsyncValue<List<Chat>>>(
      (ref) => ref
          .watch(_chatsProvider)
          .whenData(
            (all) => [...all]..sort((a, b) => b.lastAt.compareTo(a.lastAt)),
          ),
    );

/// Prepared changes that wait for a yes, the oldest first.
final Provider<List<ChatCard>> waitingCardsProvider =
    Provider.autoDispose<List<ChatCard>>((ref) {
      final chats = {
        for (final chat in ref.watch(_chatsProvider).value ?? const <Chat>[])
          chat.id,
      };
      final now = DateTime.now();
      return [
        for (final card
            in ref.watch(chatCardsProvider).value ?? const <ChatCard>[])
          if (card.waits(now) &&
              card.kind != null &&
              card.kind != CardKind.copy &&
              chats.contains(card.chatId))
            card,
      ]..sort((a, b) => a.madeAt.compareTo(b.madeAt));
    });

@immutable
class ChatChanges {
  const ChatChanges(this._device);

  final Device _device;

  Future<void> _edit(SyncTable table, String id, Json fields) =>
      _device.change((store) => store.updateRecord(table, id, fields));

  Future<void> rename(String id, String title) =>
      _edit(SyncTable.chats, id, {'title': title});

  Future<void> remove(Iterable<String> ids) => _device.change((store) async {
    for (final id in ids) {
      await store.deleteRecord(SyncTable.chats, id);
    }
  });
  Future<void> bringBack(String id) =>
      _edit(SyncTable.chats, id, {'deleted_at': null});

  Future<void> rate(
    String messageId,
    int? rating, {
    List<String> reasons = const [],
    String words = '',
    bool shared = false,
  }) => _edit(SyncTable.chatMessages, messageId, {
    'rating': rating,
    'rating_reasons': reasons,
    'rating_words': words,
    'shared': shared,
  });

  Future<void> editCard(String id, Json values) =>
      _edit(SyncTable.chatCards, id, {'fields': values, 'edited': true});

  Future<void> decide(String id, CardState state, {String? result}) => _edit(
    SyncTable.chatCards,
    id,
    {'state': state.name, 'result_id': ?result},
  );

  /// What the sample assistant was asked, and what it answered.
  Future<void> keepSample({
    required String chatId,
    required String messageId,
    required String words,
    About? about,
  }) => _device.change((store) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final title = words.replaceAll(RegExp(r'\s+'), ' ').trim();
    final there = await store.watch(_device.workspaceId, SyncTable.chats).first;
    if (there.any((chat) => chat.id == chatId)) {
      await store.updateRecord(SyncTable.chats, chatId, {'last_at': now});
    } else {
      await store.insertRecord(_device.workspaceId, SyncTable.chats, {
        'title': title.length > 60 ? title.substring(0, 60) : title,
        'last_at': now,
      }, withId: chatId);
    }
    await store.insertRecord(_device.workspaceId, SyncTable.chatMessages, {
      'chat_id': chatId,
      'role': 'person',
      'body': words,
      'said_at': now,
      'about': ?about?.json,
    }, withId: messageId);
  });

  Future<void> keepSampleAnswer({
    required String chatId,
    required String text,
    required List<About> used,
    required List<Json> cards,
  }) => _device.change((store) async {
    final message = await store.insertRecord(
      _device.workspaceId,
      SyncTable.chatMessages,
      {
        'chat_id': chatId,
        'role': 'assistant',
        'body': text,
        'said_at': DateTime.now().toUtc().toIso8601String(),
        'used': [for (final about in used) about.json],
        'sample': true,
      },
    );
    for (final card in cards) {
      await store.insertRecord(_device.workspaceId, SyncTable.chatCards, {
        'chat_id': chatId,
        'message_id': message,
        ...card,
      });
    }
  });

  Future<int> countAnswers(String chatId) async => [
    for (final m
        in await _device.store
            .watch(_device.workspaceId, SyncTable.chatMessages)
            .first)
      if (m.fields['chat_id'] == chatId && m.fields['role'] == 'assistant') m,
  ].length;

  Future<void> sync() => _device.engine.sync();
}

/// Null until the workspace is open.
final Provider<ChatChanges?> chatChangesProvider =
    Provider.autoDispose<ChatChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      return device == null ? null : ChatChanges(device);
    });
