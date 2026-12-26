import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_rows.dart';
import 'package:tapish/core/sync/data/supabase_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// The library's client over a server that gives fixed answers.
void main() {
  late http.Request sent;

  SupabaseClient client(Object? body, [int status = 200]) => SupabaseClient(
    'http://server',
    'key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((request) async {
      sent = request;
      return http.Response(
        jsonEncode(body),
        status,
        request: request,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
  SupabaseRows server(Object? body, [int status = 200]) =>
      SupabaseRows(client(body, status));

  test('reads, adds and changes rows', () async {
    final rows = await server([
      {'id': 'a', 'name': 'Zoë'},
    ]).read('accounts', where: {'id': 'a'});
    expect(rows.single['name'], 'Zoë');
    expect(sent.url.path, '/rest/v1/accounts');
    expect(sent.url.queryParameters['id'], 'eq.a');

    await server(null, 201).insert('goals', {'x': 1});
    expect(sent.method, 'POST');
    expect(jsonDecode(sent.body), {'x': 1});

    await server([
      {'id': 'a'},
    ]).update('accounts', where: {'id': 'a'}, fields: {'name': 'Ana'});
    expect(sent.method, 'PATCH');
    expect(jsonDecode(sent.body), {'name': 'Ana'});

    await server('id').createWorkspace(id: 'w', name: 'Ana', timeZone: 'UTC');
    expect(sent.url.path, '/rest/v1/rpc/create_workspace');
  });

  test('a row that security hides counts as no access', () async {
    await expectLater(
      server(<Object>[])
          .update('workspaces', where: {'id': 'w'}, fields: {'name': 'Mine'}),
      throwsA(isA<AccessEnded>()),
    );
  });

  test('errors of the database become ours', () async {
    for (final (code, status, failure) in [
      ('PGRST303', 401, isA<SignInNeeded>()),
      ('42501', 403, isA<AccessEnded>()),
      ('23514', 400, isA<ValueRefused>()),
      ('22P02', 400, isA<ValueRefused>()),
      ('XX000', 500, allOf(isA<ServerTrouble>(), isNot(isA<ValueRefused>()))),
    ]) {
      await expectLater(
        server({'code': code, 'message': ''}, status).read('accounts'),
        throwsA(failure),
        reason: code,
      );
    }
  });

  test('sync calls the two functions and reads their answers', () async {
    SupabaseSync sync(Object body) => SupabaseSync(client(body));
    final page = (await sync([
      {
        'until': 7,
        'rows': [
          {'id': 'a'},
        ],
        'more': false,
      },
    ]).pull('w', {SyncTable.notes: const PullPosition(since: 3)})).single;
    expect((page.until, page.rows.single['id'], page.more), (7, 'a', false));
    expect(sent.url.path, '/rest/v1/rpc/pull_all');
    expect((jsonDecode(sent.body) as Map)['wanted'], [
      {
        'table': 'notes',
        'since': 3,
        'until': null,
        'after_sync': null,
        'after_id': null,
      },
    ]);

    final answers = await sync([
      {'key': 'k', 'status': 'refused', 'reason': 'record_deleted'},
    ]).push(const []);
    expect(answers.single.refusal, RefusalReason.recordDeleted);
    expect(sent.url.path, '/rest/v1/rpc/push_changes');
  });

  test('no network is not an error of the server', () async {
    final offline = SupabaseRows(
      SupabaseClient(
        'http://server',
        'key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((_) => throw http.ClientException('down')),
      ),
    );
    await expectLater(offline.read('goals'), throwsA(isA<NoConnection>()));
  });
}
