import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/features/auth/data/supabase_auth.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';

/// The errors as a local Supabase sent them on 2026-12-25.
void main() {
  test('errors of the sign-in service become ours', () {
    AuthProblem of(String code, [String message = '']) =>
        SupabaseAuth.problemOf(AuthApiException(message, code: code));
    expect(of('invalid_credentials'), AuthProblem.wrongPassword);
    expect(of('otp_expired'), AuthProblem.codeRefused);
    expect(
      of(
        'over_email_send_rate_limit',
        'For security purposes, you can only request this after 58 seconds.',
      ),
      AuthProblem.waitToSend,
    );
    expect(
      of('over_email_send_rate_limit', 'email rate limit exceeded'),
      AuthProblem.emailLimit,
    );
    expect(of('over_request_rate_limit'), AuthProblem.tooManyTries);
    expect(of('something_new'), AuthProblem.serverTrouble);
    expect(
      SupabaseAuth.problemOf(AuthRetryableFetchException()),
      AuthProblem.noConnection,
    );
    expect(
      SupabaseAuth.problemOf(AuthRetryableFetchException(statusCode: '503')),
      AuthProblem.serverTrouble,
    );
    expect(
      SupabaseAuth.problemOf(
        AuthWeakPasswordException(
          message: '',
          statusCode: '422',
          reasons: const ['pwned'],
        ),
      ),
      AuthProblem.passwordLeaked,
    );
    expect(
      SupabaseAuth.problemOf(
        const AuthApiException('', code: 'otp_expired'),
        refused: AuthProblem.linkRefused,
      ),
      AuthProblem.linkRefused,
    );
  });
}
