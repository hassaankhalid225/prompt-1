import 'dart:async';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// Runs a call to a Supabase project. Whatever goes wrong comes out as a
/// [SyncFailure].
Future<T> callSupabase<T>(
  Future<T> Function() call, {
  Duration patience = const Duration(seconds: 15),
}) async {
  try {
    return await call().timeout(patience);
  } on PostgrestException catch (error) {
    final code = error.code ?? '';
    // The session was ended on another device, or owes a second step. Renewing
    // it tells the app which.
    if (code == 'PT401') {
      unawaited(
        Supabase.instance.client.auth.refreshSession().then(
          (_) {},
          onError: (_) {},
        ),
      );
    }
    throw switch (code) {
      '23514' when error.message == 'workspace_has_people' =>
        const WorkspaceHasPeople(),
      'PT401' ||
      'PGRST301' ||
      'PGRST302' ||
      'PGRST303' ||
      '401' => const SignInNeeded(),
      '42501' => const AccessEnded(),
      // Class 23 is "integrity constraint violation", 22 is "data exception".
      _ when code.startsWith('23') || code.startsWith('22') =>
        const ValueRefused(),
      _ => const ServerTrouble(),
    };
  } on AuthException catch (error) {
    // The library could not renew the session for lack of a connection.
    if (error is AuthRetryableFetchException) throw const NoConnection();
    throw const SignInNeeded();
  } on TimeoutException {
    throw const NoConnection();
  } on ClientException {
    throw const NoConnection();
  }
}
