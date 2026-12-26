import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:uuid/uuid.dart';

/// The rules of supabase/migrations/20270105000014_billing.sql in memory, for
/// the demo, for tests and for a build with sample accounts. It has no
/// payment page and no clock: a purchase works at once, and nothing ends by
/// itself.
class MemoryBilling implements BillingServer {
  MemoryBilling(
    this._backend,
    this._rows, {
    this.sells = true,
    this._now = DateTime.now,
  });

  final MemoryBackend _backend;
  final MemoryRows _rows;

  /// Without it, plans can only be looked at.
  final bool sells;
  final DateTime Function() _now;

  Map<String, Object?> _row(String workspaceId) => _rows.tables['entitlements']!
      .firstWhere((row) => row['workspace_id'] == workspaceId);

  @override
  Future<BillingState> state(String workspaceId) async {
    if (_rows.failure case final failure?) throw failure;
    final e = _row(workspaceId);
    final now = _now();
    final until = e['access_until'] as String?;
    final live =
        e['paid_plan'] != null &&
        e['paid_plan'] != 'free' &&
        (until == null || DateTime.parse(until).isAfter(now));
    final trial = DateTime.parse(e['trial_ends_at']! as String).isAfter(now);
    final plan = live ? e['paid_plan']! as String : (trial ? 'pro' : 'free');
    final role = _rows.tables['memberships']!
        .where(
          (m) =>
              m['workspace_id'] == workspaceId &&
              m['account_id'] == _rows.person(),
        )
        .firstOrNull?['role'];
    final manages = role == 'owner' || role == 'admin';
    Iterable<Map<String, Object?>> all(SyncTable table) =>
        _backend.tables[table]!.values.where(
          (r) => r['workspace_id'] == workspaceId && r['deleted_at'] == null,
        );
    final month = DateTime(now.year, now.month);
    final people = _rows.tables['memberships']!
        .where(
          (m) => m['workspace_id'] == workspaceId && m['state'] != 'removed',
        )
        .length;
    final own = all(SyncTable.automations)
        .where((a) => a['built_in'] == null && a['is_on'] == true)
        .length;
    return BillingState({
      'plan': plan,
      'paid': live ? plan : 'free',
      'period': e['period'],
      'state': live ? e['state'] ?? 'active' : 'none',
      'channel': e['channel'],
      'until': until,
      'next_plan': e['next_plan'],
      'trial_ends_at': e['trial_ends_at'],
      'manages': manages,
      if (manages) ...{
        'price_minor': e['price_minor'],
        'currency': e['currency'],
      },
      'limits': {
        ...switch (plan) {
          'free' => {'drafts': 5, 'messages': 10, 'readings': 30},
          'pro' => {'drafts': 40, 'messages': 80, 'readings': 500},
          _ => {'drafts': 150, 'messages': 300, 'readings': 2000},
        },
        'people': plan == 'team' ? 5 : 1,
        if (plan == 'free') ...{'papers': 3, 'sequences': 1},
      },
      'used': {
        'papers': all(SyncTable.papers)
            .where(
              (p) => switch (p['first_sent_at']) {
                final String at => !DateTime.parse(at).isBefore(month),
                _ => false,
              },
            )
            .length,
        'sequences': all(SyncTable.enrolments)
            .where((n) => n['state'] == 'running')
            .map((n) => n['sequence_id'])
            .toSet()
            .length,
        'people': people,
      },
      'paused': const <String, Object?>{},
      'uses': {
        'level': _rows.tables['autopilot']
            ?.where((a) => a['workspace_id'] == workspaceId)
            .firstOrNull?['level'],
        'automations': own,
        'people': people - 1,
      },
    });
  }

  @override
  Future<Shop?> shop() async => sells
      ? const Shop(
          channel: PayChannel.web,
          seller: 'Test payments',
          prices: listPrices,
          test: true,
        )
      : null;

  void _need(bool Function(BillingState) ok, BillingState state) {
    if (!state.manages) throw const AccessEnded();
    if (!ok(state)) throw const BillingRefused('change');
  }

  DateTime _after(PlanPeriod period) => periodAfter(_now(), period);

  Future<void> _buy(
    String workspaceId,
    PlanName plan,
    PlanPeriod period,
    PayChannel channel,
  ) async {
    _need((s) => !s.isPaid, await state(workspaceId));
    final price = listPrices
        .firstWhere((p) => p.plan == plan && p.period == period)
        .money;
    _row(workspaceId).addAll({
      'paid_plan': plan.name,
      'period': period.name,
      'state': 'active',
      'channel': channel.stored,
      'access_until': _after(period).toUtc().toIso8601String(),
      'price_minor': price.minor,
      'currency': price.currency,
    });
    _rows.tables.putIfAbsent('plan_payments', () => []).add({
      'id': const Uuid().v4(),
      'workspace_id': workspaceId,
      'at': _now().toUtc().toIso8601String(),
      'plan': plan.name,
      'period': period.name,
      'amount_minor': price.minor,
      'currency': price.currency,
      'state': 'paid',
    });
  }

  @override
  Future<Uri?> start(
    String workspaceId,
    PlanName plan,
    PlanPeriod period,
  ) async {
    await _buy(workspaceId, plan, period, PayChannel.web);
    return null;
  }

  @override
  Future<PlanChange> preview(
    String workspaceId,
    PlanName plan,
    PlanPeriod period,
  ) async {
    final now = await state(workspaceId);
    if (plan.index < now.paid.index) return PlanChange(from: now.until);
    final price = listPrices.firstWhere(
      (p) => p.plan == plan && p.period == period,
    );
    return PlanChange(
      today: Money(price.money.minor - now.price!.minor, price.money.currency),
    );
  }

  @override
  Future<void> act(
    String workspaceId,
    PlanAct act, {
    PlanName? plan,
    PlanPeriod? period,
    String? reason,
    String? words,
  }) async {
    final now = await state(workspaceId);
    _need((s) => s.isPaid, now);
    _row(workspaceId).addAll(switch (act) {
      PlanAct.cancel => {'state': 'cancelled', 'next_plan': null},
      PlanAct.resume => {'state': 'active'},
      PlanAct.keep => {'next_plan': null},
      PlanAct.change when plan!.index < now.paid.index => {
        'next_plan': plan.name,
      },
      PlanAct.change => {
        'paid_plan': plan!.name,
        'period': period!.name,
        if (period != now.period)
          'access_until': _after(period).toUtc().toIso8601String(),
        'price_minor': listPrices
            .firstWhere((p) => p.plan == plan && p.period == period)
            .money
            .minor,
      },
    });
  }

  @override
  Future<Uri?> manage(String workspaceId) async => null;

  @override
  Future<Uri?> receipt(String workspaceId, String paymentId) async => null;

  @override
  Future<void> playStore(
    String workspaceId,
    PlanName plan,
    PlanPeriod period,
    PayChannel channel,
  ) => _buy(workspaceId, plan, period, channel);
}
