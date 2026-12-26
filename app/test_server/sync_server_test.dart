// The rules of sync against the real database functions. Not part of
// "flutter test"; run it with a throwaway Postgres:
//   supabase/tests/run.sh flutter test test_server
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:uuid/uuid.dart';

import '../test/sync/sync_rules.dart';

/// Runs SQL and returns what the last command gave.
Future<String> sql(String command) async {
  final psql = await Process.start('psql', [
    '-X',
    '-q',
    '-At',
    '-v',
    'ON_ERROR_STOP=1',
    '-v',
    'VERBOSITY=sqlstate',
  ]);
  psql.stdin.write(command);
  await psql.stdin.close();
  final out = psql.stdout.transform(utf8.decoder).join();
  final error = await psql.stderr.transform(utf8.decoder).join();
  if (await psql.exitCode != 0) throw StateError(error);
  return (await out).trim().split('\n').last;
}

String quote(Object value) => "'${'$value'.replaceAll("'", "''")}'";

/// Calls the functions as a signed-in person, as the web API would.
class PostgresServer implements SyncServer {
  PostgresServer(this.person);

  final String person;

  Future<Object?> call(String expression) async => jsonDecode(
    await sql('''
set role authenticated;
set request.jwt.claim.sub = ${quote(person)};
select $expression;
'''),
  );

  @override
  Future<List<ChangeAnswer>> push(List<OutgoingChange> changes) async {
    final json = jsonEncode([for (final change in changes) change.toJson()]);
    final answers = await call('public.push_changes(${quote(json)}::jsonb)');
    return [
      for (final answer in answers! as List<Object?>)
        ChangeAnswer.fromJson(answer! as Map<String, Object?>),
    ];
  }

  @override
  Stream<void> changes(String workspaceId) => const Stream.empty();

  @override
  Future<List<PullPage>> pull(
    String workspaceId,
    Map<SyncTable, PullPosition> wanted,
  ) async {
    final json = jsonEncode([
      for (final MapEntry(:key, :value) in wanted.entries) value.toJson(key),
    ]);
    final pages = await call(
      'public.pull_all(${quote(workspaceId)}, ${quote(json)}::jsonb)',
    );
    return [
      for (final page in pages! as List<Object?>)
        PullPage.fromJson(page! as Map<String, Object?>),
    ];
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const uuid = Uuid();
  late String ana;
  late String mia;
  late String workspace;

  setUp(() async {
    ana = uuid.v4();
    mia = uuid.v4();
    workspace = uuid.v4();
    await sql('''
insert into auth.users (id) values (${quote(ana)}), (${quote(mia)});
set request.jwt.claim.sub = ${quote(ana)};
select public.create_workspace(${quote(workspace)}, 'Northlight');
insert into public.memberships (workspace_id, account_id, role)
  values (${quote(workspace)}, ${quote(mia)}, 'member');
''');
    conflictsOf = (device) async => int.parse(
      await sql(
        'select count(*) from public.conflicts '
        'where workspace_id = ${quote(device.workspace)};',
      ),
    );
  });

  syncRules(
    ({second = false}) async =>
        Device(PostgresServer(second ? mia : ana), workspace),
  );

  test('a conflict is recorded once', () async {
    final first = Device(PostgresServer(ana), workspace);
    final second = Device(PostgresServer(mia), workspace);
    final id = await first.addLead('Bakery site');
    await first.engine.sync();
    await second.engine.sync();
    await first.edit(id, {'title': 'From Ana'});
    await second.edit(id, {'title': 'From Mia'});
    await first.engine.sync();
    await second.engine.sync();
    // One notice for each of the two people.
    expect(await conflictsOf(first), 2);
  });
}
