import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/domain/billing.dart';

/// public.billing_state, and supabase/functions/billing.
class SupabaseBilling implements BillingServer {
  SupabaseBilling(this._client);

  final SupabaseClient _client;

  Future<Map<String, Object?>> _ask(
    String path, [
    Map<String, Object?> body = const {},
  ]) => callSupabase(() async {
    try {
      final answer = await _client.functions.invoke(
        'billing/$path',
        body: body,
      );
      return (answer.data as Map).cast<String, Object?>();
    } on FunctionException catch (error) {
      final code = switch (error.details) {
        {'error': final String code} => code,
        _ => '',
      };
      if (error.status == 401) throw const SignInNeeded();
      if (error.status == 403) throw const AccessEnded();
      if (error.status == 409 || error.status == 502) {
        throw BillingRefused(code);
      }
      throw const ServerTrouble();
    }
  }, patience: const Duration(seconds: 30));

  @override
  Future<BillingState> state(String workspaceId) async => BillingState(
    await callSupabase(
      () => _client.rpc<Map<String, Object?>>(
        'billing_state',
        params: {'workspace': workspaceId},
      ),
    ),
  );

  @override
  Future<Shop?> shop() async {
    final found = await _ask('about');
    final prices = [
      for (final price in found['prices']! as List)
        PlanPrice.fromJson((price as Map).cast()),
    ];
    return prices.isEmpty
        ? null
        : Shop(
            channel: PayChannel.web,
            seller: found['provider']! as String,
            test: found['test'] == true,
            prices: prices,
          );
  }

  static Uri? _uri(Object? url) => url is String ? Uri.parse(url) : null;

  Map<String, Object?> _plan(
    String workspaceId,
    PlanName? plan,
    PlanPeriod? period,
  ) => {'workspace': workspaceId, 'plan': ?plan?.name, 'period': ?period?.name};

  @override
  Future<Uri?> start(
    String workspaceId,
    PlanName plan,
    PlanPeriod period,
  ) async => _uri((await _ask('buy', _plan(workspaceId, plan, period)))['url']);

  @override
  Future<PlanChange> preview(
    String workspaceId,
    PlanName plan,
    PlanPeriod period,
  ) async {
    final found = await _ask('preview', _plan(workspaceId, plan, period));
    return found['starts'] == 'now'
        ? PlanChange(
            today: Money(found['minor']! as int, found['currency']! as String),
          )
        : PlanChange(from: DateTime.parse(found['at']! as String));
  }

  @override
  Future<void> act(
    String workspaceId,
    PlanAct act, {
    PlanName? plan,
    PlanPeriod? period,
    String? reason,
    String? words,
  }) => _ask(act.name, {
    ..._plan(workspaceId, plan, period),
    'reason': ?reason,
    'words': ?words,
  });

  @override
  Future<Uri?> manage(String workspaceId) async =>
      _uri((await _ask('manage', {'workspace': workspaceId}))['url']);

  @override
  Future<Uri?> receipt(String workspaceId, String paymentId) async => _uri(
    (await _ask('receipt', {
      'workspace': workspaceId,
      'payment': paymentId,
    }))['url'],
  );

  @override
  Future<void> playStore(
    String workspaceId,
    PlanName plan,
    PlanPeriod period,
    PayChannel channel,
  ) async {
    final started = await _ask('buy', _plan(workspaceId, plan, period));
    await _ask('test', {
      'purchase': started['purchase'],
      'action': 'pay',
      'channel': channel.stored,
    });
  }
}
