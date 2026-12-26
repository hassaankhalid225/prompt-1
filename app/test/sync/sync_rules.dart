import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/data/sync_engine.dart';
import 'package:tapish/core/sync/domain/starter_texts.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// One device: its database and its engine.
class Device {
  Device(SyncServer server, this.workspace)
    : store = LocalStore(NativeDatabase.memory()) {
    engine = SyncEngine(workspaceId: workspace, store: store, server: server);
    addTearDown(() async {
      await engine.close();
      await store.close();
    });
  }

  final String workspace;
  final LocalStore store;
  late final SyncEngine engine;

  Future<List<LocalRecord>> records([SyncTable table = SyncTable.leads]) =>
      store.watch(workspace, table).first;
  Future<Object?> field(String name) async =>
      (await records()).single.fields[name];
  Future<List<OutboxData>> outbox() => store.watchOutbox(workspace).first;
  Future<String> addLead(String title) =>
      store.insertRecord(workspace, SyncTable.leads, {'title': title});
  Future<void> edit(String id, Map<String, Object?> fields) =>
      store.updateRecord(SyncTable.leads, id, fields);
}

/// The rules of sync seen from the devices of two people in one workspace.
/// [connect] signs in the first or the second person on a new device.
void syncRules(Future<Device> Function({bool second}) connect) {
  test('a lead and its note made offline reach the other person', () async {
    final ana = await connect();
    final mia = await connect(second: true);
    final id = await ana.addLead('Bakery site');
    await ana.store.insertRecord(ana.workspace, SyncTable.notes, {
      'lead_id': id,
      'body': 'Called Rosa',
    });
    expect((await ana.records()).single.waiting, isTrue);
    await ana.engine.sync();
    expect((await ana.records()).single.waiting, isFalse);
    await mia.engine.sync();
    expect(await mia.field('title'), 'Bakery site');
    expect(
      (await mia.records(SyncTable.notes)).single.fields['body'],
      'Called Rosa',
    );
  });

  test(
    'a client, its person and a task made offline reach the other',
    () async {
      final ana = await connect();
      final mia = await connect(second: true);
      final id = await ana.addLead('Bakery site');
      final client = await ana.store.insertRecord(
        ana.workspace,
        SyncTable.clients,
        {
          'name': 'Rosa Bakery',
          'won_from': id,
          'tags': <String>['food'],
        },
      );
      await ana.store.insertRecord(ana.workspace, SyncTable.contacts, {
        'client_id': client,
        'name': 'Rosa',
        'email': 'rosa@bakery.example',
        'is_primary': true,
      });
      await ana.store.insertRecord(ana.workspace, SyncTable.tasks, {
        'title': 'Send the plan',
        'lead_id': id,
        'due_on': '2027-01-20',
        'due_at': '10:00',
        'time_zone': 'Europe/Rome',
        'next_step': true,
      });
      await ana.edit(id, {
        'stage': 'won',
        'stage_at': DateTime.now().toUtc().toIso8601String(),
        'won_minor': 90000,
        'won_currency': 'EUR',
        'client_id': client,
      });
      await ana.engine.sync();
      expect(await ana.outbox(), isEmpty);
      await mia.engine.sync();
      expect(await mia.field('client_id'), client);
      expect(await mia.field('won_minor'), 90000);
      final got = (await mia.records(SyncTable.clients)).single.fields;
      expect(got['name'], 'Rosa Bakery');
      expect(got['tags'], ['food']);
      expect(
        (await mia.records(SyncTable.contacts)).single.fields['email'],
        'rosa@bakery.example',
      );
      expect(
        (await mia.records(SyncTable.tasks)).single.fields['due_on'],
        '2027-01-20',
      );
    },
  );

  test('edits to different fields are both kept', () async {
    final ana = await connect();
    final mia = await connect(second: true);
    final id = await ana.addLead('Bakery site');
    await ana.engine.sync();
    await mia.engine.sync();
    await ana.edit(id, {'title': 'Bakery website'});
    await mia.edit(id, {'client_name': 'Rosa'});
    await ana.engine.sync();
    await mia.engine.sync();
    await ana.engine.sync();
    for (final device in [ana, mia]) {
      expect(await device.field('title'), 'Bakery website');
      expect(await device.field('client_name'), 'Rosa');
    }
  });

  test('the change that arrives later wins on both devices', () async {
    final ana = await connect();
    final mia = await connect(second: true);
    final id = await ana.addLead('Bakery site');
    await ana.engine.sync();
    await mia.engine.sync();
    await ana.edit(id, {'title': 'From Ana'});
    await mia.edit(id, {'title': 'From Mia'});
    await mia.engine.sync();
    await ana.engine.sync();
    await mia.engine.sync();
    expect(await ana.field('title'), 'From Ana');
    expect(await mia.field('title'), 'From Ana');
  });

  test('a fetched change does not hide an edit that still waits', () async {
    final ana = await connect();
    final mia = await connect(second: true);
    final id = await ana.addLead('Bakery site');
    await ana.engine.sync();
    await mia.engine.sync();
    await mia.edit(id, {'title': 'From Mia', 'client_name': 'Rosa'});
    await mia.engine.sync();
    await ana.edit(id, {'title': 'From Ana'});
    await ana.engine.sync();
    expect(await ana.field('title'), 'From Ana');
    expect(await ana.field('client_name'), 'Rosa');
  });

  test('a refused edit goes back and waits for a decision', () async {
    final ana = await connect();
    final id = await ana.addLead('Bakery site');
    await ana.engine.sync();
    await ana.edit(id, {'title': ''});
    expect(await ana.field('title'), '');
    await ana.engine.sync();
    expect(await ana.field('title'), 'Bakery site');
    final entry = (await ana.outbox()).single;
    expect(entry.refusal, RefusalReason.valueNotAllowed);
    expect((await ana.store.watchCount(ana.workspace).first).problems, 1);
    // It is not sent again by itself, and other changes go on.
    await ana.edit(id, {'client_name': 'Rosa'});
    await ana.engine.sync();
    expect(await ana.field('client_name'), 'Rosa');
    // Trying again asks the server again, with the same result here.
    await ana.store.tryAgain(entry.seq);
    await ana.engine.sync();
    expect((await ana.outbox()).single.refusal, RefusalReason.valueNotAllowed);
    await ana.store.discard(entry.seq);
    expect(await ana.outbox(), isEmpty);
  });

  test('a refused new record keeps its edits until it is dropped', () async {
    final ana = await connect();
    final id = await ana.addLead('');
    await ana.engine.sync();
    expect(await ana.records(), isEmpty);
    final entry = (await ana.outbox()).single;
    expect(entry.recordId, id);
    await ana.store.discard(entry.seq);
    expect(await ana.outbox(), isEmpty);
    expect(await ana.records(), isEmpty);
  });

  test('a deleted lead leaves both devices and can come back', () async {
    final ana = await connect();
    final mia = await connect(second: true);
    // Made and deleted before the first sync.
    final id = await ana.addLead('Bakery site');
    await ana.store.deleteRecord(SyncTable.leads, id);
    expect(await ana.records(), isEmpty);
    await ana.edit(id, {'deleted_at': null});
    await ana.engine.sync();
    await mia.engine.sync();
    expect(await mia.records(), hasLength(1));
    await ana.store.deleteRecord(SyncTable.leads, id);
    await mia.edit(id, {'title': 'Late edit'});
    await ana.engine.sync();
    await mia.engine.sync();
    expect(await mia.records(), isEmpty);
    expect((await mia.outbox()).single.refusal, RefusalReason.recordDeleted);
  });

  test('a person is never in conflict with themselves', () async {
    final ana = await connect();
    final id = await ana.addLead('One');
    await ana.engine.sync();
    await ana.edit(id, {'title': 'Two'});
    // The first edit is on its way when the next one is made.
    final sending = ana.engine.sync();
    await ana.edit(id, {'title': 'Three'});
    await sending;
    await ana.engine.sync();
    expect(await ana.field('title'), 'Three');
    expect(await conflictsOf(ana), 0);
  });

  test('each of two people gets a notice and closes only their own', () async {
    final ana = await connect();
    final mia = await connect(second: true);
    final id = await ana.addLead('One');
    await ana.engine.sync();
    await mia.engine.sync();
    await ana.edit(id, {'title': 'Two'});
    await mia.edit(id, {'title': 'Three'});
    await ana.engine.sync();
    await mia.engine.sync();
    await ana.engine.sync();
    final notice = (await ana.store.watchConflicts(ana.workspace).first).single;
    expect(notice.title, 'Three');
    expect(notice.fields['lost_value'], 'Two');
    expect(notice.fields['kept_value'], 'Three');
    expect(notice.fields['lost_at'], isNotNull);
    await ana.store.updateRecord(SyncTable.conflicts, notice.id, {
      'closed_at': '2026-12-25T10:00:00Z',
    });
    // Closing is no work that could be lost.
    expect(await ana.store.countUnsent(ana.workspace), 0);
    await ana.engine.sync();
    expect(await ana.outbox(), isEmpty);
    final hers = await mia.store.watchConflicts(mia.workspace).first;
    expect(hers.single.id, isNot(notice.id));
    expect(hers.single.fields['closed_at'], isNull);
  });

  test(
    'two devices of one person give one notice, also for a budget',
    () async {
      final phone = await connect();
      final laptop = await connect();
      final id = await phone.addLead('One');
      await phone.engine.sync();
      await laptop.engine.sync();
      await phone.edit(id, {'value_minor': 100, 'value_currency': 'USD'});
      await laptop.edit(id, {'value_minor': 200, 'value_currency': 'EUR'});
      await phone.engine.sync();
      await laptop.engine.sync();
      await phone.engine.sync();
      final notice =
          (await phone.store.watchConflicts(phone.workspace).first).single;
      expect(notice.fields['field'], 'value');
      expect(notice.fields['lost_value'], {'minor': 100, 'currency': 'USD'});
    },
  );

  Map<String, Object?> paragraph(String id, String text) => {
    'id': id,
    'part': 'other',
    'text': text,
    'ai': true,
    'checked': true,
  };
  String words(LocalRecord draft) => [
    for (final p in draft.fields['paragraphs']! as List<Object?>)
      (p! as Map<String, Object?>)['text'],
  ].join('|');

  test('a draft and its versions reach the other person', () async {
    final ana = await connect();
    final mia = await connect(second: true);
    final lead = await ana.addLead('Bakery site');
    await ana.store.putRecord(ana.workspace, SyncTable.drafts, lead, {
      'paragraphs': [paragraph('a', 'Hello')],
      'made': 'person',
    });
    for (final text in ['Hello', 'Hello again']) {
      await ana.store.insertRecord(ana.workspace, SyncTable.draftVersions, {
        'draft_id': lead,
        'made': 'person',
        'paragraphs': [paragraph('a', text)],
        'brief': const <String, Object?>{},
        'made_at': '2026-12-26T10:00:00Z',
      });
    }
    await ana.engine.sync();
    expect(await ana.outbox(), isEmpty);
    await mia.engine.sync();
    final draft = (await mia.records(SyncTable.drafts)).single;
    expect(draft.id, lead);
    expect(words(draft), 'Hello');
    final first =
        (draft.fields['paragraphs']! as List<Object?>).single!
            as Map<String, Object?>;
    // A device cannot say that the AI wrote a text or that it was checked.
    expect((first['ai'], first['checked']), (false, false));
    expect([
      for (final version in await mia.records(SyncTable.draftVersions))
        version.fields['number'],
    ], unorderedEquals([1, 2]));
  });

  test('two texts of one draft are both kept', () async {
    final ana = await connect();
    final mia = await connect(second: true);
    final lead = await ana.addLead('Bakery site');
    Future<void> writes(Device device, String text) =>
        device.store.putRecord(device.workspace, SyncTable.drafts, lead, {
          'paragraphs': [paragraph('a', text)],
          'made': 'person',
        });
    await writes(ana, 'First');
    await ana.engine.sync();
    await mia.engine.sync();
    await writes(ana, 'From Ana');
    await writes(mia, 'From Mia');
    await mia.engine.sync();
    await ana.engine.sync();
    await mia.engine.sync();
    for (final device in [ana, mia]) {
      expect(
        words((await device.records(SyncTable.drafts)).single),
        'From Ana',
      );
      final kept = (await device.records(SyncTable.draftVersions)).single;
      expect(kept.fields['made'], 'kept');
      expect(words(kept), 'From Mia');
    }
  });

  test(
    'a workspace starts with the starter texts, and may change them',
    () async {
      final ana = await connect();
      final mia = await connect(second: true);
      await ana.engine.sync();
      final starters = [
        for (final text in await ana.records(SyncTable.templates))
          if (text.fields['kind'] != 'email') text,
      ];
      expect(
        {for (final text in starters) text.fields['name']: text.fields['body']},
        {for (final text in starterTexts) text.name: text.body},
      );
      await ana.store.updateRecord(SyncTable.templates, starters.first.id, {
        'name': 'Mine',
      });
      await ana.store.deleteRecord(SyncTable.templates, starters.last.id);
      await ana.store.insertRecord(ana.workspace, SyncTable.templates, {
        'kind': 'snippet',
        'name': 'Hours',
        'body': 'I answer within a day.',
        'tags': ['hours'],
        'shared': true,
      });
      await ana.engine.sync();
      expect(await ana.outbox(), isEmpty);
      await mia.engine.sync();
      final names = [
        for (final text in await mia.records(SyncTable.templates))
          if (text.fields['kind'] != 'email') text.fields['name'],
      ];
      expect(names, containsAll(['Mine', 'Hours']));
      expect(names, hasLength(starterTexts.length));
    },
  );
}

/// How many conflicts the server recorded. Set by each test file.
late Future<int> Function(Device device) conflictsOf;
