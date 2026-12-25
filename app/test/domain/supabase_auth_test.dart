import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/features/auth/data/supabase_auth.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';

class _Memory extends GotrueAsyncStorage {
  final Map<String, String> _held = {};
  @override
  Future<String?> getItem({required String key}) async => _held[key];
  @override
  Future<void> setItem({required String key, required String value}) async =>
      _held[key] = value;
  @override
  Future<void> removeItem({required String key}) async => _held.remove(key);
}

String _token() {
  String part(Object json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final end = DateTime.now().add(const Duration(minutes: 15));
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({'sub': 'id', 'exp': end.millisecondsSinceEpoch ~/ 1000})}.x';
}

Map<String, Object?> _user({String signedIn = '2026-12-25T03:38:01.221Z'}) => {
  'id': 'id',
  'aud': 'authenticated',
  'email': 'ana@example.com',
  'app_metadata': <String, Object?>{},
  'user_metadata': <String, Object?>{},
  'created_at': '2026-12-25T03:38:00.138Z',
  'email_confirmed_at': '2026-12-25T03:38:01.218Z',
  'last_sign_in_at': signedIn,
};

/// The library's client over a server that answers as a local Supabase did.
void main() {
  late List<String> calls;
  late http.Response? Function(http.Request request) special;
  late SupabaseAuth auth;
  var signedIn = '2026-12-25T03:38:01.221Z';

  http.Response json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  setUp(() {
    calls = [];
    special = (_) => null;
    signedIn = '2026-12-25T03:38:01.221Z';
    auth = SupabaseAuth(
      GoTrueClient(
        url: 'http://server',
        autoRefreshToken: false,
        asyncStorage: _Memory(),
        httpClient: MockClient((request) async {
          final path = request.url.path;
          calls.add('${request.method} $path');
          final answer = special(request);
          if (answer != null) return answer;
          return switch (path) {
            '/verify' || '/token' => json({
              'access_token': _token(),
              'refresh_token': 'r',
              'token_type': 'bearer',
              'expires_in': 900,
              'user': _user(signedIn: signedIn),
            }),
            '/user' => json(_user(signedIn: signedIn)),
            '/logout' => http.Response('', 204),
            _ => json(<String, Object?>{}),
          };
        }),
      ),
    );
  });

  test('the sign-in that confirms the address makes the account', () async {
    await auth.sendCode('ana@example.com');
    expect(auth.account, isNull);
    final first = await auth.signInWithCode('ana@example.com', '123456');
    expect(first.isNew, isTrue);
    expect(auth.account?.email, 'ana@example.com');
    signedIn = '2026-12-26T09:00:00Z';
    expect((await auth.signInWithLink('hash')).isNew, isFalse);
    expect(
      (await auth.signInWithPassword('ana@example.com', 'pw')).isNew,
      isFalse,
    );
    await auth.signOut();
    expect(auth.account, isNull);
  });

  test('a reset link signs in only once the password is kept', () async {
    final seen = <Account?>[];
    final listening = auth.changes.listen(seen.add);
    await auth.sendReset('ana@example.com');
    special = (request) => request.url.path == '/user'
        ? json({
            'code': 422,
            'error_code': 'weak_password',
            'msg': 'pwned',
            'weak_password': {
              'reasons': ['pwned'],
            },
          }, 422)
        : null;
    await expectLater(
      auth.resetPassword('hash', 'password123'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.problem,
          'problem',
          AuthProblem.passwordLeaked,
        ),
      ),
    );
    expect(auth.account, isNull);
    special = (_) => null;
    calls.clear();
    await auth.resetPassword('hash', 'a better password');
    // The link is not used a second time, and other sessions end.
    expect(calls, ['PUT /user', 'POST /logout', 'POST /token']);
    expect(auth.account?.id, 'id');
    await pumpEventQueue();
    expect(seen.whereType<Account>(), hasLength(1));
    await listening.cancel();
  });

  test('a used reset link and a repeated password', () async {
    http.Response error(String code) =>
        json({'code': 403, 'error_code': code, 'msg': ''}, 403);
    special = (r) => r.url.path == '/verify' ? error('otp_expired') : null;
    await expectLater(
      auth.resetPassword('hash', 'a better password'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.problem,
          'problem',
          AuthProblem.linkRefused,
        ),
      ),
    );
    special = (r) => r.url.path == '/user' ? error('same_password') : null;
    await auth.signInWithCode('ana@example.com', '123456');
    await auth.setPassword('the same password');
  });

  test('signing out works without a connection', () async {
    await auth.signInWithCode('ana@example.com', '123456');
    special = (r) => throw http.ClientException('no network');
    await auth.signOut();
    expect(auth.account, isNull);
    await expectLater(
      auth.sendCode('ana@example.com'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.problem,
          'problem',
          AuthProblem.noConnection,
        ),
      ),
    );
  });
}
