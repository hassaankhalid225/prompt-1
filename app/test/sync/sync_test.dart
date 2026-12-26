import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/data/sync_engine.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

import 'sync_rules.dart';

void main() {
  // Each device in a test has its own database.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late MemoryBackend backend;
  late MemoryServer server;
  late Device ana;

  setUp(() {
    backend = MemoryBackend();
    server = backend.signIn('ana');
    ana = Device(server, 'w');
    conflictsOf = (_) async =>
        backend.answers.values.expand((answer) => answer.conflicts).length;
  });

  group('rules, on the server in memory', () {
    syncRules(
      ({second = false}) async =>
          Device(backend.signIn(second ? 'mia' : 'ana'), 'w'),
    );
  });

  test('a lost answer does not apply a change twice', () async {
    await ana.addLead('Bakery site');
    server.failAfterPush.add(const ServerTrouble());
    await ana.engine.sync();
    expect(ana.engine.status.value.phase, SyncPhase.trouble);
    await ana.engine.sync();
    expect(await ana.outbox(), isEmpty);
    expect(backend.tables[SyncTable.leads]!.values.single['version'], 1);
  });

  test('an edit after a lost answer is a new change', () async {
    final id = await ana.addLead('One');
    server.failAfterPush.add(const ServerTrouble());
    await ana.engine.sync();
    await ana.edit(id, {'title': 'Two'});
    expect(await ana.outbox(), hasLength(2));
    await ana.engine.sync();
    expect(backend.tables[SyncTable.leads]![id]!['title'], 'Two');
    expect(await conflictsOf(ana), 0);
  });

  test('edits made before sending go as one change', () async {
    final id = await ana.addLead('One');
    await ana.edit(id, {'title': 'Two'});
    await ana.edit(id, {'client_name': 'Rosa'});
    final entry = (await ana.outbox()).single;
    expect(entry.toChange().kind, ChangeKind.insert);
    expect(entry.toChange().fields, {'title': 'Two', 'client_name': 'Rosa'});
  });

  test('offline is not a failed try, and nothing is lost', () async {
    server.offline = true;
    await ana.addLead('Bakery site');
    for (var i = 0; i < 6; i++) {
      await ana.engine.sync();
    }
    expect(ana.engine.status.value.phase, SyncPhase.offline);
    expect((await ana.outbox()).single.tries, 0);
    server.offline = false;
    await ana.engine.sync();
    expect(ana.engine.status.value.phase, SyncPhase.idle);
    expect(ana.engine.status.value.lastSyncedAt, isNotNull);
    expect(await ana.outbox(), isEmpty);
  });

  test('a sign-in that ran out and ended access keep the changes', () async {
    await ana.addLead('Bakery site');
    server.failBefore.add(const SignInNeeded());
    await ana.engine.sync();
    expect(ana.engine.status.value.phase, SyncPhase.signInNeeded);
    server.failBefore.add(const AccessEnded());
    await ana.engine.sync();
    expect(ana.engine.status.value.phase, SyncPhase.accessEnded);
    expect(await ana.outbox(), hasLength(1));
  });

  test('one change that breaks the server does not hold back others', () async {
    server.poison = 'Poison';
    await ana.addLead('Poison');
    await ana.addLead('Good');
    await ana.engine.sync();
    expect(backend.tables[SyncTable.leads], isEmpty);
    await ana.engine.sync();
    expect(backend.tables[SyncTable.leads]!.values.single['title'], 'Good');
    for (var i = 0; i < 3; i++) {
      await ana.engine.sync();
    }
    final count = await ana.store.watchCount('w').first;
    expect((count.waiting, count.problems), (0, 1));
    // It stays on the screen and is still tried.
    expect(await ana.records(), hasLength(2));
    server.poison = null;
    await ana.engine.sync();
    expect(await ana.outbox(), isEmpty);
  });

  test('sends at most 50 changes in one call, in order', () async {
    for (var i = 0; i < 60; i++) {
      await ana.addLead('Lead $i');
    }
    await ana.engine.sync();
    expect([for (final push in server.pushes) push.length], [50, 10]);
    expect(
      [for (final change in server.pushes.first) change.fields['title']],
      [for (var i = 0; i < 50; i++) 'Lead $i'],
    );
  });

  test('an interrupted fetch goes on where it stopped', () async {
    for (var i = 0; i < 5; i++) {
      await ana.addLead('Lead $i');
    }
    await ana.engine.sync();
    // The workspace also holds the starter texts, so the end is read off.
    final end = (await ana.store.position('w', SyncTable.leads)).since;
    final other = backend.signIn('mia')..pageSize = 2;
    final mia = Device(other, 'w');
    final position = await mia.store.position('w', SyncTable.leads);
    final page = (await other.pull('w', {SyncTable.leads: position})).single;
    await mia.store.takePage('w', SyncTable.leads, position, page);
    expect(await mia.records(), hasLength(2));
    final next = await mia.store.position('w', SyncTable.leads);
    expect((next.since, next.until, next.afterSync), (0, end, 2));
    await mia.engine.sync();
    expect(await mia.records(), hasLength(5));
  });

  test('a server whose numbers started again is read from the start', () async {
    for (var i = 0; i < 5; i++) {
      await ana.addLead('Lead $i');
    }
    await ana.engine.sync();
    backend
      ..clock = 2
      ..tables[SyncTable.leads] = {
        'new': {
          'id': 'new',
          'workspace_id': 'w',
          'title': 'After the move',
          'version': 1,
          'versions': <String, Object?>{},
          'sync_id': 1,
        },
      };
    await ana.engine.sync();
    expect([
      for (final record in await ana.records()) record.fields['title'],
    ], contains('After the move'));
  });

  test('waits longer after each failed round, then every 30 minutes', () {
    fakeAsync((async) {
      final calls = <Duration>[];
      final failing = _FailingServer(() => calls.add(async.elapsed));
      final store = _NoStore();
      final engine = SyncEngine(
        workspaceId: 'w',
        store: store,
        server: failing,
      );
      unawaited(engine.sync());
      async.elapse(const Duration(hours: 1, minutes: 20));
      expect(calls, const [
        Duration.zero,
        Duration(seconds: 5),
        Duration(seconds: 35),
        Duration(minutes: 2, seconds: 35),
        Duration(minutes: 12, seconds: 35),
        Duration(minutes: 42, seconds: 35),
        Duration(minutes: 72, seconds: 35),
      ]);
      unawaited(engine.close());
    });
  });
}

class _FailingServer implements SyncServer {
  _FailingServer(this.onCall);

  final void Function() onCall;

  @override
  Future<List<ChangeAnswer>> push(List<OutgoingChange> changes) async => [];

  @override
  Future<List<PullPage>> pull(
    String w,
    Map<SyncTable, PullPosition> wanted,
  ) async {
    onCall();
    throw const ServerTrouble();
  }

  @override
  Stream<void> changes(String workspaceId) => const Stream.empty();
}

/// An empty database that answers at once, for a test with a fake clock.
class _NoStore implements LocalStore {
  @override
  Future<List<OutboxData>> takeBatch(
    String workspaceId, {
    int size = 50,
    Set<int> except = const {},
  }) async => [];

  @override
  Future<Map<SyncTable, PullPosition>> positionsOf(
    String workspaceId,
    List<SyncTable> tables,
  ) async => {for (final table in tables) table: const PullPosition()};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
