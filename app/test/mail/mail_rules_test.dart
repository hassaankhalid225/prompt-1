import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/sync/domain/starter_mail.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/demo/data/demo_server.dart';
import 'package:tapish/features/mail/data/memory_mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/compose.dart';

import '../helpers.dart';

/// The demo's server with a clock that the test turns.
class _World {
  _World() {
    demo = readDemo(now: now);
    demo.backend.restoreStarters(DemoServer.workspace);
    mail = MemoryMail(demo.backend, demo.rows, now: () => now)..learn();
  }

  // A Monday morning.
  DateTime now = DateTime.utc(2027, 3, 1, 9);
  late final DemoServer demo;
  late final MemoryMail mail;

  Map<String, Map<String, Object?>> rows(SyncTable table) =>
      demo.backend.tables[table]!;

  List<Message> of(String lead) => [
    for (final MapEntry(:key, :value) in rows(SyncTable.messages).entries)
      if (value['lead_id'] == lead) Message(key, value),
  ];

  String write(Map<String, Object?> fields) {
    final id = 'new-${rows(SyncTable.messages).length}';
    demo.backend.serverWrites(SyncTable.messages, id, DemoServer.workspace, {
      'direction': 'out',
      'status': 'draft',
      'subject': 'Hello',
      'body': 'A few words.',
      ...fields,
    });
    return id;
  }

  void go(Duration time) {
    now = now.add(time);
    mail.tick(now);
  }

  Sequence sequence(String starter) {
    final found = rows(SyncTable.sequences).entries
        .firstWhere((e) => e.value['starter'] == starter);
    return Sequence(found.key, found.value);
  }

  SequenceStart start(
    String starter, {
    String? lead,
    String? client,
    String email = 'amelia@hollinhome.example',
    String name = 'Amelia Clarke',
  }) => SequenceStart(
    workspaceId: DemoServer.workspace,
    sequenceId: sequence(starter).id,
    leadId: lead,
    clientId: client,
    email: email,
    name: name,
  );
}

