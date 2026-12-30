import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/studio/data/memory_ai.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

import '../helpers.dart';
import 'studio_test.dart' show button, editor, tap, watchClipboard;

/// The sample server, with an AI that a test speaks for.
class SpokenAi extends MemoryAi {
  SpokenAi(super._backend, super._rows);

  Stream<AiEvent> Function(String leadId)? onDraft;
  Stream<AiEvent> Function(AiChange change, {required bool useDraft})? onChange;
  AiEvent checked = const AiDone();
  AiEvent readAnswer = const AiDone();
  String? blocked;
  bool sample = false;
  int used = 3;
  int reads = 0;
  bool byGrok = false;

  @override
  Future<AiState> state(String workspaceId) async => AiState(
    plan: 'pro',
    sample: sample,
    resets: DateTime.utc(2027),
    limits: const {'readings': 500, 'drafts': 40, 'messages': 80},
    used: {'drafts': used},
    blocked: blocked,
    byGrok: byGrok,
  );

  @override
  Stream<AiEvent> draft(String leadId, Brief brief) =>
      onDraft?.call(leadId) ?? super.draft(leadId, brief);

  @override
  Stream<AiEvent> change(
    String leadId,
    AiChange change, {
    bool useDraft = false,
  }) => onChange!(change, useDraft: useDraft);

  @override
  Future<AiEvent> check(String leadId) async => checked;

  @override
  Future<AiEvent> read(String leadId) async {
    reads++;
    return readAnswer;
  }
}

