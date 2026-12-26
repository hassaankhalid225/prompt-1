import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/domain/assistant_server.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/demo/data/demo_server.dart';
import 'package:tapish/features/studio/data/memory_ai.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';

import '../app/onboarding_test.dart' show press, tap;
import '../helpers.dart';

Future<void> ask(WidgetTester tester, String words) async {
  await tester.enterText(find.byType(TextField).last, words);
  await tester.pump();
  await press(tester, 'Send');
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Map<String, Object?> one(DemoServer demo, SyncTable table) =>
    demo.backend.tables[table]!.values.last;

/// Another plan than the one of the sample, with the real AI behind it.
class _Ai extends MemoryAi {
  _Ai(DemoServer demo, {this.used = 0}) : super(demo.backend, demo.rows);

  final int used;

  @override
  Future<AiState> state(String workspaceId) async => AiState(
    plan: 'pro',
    sample: false,
    resets: DateTime.utc(2027),
    limits: const {'readings': 500, 'drafts': 40, 'messages': 80},
    used: {'messages': used},
  );
}

/// Plays what the server would say.
class _Server implements AssistantServer {
  _Server(this.demo, this.first, {this.second = const []});

  final DemoServer demo;
  final List<AssistantEvent> first;
  final List<AssistantEvent> second;

  final List<String> asked = [];
  Json? results;
  bool stopped = false;
  bool cutsOff = false;
  Completer<void>? holds;
  void Function(String chatId)? answers;
  String? _chat;

  Stream<AssistantEvent> _play(List<AssistantEvent> events) async* {
    for (final event in events) {
      if (event is AssistantDone) answers?.call(_chat!);
      yield event;
    }
    if (cutsOff) throw const NoConnection();
    await holds?.future;
  }

  @override
  Stream<AssistantEvent> ask({
    required String workspaceId,
    required String chatId,
    required String messageId,
    required String words,
    About? about,
  }) {
    asked.add(messageId);
    _chat = chatId;
    return _play(first);
  }

  @override
  Stream<AssistantEvent> goOn(String task, Json results) {
    this.results = results;
    return _play(second);
  }

  @override
  Future<void> stop(String chatId) async => stopped = true;
}

/// Stores an answer as the server does.
void Function(String chatId) stores(
  DemoServer demo,
  String text, {
  Json? card,
}) => (chatId) {
  final workspace =
      demo.backend.tables[SyncTable.leads]!.values.first['workspace_id']!
          as String;
  void write(SyncTable table, String id, Json fields) =>
      demo.backend.serverWrites(table, id, workspace, fields);
  final now = DateTime.now().toUtc().toIso8601String();
  write(SyncTable.chats, chatId, {'title': 'A question', 'last_at': now});
  write(SyncTable.chatMessages, 'answer', {
    'chat_id': chatId,
    'role': 'assistant',
    'body': text,
    'said_at': now,
  });
  if (card != null) {
    write(SyncTable.chatCards, 'card', {
      'chat_id': chatId,
      'message_id': 'answer',
      'state': 'waiting',
      ...card,
    });
  }
};

void main() {
  group('the sample assistant', () {
    testWidgets('answers the questions it suggests', (tester) async {
      await openApp(tester, '/assistant', demo: readDemo(), height: 3000);
      expect(find.text('Sample assistant'), findsOne);
      await tap(tester, find.text('How much am I owed, and by whom?'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.textContaining('You are owed'), findsOne);
      expect(find.textContaining('of it is overdue'), findsOne);
      for (final (words, answer) in [
        ('What should I follow up today?', 'due today'),
        ('Which sources win most?', 'last 90 days'),
        ('Which new leads are hot?', 'score 89'),
        ('What did Tapish do for me this week?', 'by itself'),
        ('Tell me a joke', 'I am the sample assistant'),
      ]) {
        await ask(tester, words);
        expect(find.textContaining(answer), findsWidgets, reason: words);
      }
      expect(find.text('SAMPLE ANSWER'), findsNWidgets(6));
      await tap(tester, find.textContaining('Used: 2 clients'));
      await tap(tester, find.text('Harbour & Finch').last);
      expect(find.text('Sample assistant'), findsNothing);
    });

    testWidgets('a task is made only after the yes, and can be undone', (
      tester,
    ) async {
      final demo = readDemo();
      await openApp(tester, '/assistant', demo: demo, height: 2000);
      final before = demo.backend.tables[SyncTable.tasks]!.length;
      await ask(tester, 'Remind me to send the contract tomorrow');
      expect(demo.backend.tables[SyncTable.tasks]!.length, before);
      await press(tester, 'Edit');
      await tester.enterText(find.byType(TextField).last, 'Send both');
      await press(tester, 'Use these changes');
      expect(find.text('EDITED BY YOU'), findsOne);
      await press(tester, 'Create task');
      expect(one(demo, SyncTable.tasks)['title'], 'Send both');
      expect(one(demo, SyncTable.chatCards)['state'], 'done');
      expect(find.text('Done.'), findsWidgets);
      await tap(tester, find.text('Undo'));
      expect(one(demo, SyncTable.tasks)['deleted_at'], isNotNull);
      expect(find.text('Cancelled. Nothing was changed.'), findsOne);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('a reminder opens as an email and is not sent', (tester) async {
      final demo = readDemo();
      await openApp(tester, '/assistant', demo: demo, height: 2000);
      await ask(tester, 'Draft a reminder for the oldest unpaid invoice');
      await press(tester, 'Open email draft');
      final email = demo.backend.tables[SyncTable.messages]!.values.lastWhere(
        (m) => '${m['subject']}'.contains('friendly reminder'),
      );
      expect(email['status'], 'draft');
      expect(email['other_email'], contains('@'));
      expect(find.text('Subject'), findsWidgets);
    });

    testWidgets('a waiting change stands in Today', (tester) async {
      final app = await openApp(
        tester,
        '/assistant',
        demo: readDemo(),
        height: 3000,
      );
      await ask(tester, 'Remind me to call Ruth');
      expect(app.read(waitingCardsProvider), hasLength(1));
      app.read(routerProvider).go('/today');
      await tester.pumpAndSettle();
      expect(find.text('7 things need you today.'), findsOne);
      await tap(tester, find.text('Create task'));
      await press(tester, 'Cancel');
      expect(app.read(waitingCardsProvider), isEmpty);
    });

    testWidgets('sums up a record and says why something was done', (
      tester,
    ) async {
      await openApp(
        tester,
        '/assistant?about=lead&id=lead-1',
        demo: readDemo(),
        height: 2000,
      );
      expect(find.textContaining('About: '), findsOne);
      await tap(tester, find.text('Summarise this lead'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.textContaining('Here is what is known'), findsOne);
      expect(find.textContaining('Score:'), findsOne);
      await ask(tester, 'Why did this happen?');
      expect(find.textContaining('Tapish'), findsWidgets);
    });

    testWidgets('an answer is copied and rated', (tester) async {
      final demo = readDemo();
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await openApp(tester, '/assistant', demo: demo, height: 2000);
      await ask(tester, 'Which new leads are hot?');
      await tap(tester, find.text('Copy'));
      expect(copied, isNot(contains('[[')));
      expect(copied, contains('score 89'));
      await tap(tester, find.text('Good'));
      expect(one(demo, SyncTable.chatMessages)['rating'], 1);
      await tap(tester, find.text('Not good'));
      await tap(tester, find.text('The facts are wrong'));
      await tap(tester, find.text('Send').last);
      final rated = one(demo, SyncTable.chatMessages);
      expect(rated['rating'], -1);
      expect(rated['rating_reasons'], ['facts']);
      expect(rated['shared'], false);
      await tap(tester, find.text('Not good'));
      expect(one(demo, SyncTable.chatMessages)['rating'], isNull);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('conversations are found, renamed, deleted and cleared', (
      tester,
    ) async {
      await openApp(tester, '/assistant', demo: readDemo(), height: 2000);
      await ask(tester, 'Which new leads are hot?');
      await tap(tester, find.text('New conversation'));
      await ask(tester, 'Which sources win most?');
      await tap(tester, find.text('History'));
      expect(find.textContaining('2 messages'), findsNWidgets(2));
      await tester.enterText(find.byType(TextField).first, 'sources');
      await tester.pumpAndSettle();
      expect(find.text('Which new leads are hot?'), findsNothing);
      await tap(tester, byTooltip('Rename Which sources win most?'));
      await tester.enterText(find.byType(TextField).last, 'My sources');
      await press(tester, 'Save');
      await tap(tester, byTooltip('Delete My sources'));
      expect(find.text('No conversation has this in its title.'), findsOne);
      await tap(tester, find.text('Undo'));
      expect(find.text('My sources'), findsOne);
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pumpAndSettle();
      await press(tester, 'Clear history');
      expect(find.textContaining('removes 2 conversations'), findsOne);
      await press(tester, 'Delete all');
      expect(find.textContaining('No conversations yet'), findsOne);
      await tap(tester, find.text('New conversation'));
      await tap(tester, find.text('About'));
      expect(find.text('What it never does'), findsOne);
    });
  });

  group('with the server', () {
    Future<(ProviderContainer, DemoServer)> open(
      WidgetTester tester,
      _Server Function(DemoServer demo) server, {
      int used = 0,
    }) async {
      final demo = readDemo();
      final app = await openApp(
        tester,
        '/assistant',
        demo: demo,
        assistant: server(demo),
        ai: _Ai(demo, used: used),
        height: 2000,
      );
      return (app, demo);
    }

    testWidgets('it looks things up on the device and shows the answer', (
      tester,
    ) async {
      late _Server server;
      await open(
        tester,
        (demo) => server = _Server(
          demo,
          const [
            AssistantStage(writing: false),
            AssistantLooks('task', [Lookup('a', 'find_leads', {})]),
          ],
          second: const [
            AssistantStage(writing: true),
            AssistantText('You have'),
            AssistantDone(),
          ],
        )..answers = stores(demo, 'You have **many** leads.'),
      );
      expect(find.text('Assistant'), findsWidgets);
      await ask(tester, 'How many leads?');
      final found = server.results!['a']! as Json;
      expect(found['total'], greaterThan(3));
      expect('$found', isNot(contains('@')));
      expect(find.textContaining('You have many leads.'), findsOne);
      expect(find.text('WRITTEN BY AI'), findsOne);
    });

    testWidgets('a move is out of date when the lead moved on', (tester) async {
      final (_, demo) = await open(
        tester,
        (demo) => _Server(demo, const [AssistantDone()])
          ..answers = stores(
            demo,
            'Here it is.',
            card: {
              'kind': 'stage',
              'about': {'kind': 'lead', 'id': 'lead-1', 'title': 'Clinic'},
              'fields': {'stage': 'proposal'},
              'before': {'stage': 'won'},
            },
          ),
      );
      await ask(tester, 'Move the clinic lead');
      await press(tester, 'Move lead');
      expect(find.textContaining('This changed after'), findsOne);
      expect(one(demo, SyncTable.chatCards)['state'], 'outdated');
    });

    testWidgets('a refusal and a failure keep the question', (tester) async {
      late _Server server;
      await open(
        tester,
        (demo) => server = _Server(demo, const [AssistantFailed('refused')]),
      );
      await ask(tester, 'Something odd');
      expect(find.text('Something odd'), findsOne);
      expect(find.textContaining('I can’t help with that one'), findsOne);
      expect(server.asked, hasLength(1));
    });

    testWidgets('asking again uses the same question', (tester) async {
      late _Server server;
      await open(
        tester,
        (demo) => server = _Server(demo, const [AssistantFailed('error')]),
      );
      await ask(tester, 'Hello');
      expect(find.textContaining('isn’t available right now'), findsOne);
      await press(tester, 'Try again');
      expect(server.asked, hasLength(2));
      expect(server.asked.toSet(), hasLength(1));
    });

    testWidgets('a lost connection waits for the stored answer', (
      tester,
    ) async {
      late _Server server;
      final (app, demo) = await open(
        tester,
        (demo) =>
            server = _Server(demo, const [AssistantStage(writing: true)])
              ..cutsOff = true,
      );
      await tester.enterText(find.byType(TextField).last, 'Hello');
      await tester.pump();
      await tester.tap(find.byType(TapishButton).last);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.textContaining('Connection lost'), findsOne);
      stores(demo, 'There it is.')(server._chat!);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(find.textContaining('There it is.'), findsOne);
      expect(app.read(chatMessagesProvider).value, hasLength(1));
    });

    testWidgets('it can be stopped', (tester) async {
      late _Server server;
      await open(
        tester,
        (demo) =>
            server = _Server(demo, const [AssistantStage(writing: false)])
              ..holds = Completer(),
      );
      await tester.enterText(find.byType(TextField).last, 'Hello');
      await tester.pump();
      await tester.tap(find.byType(TapishButton).last);
      for (var i = 0; i < 70; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('Thinking…'), findsOne);
      expect(find.textContaining(' s'), findsWidgets);
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(server.stopped, isTrue);
      expect(find.textContaining('You stopped this one'), findsOne);
      server.holds!.complete();
      await tester.pump(const Duration(minutes: 3));
    });

    testWidgets('few messages left are counted, and none closes the input', (
      tester,
    ) async {
      await open(tester, (demo) => _Server(demo, const []), used: 64);
      expect(find.text('16 of 80 messages left this month.'), findsOne);
      await tester.pumpWidget(const SizedBox());
      await open(tester, (demo) => _Server(demo, const []), used: 80);
      expect(find.textContaining('used all 80 assistant messages'), findsOne);
      expect(find.byType(TextField), findsNothing);
    });
  });
}