void main() {
  test('the starters are the ones of the database', () {
    final sql = File(
      '../supabase/migrations/20261231000008_mail_and_sequences.sql',
    ).readAsStringSync();
    for (final mail in starterEmails) {
      expect(sql, contains("'${mail.$1}'"));
      expect(sql, contains(mail.$3));
    }
    for (final q in starterSequences) {
      expect(sql, contains("('${q.$1}', '${q.$2}', '${q.$3}', '${q.$4}')"));
      expect(stepsOf(q.$4), isNotEmpty);
    }
  });

  test(
    'a first email needs a look and a reason, then goes after a moment',
    () //
    async {
      final w = _World();
      final id = w.write({
        'lead_id': 'lead-14',
        'other_email': 'new@somebody.example',
      });
      expect((await w.mail.send(id)).refused, 'review');
      expect((await w.mail.send(id, confirmed: true)).refused, 'why');
      final sent = await w.mail.send(
        id,
        confirmed: true,
        why: WriteReason.asked,
      );
      expect(sent.refused, isNull);
      expect(w.rows(SyncTable.messages)[id]!['status'], 'queued');
      // It can be stopped while it waits, and is a draft again.
      expect(await w.mail.stop(id), isTrue);
      expect(w.rows(SyncTable.messages)[id]!['status'], 'draft');
      await w.mail.send(id, confirmed: true, why: WriteReason.asked);
      w.go(const Duration(minutes: 1));
      final gone = Message(id, w.rows(SyncTable.messages)[id]!);
      expect(gone.status, MailStatus.sent);
      expect(gone.simulated, isTrue);
      expect(await w.mail.stop(id), isFalse);
    },
  );

  test('what must not be sent is refused with its reason', () async {
    final w = _World();
    Future<String?> refused(
      Map<String, Object?> fields, {
      DateTime? at,
    }) async => (await w.mail.send(
      w.write({
        'lead_id': 'lead-4',
        'other_email': 'amelia@hollinhome.example',
        ...fields,
      }),
      at: at,
    )).refused;
    expect(await refused({'other_email': 'nobody'}), 'noAddress');
    expect(await refused({'subject': ' '}), 'noSubject');
    expect(await refused({'body': ''}), 'noMessage');
    expect(await refused({'body': 'See [[the date]]'}), 'fillIn');
    expect(await refused({'body': 'Dear {{client.nothing}}'}), 'missing');
    expect(await refused({}, at: DateTime(2020)), 'badTime');
    expect(await refused({'lead_id': 'lead-1'}), 'marketplace');
    w.demo.backend.serverWrites(
      SyncTable.suppressions,
      's',
      DemoServer.workspace,
      {'email': 'amelia@hollinhome.example', 'reason': 'askedToStop'},
    );
    expect(await refused({}), 'blocked');
    expect((await w.mail.send('nothing')).refused, 'gone');
  });

  test('a sequence sends on its days and stops when the client answers', () //
  async {
    final w = _World();
    final start = w.start('afterProposal', lead: 'lead-4');
    final plan = await w.mail.preview(start);
    expect(plan.refused, isNull);
    final mails = plan.steps.where((s) => s.kind == StepKind.email).toList();
    expect(mails.map((s) => s.asks), everyElement(isNull));
    expect(mails.first.body, startsWith('Hi Amelia,'));
    expect(mails.first.day, DateTime(2027, 3, 3));
    expect((await w.mail.start(start)).refused, isNull);

    List<Message> automatic() =>
        w.of('lead-4').where((m) => m.enrolmentId != null).toList();
    w.go(const Duration(days: 1));
    expect(automatic(), isEmpty);
    w.go(const Duration(days: 1, hours: 2));
    // It waits, so that a person can stop it.
    expect(automatic().single.status, MailStatus.queued);
    w.go(const Duration(minutes: 11));
    expect(automatic().single.status, MailStatus.sent);

    w.mail.receive(
      workspaceId: DemoServer.workspace,
      email: 'amelia@hollinhome.example',
      body: 'Yes, let us start.',
      leadId: 'lead-4',
    );
    w.go(const Duration(days: 30));
    expect(automatic(), hasLength(1));
    final ended = w
        .rows(SyncTable.enrolments)
        .values
        .firstWhere((e) => e['lead_id'] == 'lead-4');
    expect((ended['state'], ended['reason']), ('stopped', 'replied'));
  });

  test('a text that asks goes on after a yes, and after it is left out', () //
  async {
    final w = _World();
    Map<String, Object?> held() => w.rows(SyncTable.enrolments)['enrolment-1']!;
    final m = w.of('lead-5').singleWhere((m) => m.status == MailStatus.review);
    expect(held()['state'], 'review');
    expect((await w.mail.send(m.id, confirmed: true)).refused, isNull);
    expect(held()['state'], 'running');
    expect(held()['position'], 5);
    expect(await w.mail.skip(m.id), isFalse);

    final other = _World();
    expect(await other.mail.skip(m.id), isTrue);
    final after = other.rows(SyncTable.enrolments)['enrolment-1']!;
    expect(after['state'], 'running');
  });

  test('the Free plan runs one sequence at a time', () async {
    final w = _World();
    expect(
      (await w.mail.start(w.start('afterProposal', lead: 'lead-4'))).refused,
      isNull,
    );
    w.demo.rows.tables['entitlements']!.first.addAll({
      'paid_plan': 'free',
      'trial_ends_at': '2020-01-01T00:00:00Z',
    });
    final leads = w.rows(SyncTable.leads);
    final free = leads.entries.firstWhere(
      (l) =>
          l.key != 'lead-4' &&
          l.value['marketplace'] == null &&
          const {'fresh', 'contacted'}.contains(l.value['stage']),
    );
    final other = await w.mail.start(w.start('afterCall', lead: free.key));
    expect(other.refused, 'plan');
  });

  test('a sequence can be paused, taken up again and removed', () async {
    final w = _World();
    await w.mail.start(w.start('afterProposal', lead: 'lead-4'));
    final id = w
        .rows(SyncTable.enrolments)
        .entries
        .firstWhere((e) => e.value['lead_id'] == 'lead-4')
        .key;
    expect(await w.mail.change(id, 'pause'), isTrue);
    w.go(const Duration(days: 9));
    expect(w.of('lead-4').where((m) => m.enrolmentId == id), isEmpty);
    expect(await w.mail.change(id, 'resume'), isTrue);
    expect(await w.mail.change(id, 'remove'), isTrue);
    expect(w.rows(SyncTable.enrolments)[id]!['state'], 'stopped');
  });

  test(
    'no sequence for a marketplace, a closed lead or a blocked address',
    () //
    async {
      final w = _World();
      Future<String?> refused(SequenceStart start) async =>
          (await w.mail.start(start)).refused;
      expect(
        await refused(w.start('afterProposal', lead: 'lead-1')),
        'marketplace',
      );
      expect(await refused(w.start('afterProposal', lead: 'lead-14')), 'ended');
      expect(
        await refused(
          w.start(
            'afterProposal',
            lead: 'lead-4',
            email: 'reception@limdental.example',
          ),
        ),
        'blocked',
      );
    },
  );

  test('a template keeps what is not known', () {
    expect(
      fillKnown(
        'Hi {{client.first_name}}, {{ my.name }} of {{my.business_name}}',
        name: 'Amelia Clarke',
        myName: 'Lena Fischer',
        business: '',
      ),
      'Hi Amelia, Lena Fischer of {{my.business_name}}',
    );
  });

  test('drafts and what waits come first', () {
    Message m(String id, String status, String at) =>
        Message(id, {'status': status, 'happened_at': at});
    expect(
      sortMessages([
        m('a', 'sent', '2027-01-03T00:00:00Z'),
        m('b', 'draft', '2027-01-01T00:00:00Z'),
        m('c', 'received', '2027-01-04T00:00:00Z'),
      ]).map((m) => m.id),
      ['b', 'c', 'a'],
    );
  });
}
