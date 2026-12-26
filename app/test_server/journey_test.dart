// The way from a lead to a paid invoice: what the app writes and calls,
// against the real database functions, with the client on the public ones.
//   supabase/tests/run.sh flutter test test_server
import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/data/sync_engine.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/new_paper.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:uuid/uuid.dart';

import 'sync_server_test.dart' show PostgresServer, quote, sql;

class _Papers implements PapersServer {
  _Papers(this._server);

  final PostgresServer _server;

  Future<Json> _call(String expression) async =>
      (await _server.call(expression))! as Json;

  @override
  Future<SentPaper> send(String paperId, Json details) async => SentPaper(
    await _call(
      'public.send_paper(${quote(paperId)}, ${quote(jsonEncode(details))})',
    ),
  );

  @override
  Future<String?> change(
    String paperId,
    PaperAction action, [
    Json details = const {},
  ]) async =>
      (await _call(
            'public.change_paper(${quote(paperId)}, ${quote(action.stored)}, '
            '${quote(jsonEncode(details))})',
          ))['refused']
          as String?;

  @override
  Future<String?> key(String paperId) async =>
      (await _call(
            "public.change_paper(${quote(paperId)}, 'link', '{}')",
          ))['key']
          as String?;

  @override
  Future<PortalState> portal(String clientId, String action) =>
      throw UnimplementedError();
  @override
  Uri? signedCopy(String key) => null;
  @override
  Json? record(String paperId) => null;
}

class _Rows extends Fake implements RowServer;