void main() {
  late SampleAuth auth;
  late MemoryRows rows;
  late MemoryBackend backend;
  late MemoryServer server;
  late SpokenAi ai;

  setUp(() async {
    auth = SampleAuth();
    await auth.sendCode('ana@example.com');
    await auth.signInWithCode('ana@example.com', SampleAuth.code);
    rows = MemoryRows(() => auth.account?.id);
    backend = MemoryBackend();
    server = backend.signIn(auth.account!.id);
    ai = SpokenAi(backend, rows);
  });

  /// Opens the app with one lead and one skill, in the studio of the lead.
  Future<(ProviderContainer, String)> open(
    WidgetTester tester, {
    Map<String, Object?> lead = const {},
    double width = 390,
    double height = 1600,
    bool skill = true,
    Stream<bool>? online,
    Future<bool> Function(Uri address)? openLink,
  }) async {
    final app = await openApp(
      tester,
      '/leads',
      width: width,
      height: height,
      auth: auth,
      rows: rows,
      sync: server,
      ai: ai,
      online: online,
      openLink: openLink,
    );
    if (skill) {
      await app.read(myWorkspaceProvider.notifier).addFact(FactKind.skill, {
        'name': 'Flutter',
      });
    }
    final id = await app.read(leadChangesProvider)!.add({
      'title': 'Booking app for a clinic',
      'description':
          'We need a booking app for three clinics. Patients pick a time.',
      ...lead,
    });
    app.read(routerProvider).go('/leads/$id/proposal');
    await tester.pumpAndSettle();
    return (app, id);
  }

  Map<String, Object?> draftOf(String id) =>
      backend.tables[SyncTable.drafts]![id]!;

  /// The server stores a draft of the AI with one claim.
  void stores(String lead, String text, {String? flag, bool checked = true}) {
    final workspace =
        backend.tables[SyncTable.leads]![lead]!['workspace_id']! as String;
    backend.serverWrites(SyncTable.drafts, lead, workspace, {
      'lead_id': lead,
      'paragraphs': [
        DraftParagraph(
          id: 'p1',
          text: text,
          ai: true,
          checked: checked,
        ).toJson(),
      ],
      'made': 'ai',
      'brief': const <String, Object?>{},
      'brief_used': const <String, Object?>{},
      'openings': const <String, Object?>{},
      'claims': [
        if (flag != null)
          {
            'id': 'c1',
            'words': flag,
            'kind': 'number',
            'state': 'notInProfile',
          },
      ],
      'checked_text': checked ? text : null,
      'decisions': const <String, Object?>{},
    });
  }

  testWidgets('AI is asked for once, and only then a draft is written', (
    tester,
  ) async {
    final (app, id) = await open(tester);
    await tap(tester, find.text('Turn on AI help'));
    expect(find.text('Turn on AI help?'), findsOne);
    await tap(tester, find.text('Not now'));
    expect(backend.tables[SyncTable.drafts], isEmpty);

    await tap(tester, find.text('Turn on AI help'));
    await tap(tester, find.text('Turn on AI help').last);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(app.read(myWorkspaceProvider).value!.aiHelp, isTrue);
    expect(
      tester.widget<TextField>(editor).controller!.text,
      contains('Booking app for a clinic'),
    );
    expect(draftOf(id)['made'], 'sample');
    expect(find.text('37 of 40 AI drafts left this month'), findsOne);
  });

  Future<void> allow(WidgetTester tester, ProviderContainer app) async {
    final change = app.read(myWorkspaceProvider.notifier);
    await change.setPerson({'ai_help': true});
    await change.setWorkspace({'ai_help': true});
    expect(app.read(myWorkspaceProvider).value!.aiHelp, isTrue);
    await tester.pumpAndSettle();
  }

  testWidgets('a test server names the company that really gets the text', (
    tester,
  ) async {
    ai.byGrok = true;
    await open(tester);
    await tap(tester, find.text('Turn on AI help'));
    expect(find.textContaining('to xAI, the company'), findsOne);
    expect(find.textContaining('Anthropic'), findsNothing);
  });

  testWidgets('a draft arrives, and its flag stops the copy until decided', (
    tester,
  ) async {
    final (app, _) = await open(tester, width: 1280);
    await allow(tester, app);
    final go = StreamController<AiEvent>();
    late String lead;
    ai.onDraft = (id) {
      lead = id;
      return go.stream;
    };
    await tester.tap(find.text('Write a draft'));
    await tester.pump(const Duration(milliseconds: 100));
    go.add(const AiProgress(AiStage.writing));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('Writing'), findsOne);
    await tester.pump(const Duration(seconds: 21));
    expect(find.text('This is taking longer than usual.'), findsOne);
    go.add(const AiText(['Your clinics lose time.']));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('Your clinics lose time.'), findsOne);
    expect(find.text('This is taking longer than usual.'), findsNothing);

    stores(lead, 'Your clinics lose time. I cut it by 73%.', flag: '73%');
    go.add(const AiDone());
    await tester.pump(const Duration(milliseconds: 100));
    unawaited(go.close());
    await tester.pumpAndSettle();
    expect(find.text('“73%”'), findsOne);
    expect(button(tester, 'Copy text').onPressed, isNull);
    await tap(tester, find.text('This is not about my experience'));
    expect(button(tester, 'Copy text').onPressed, isNotNull);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect((draftOf(lead)['decisions']! as Map).keys, ['c1']);
  });

  testWidgets('AI text that was never checked cannot be copied', (
    tester,
  ) async {
    final (app, id) = await open(tester, width: 1280);
    await allow(tester, app);
    ai
      ..checked = const AiFailed('provider_error')
      ..onDraft = (lead) {
        stores(lead, 'I am the best.', checked: false);
        return Stream.value(const AiDone());
      };
    await tap(tester, find.text('Write a draft'));
    expect(button(tester, 'Copy text').onPressed, isNull);
    expect(find.text('Claims could not be checked yet.'), findsWidgets);
    await tap(tester, find.text('Check now'));
    expect(
      find.textContaining('The check is not available right now.'),
      findsOne,
    );
    expect(draftOf(id)['checked_text'], isNull);
  });

  testWidgets('without an AI key a simple check still finds what is made up', (
    tester,
  ) async {
    ai.sample = true;
    final (app, id) = await open(tester, width: 1280);
    await allow(tester, app);
    await tap(tester, find.text('Write a draft'));
    expect(button(tester, 'Copy text').onPressed, isNotNull);
    final text = tester.widget<TextField>(editor).controller!.text;
    await tester.enterText(editor, '$text I made an app 73% faster.');
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('“73%”'), findsOne);
    expect(button(tester, 'Copy text').onPressed, isNull);
    await tap(tester, find.text('This is not about my experience'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(button(tester, 'Copy text').onPressed, isNotNull);
    expect((draftOf(id)['decisions']! as Map).keys, ['demo 73%']);
  });

  testWidgets('each reason of the server is explained', (tester) async {
    final (app, _) = await open(tester);
    await allow(tester, app);
    for (final (event, words) in [
      (const AiRefused('limit'), 'No AI drafts left this month'),
      (const AiRefused('too_fast'), 'That was a lot of requests'),
      (const AiRefused('running'), 'A draft is already being written'),
      (const AiFailed('refused'), 'The AI did not write a draft'),
      (const AiFailed('timed_out'), 'The draft could not be written'),
    ]) {
      ai.onDraft = (_) => Stream.value(event);
      await tap(tester, find.text('Write a draft'));
      expect(find.textContaining(words), findsOne, reason: words);
    }
  });

  testWidgets('a change over the five asks to use a draft', (tester) async {
    final (app, _) = await open(tester);
    await allow(tester, app);
    ai.onDraft = (lead) {
      stores(lead, 'Your clinics lose time.');
      return Stream.value(const AiDone());
    };
    await tap(tester, find.text('Write a draft'));
    final asked = <(Object?, bool)>[];
    ai.onChange = (change, {required useDraft}) {
      asked.add((change.json['text'], useDraft));
      return Stream.value(
        useDraft ? const AiDone() : const AiRefused('changes_used', left: 12),
      );
    };
    await tap(tester, find.text('Ask for changes'));
    await tap(tester, find.text('Shorter'));
    await tap(tester, find.text('Change it'));
    expect(find.textContaining('(12 left)'), findsOne);
    await tap(tester, find.text('Use 1 draft'));
    expect(asked, [('Shorter', false), ('Shorter', true)]);
  });

  testWidgets('an empty profile and a short lead are said before asking', (
    tester,
  ) async {
    var asked = 0;
    ai.onDraft = (_) {
      asked++;
      return const Stream.empty();
    };
    final (app, _) = await open(
      tester,
      skill: false,
      lead: {'description': 'A logo'},
    );
    await allow(tester, app);
    await tap(tester, find.text('Write a draft'));
    expect(find.text('Your profile has no skills or services yet'), findsOne);
    await app.read(myWorkspaceProvider.notifier).addFact(FactKind.skill, {
      'name': 'Logos',
    });
    await tester.pumpAndSettle();
    await tap(tester, find.text('Write a draft'));
    expect(find.text('This lead has almost no text'), findsOne);
    expect(asked, 0);
  });

  testWidgets('text typed offline waits, and is a version', (tester) async {
    final online = StreamController<bool>.broadcast();
    addTearDown(online.close);
    final (app, id) = await open(tester, online: online.stream);
    online.add(true);
    await tester.pumpAndSettle();
    online.add(false);
    await tester.pumpAndSettle();
    server.offline = true;
    await tester.enterText(editor, 'What is slow in the clinics today?');
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('Waiting to sync'), findsWidgets);
    expect(button(tester, 'Copy text').onPressed, isNotNull);
    app.read(routerProvider).go('/leads/$id');
    await tester.pumpAndSettle();

    server.offline = false;
    online.add(true);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(
      ((draftOf(id)['paragraphs']! as List).single as Map)['text'],
      'What is slow in the clinics today?',
    );
    final versions = backend.tables[SyncTable.draftVersions]!.values;
    expect(versions.map((v) => v['made']), ['person']);
    expect(versions.single['number'], 1);
  });

  testWidgets('a marketplace post opens, and the answer moves the lead', (
    tester,
  ) async {
    final copied = watchClipboard(tester);
    final opened = <Uri>[];
    final (_, id) = await open(
      tester,
      lead: {
        'marketplace': 'Upwork',
        'link': 'https://www.upwork.com/jobs/~01',
      },
      openLink: (address) async {
        opened.add(address);
        return true;
      },
    );
    await tester.enterText(editor, 'Which clinic comes first?');
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tap(tester, find.text('Copy and open the post'));
    await tap(tester, find.text('Copy anyway'));
    expect(copied.single, 'Which clinic comes first?');
    expect(opened.single.host, 'www.upwork.com');
    expect(find.text('Did you submit it on Upwork?'), findsNothing);

    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Yes, I submitted it'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    Map<String, Object?> lead() => backend.tables[SyncTable.leads]![id]!;
    expect(lead()['stage'], 'proposalSent');
    expect(draftOf(id)['submitted_at'], isNotNull);
    await tap(tester, find.text('Undo'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(lead()['stage'], 'fresh');
    expect(draftOf(id)['submitted_at'], isNull);
  });

  testWidgets('the AI settings show the month and turn AI off', (tester) async {
    final (app, _) = await open(tester);
    await allow(tester, app);
    app.read(routerProvider).go(Routes.ai);
    await tester.pumpAndSettle();
    expect(find.text('3 of 40'), findsOne);
    await tap(tester, find.text('AI help for me'));
    expect(app.read(myWorkspaceProvider).value!.aiHelp, isFalse);
  });

  testWidgets('a lead is read with AI once', (tester) async {
    final (app, id) = await open(tester);
    await allow(tester, app);
    app.read(routerProvider).go('/leads/$id');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Read with AI'));
    expect(ai.reads, 1);
    expect(find.textContaining('filled in from the text'), findsOne);
  });
}