/// What a page without a sign-in calls.
Future<Json> _visitor(String expression) async =>
    jsonDecode(await sql('set role anon;\nselect $expression;')) as Json;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const uuid = Uuid();
  late Device device;
  late PaperChanges papers;
  late ProjectChanges projects;

  Future<List<T>> all<T>(
    SyncTable table,
    T Function(LocalRecord record) of,
  ) async {
    await device.engine.sync();
    final waiting = await device.store.watchOutbox(device.workspaceId).first;
    expect(waiting, isEmpty, reason: 'the server took every change');
    return [
      for (final r in await device.store.watch(device.workspaceId, table).first)
        of(r),
    ];
  }

  Future<List<Paper>> list(PaperKind kind) async => [
    for (final p in await all(SyncTable.papers, Paper.of))
      if (p.kind == kind) p,
  ];
  Future<Paper> paper(String id) async =>
      (await all(SyncTable.papers, Paper.of)).firstWhere((p) => p.id == id);

  Json details(Paper p, [Json more = const {}]) => {
    'how': 'email',
    'email': 'sara@clinic.example',
    'name': 'Sara Holt',
    'subject': 'For you',
    'body': 'Here it is: {{paper.link}}',
    'site': 'http://localhost:8123',
    'total': p.amount.minor,
    'confirmed': true,
    'why': 'business',
    ...more,
  };

  setUp(() async {
    final ana = uuid.v4();
    final workspace = uuid.v4();
    await sql('''
insert into auth.users (id) values (${quote(ana)});
set request.jwt.claim.sub = ${quote(ana)};
select public.create_workspace(${quote(workspace)}, 'Northlight');
update public.workspaces set address = '1 Long Street, Leeds' where id = ${quote(workspace)};
''');
    final server = PostgresServer(ana);
    final store = LocalStore(NativeDatabase.memory());
    device = Device(
      workspaceId: workspace,
      store: store,
      engine: SyncEngine(workspaceId: workspace, store: store, server: server),
      // The test says when it syncs.
      online: () => false,
    );
    addTearDown(device.close);
    papers = PaperChanges(device, _Papers(server), _Rows());
    projects = ProjectChanges(device);
  });

  test('from a lead to a paid invoice', () async {
    const settings = PaperSettings({});
    final lead = await device.store.insertRecord(
      device.workspaceId,
      SyncTable.leads,
      {
        'title': 'A site for the clinic',
        'source': 'typed',
        'client_name': 'Sara Holt',
        'client_company': 'Clinic Ltd',
        'client_email': 'sara@clinic.example',
      },
    );
    final content = {
      ...startContent(
        PaperKind.proposal,
        settings,
        currency: 'GBP',
        words: 'You need a site that patients can book on.',
      ),
      'items': [
        {'id': 'a', 'name': 'The site', 'qty': 1000, 'price': 200000},
      ],
      'deposit': {'percent': 5000},
    };
    final id = await papers.add({
      'kind': 'proposal',
      'lead_id': lead,
      'title': 'A site for the clinic',
      'currency': 'GBP',
      'content': content,
    });
    var proposal = await paper(id);
    expect(proposal.amount.minor, 200000, reason: 'both work out one sum');
    final sent = await papers.send(id, details(proposal));
    expect(sent.refused, isNull);
    expect(sent.number, 'P-0001');

    final key = await papers.key(id);
    final accepted = await _visitor(
      "public.answer_paper(${quote(key!)}, 'accept', "
      """'{"version":1,"name":"Sara Holt","agree":true,"picks":[],"total":200000}')""",
    );
    expect(accepted['status'], 'accepted');
    proposal = await paper(id);
    expect(proposal.status, PaperStatus.accepted);

    // The contract was prepared; the app puts the usual parts in.
    final contract = (await list(PaperKind.contract)).single;
    await papers.edit(contract.id, {
      'content': {
        ...contract.content,
        'sections': [
          {'id': '1', 'title': 'Services', 'body': 'The work.'},
        ],
      },
    });
    final signed = await papers.send(
      contract.id,
      details(await paper(contract.id), {
        'signature': {'name': 'Ana Reyes', 'typed': 'Ana Reyes'},
      }),
    );
    expect(signed.refused, isNull);
    final contractKey = await papers.key(contract.id);
    final done = await _visitor(
      "public.answer_paper(${quote(contractKey!)}, 'sign', "
      """'{"version":1,"name":"Sara Holt","agree":true,"read":true, """
      """"signature":{"typed":"Sara Holt"},"email":"sara@clinic.example"}')""",
    );
    expect(done['status'], 'complete');

    // The project runs: a milestone, the clock, and time by hand.
    var project = (await all(SyncTable.projects, Project.of)).single;
    expect(project.name, 'A site for the clinic');
    await projects.edit(project.id, {'hourly_minor': 6000});
    await projects.saveMilestone(project, {
      'id': ProjectChanges.newMilestoneId(),
      'name': 'First version',
      'minor': 100000,
    });
    await projects.start(projectId: project.id, note: 'Booking');
    await projects.stop();
    final start = DateTime.now().toUtc().subtract(const Duration(days: 1));
    final worked = await projects.addTime({
      'project_id': project.id,
      'note': 'Design',
      'started_at': start.toIso8601String(),
      'ended_at': start.add(const Duration(hours: 2)).toIso8601String(),
      'day': dayText(start),
      'billable': true,
    });
    expect(await all(SyncTable.timeEntries, TimeEntry.of), hasLength(2));
    project = (await all(SyncTable.projects, Project.of)).single;
    expect(project.milestones.single.name, 'First version');

    // The deposit was prepared; it is sent and paid in two parts.
    var invoice = (await list(PaperKind.invoice)).single;
    expect(invoice.amount.minor, 100000);
    await papers.edit(invoice.id, {
      'content': {
        ...invoice.content,
        'pay': {
          'name': 'Bank',
          'lines': [
            {'label': 'IBAN', 'value': 'GB00 1'},
          ],
        },
      },
    });
    final billed = await papers.send(
      invoice.id,
      details(await paper(invoice.id), {'reminders': true}),
    );
    expect(billed.refused, isNull);
    expect(billed.number, 'INV-0001');
    Future<String> pay(int minor) => papers.addPayment({
      'paper_id': invoice.id,
      'kind': 'payment',
      'minor': minor,
      'paid_on': dayText(DateTime.now()),
      'method': PayMethod.bank.name,
      'note': '',
    });
    final first = await pay(30000);
    invoice = await paper(invoice.id);
    expect(invoice.status, PaperStatus.partial);
    await pay(70000);
    invoice = await paper(invoice.id);
    expect(invoice.status, PaperStatus.paid);
    expect(invoice.balance.minor, 0);
    await papers.removePayment(first);
    expect((await paper(invoice.id)).status, PaperStatus.partial);
    await papers.bringPaymentBack(first);
    expect((await paper(invoice.id)).status, PaperStatus.paid);

    // Worked time goes on the next invoice.
    final next = await papers.add(
      {
        'kind': 'invoice',
        'client_id': invoice.clientId,
        'project_id': project.id,
        'title': 'Design',
        'currency': 'GBP',
        'days': 14,
        'content': {
          ...startContent(PaperKind.invoice, settings, currency: 'GBP'),
          'items': [
            {'id': 't', 'name': 'Design', 'minutes': 120, 'price': 6000},
          ],
        },
      },
      time: [worked],
    );
    expect((await paper(next)).amount.minor, 12000);
    final entries = await all(SyncTable.timeEntries, TimeEntry.of);
    expect(entries.firstWhere((e) => e.id == worked).paperId, next);
  });
}
