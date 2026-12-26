import 'package:flutter/foundation.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// In rising order.
enum PlanName {
  free,
  pro,
  team;

  static PlanName? parse(Object? name) => values.asNameMap()[name];
}

enum PlanPeriod {
  month,
  year;

  static PlanPeriod? parse(Object? name) => values.asNameMap()[name];
}

/// The state of a paid plan.
enum PaidState { none, active, cancelled, problem }

/// Who takes the money.
enum PayChannel {
  web('web'),
  appStore('app_store'),
  playStore('play_store');

  const PayChannel(this.stored);

  final String stored;

  static PayChannel? parse(Object? name) =>
      values.where((c) => c.stored == name).firstOrNull;
}

/// The plan of a workspace with what it used of it, as public.billing_state
/// gives it.
@immutable
class BillingState {
  const BillingState(this.json);

  final Map<String, Object?> json;

  DateTime? _time(String key) => switch (json[key]) {
    final String at => DateTime.parse(at),
    _ => null,
  };
  static Map<String, int> _counts(Object? of) => {
    for (final MapEntry(:key, :value) in ((of as Map?) ?? const {}).entries)
      if (value is int) '$key': value,
  };

  /// The plan in force.
  PlanName get plan => PlanName.parse(json['plan']) ?? PlanName.free;

  /// The plan that is paid for.
  PlanName get paid => PlanName.parse(json['paid']) ?? PlanName.free;
  PlanPeriod? get period => PlanPeriod.parse(json['period']);
  PaidState get state =>
      PaidState.values.asNameMap()[json['state']] ?? PaidState.none;
  PayChannel? get channel => PayChannel.parse(json['channel']);

  /// The end of the paid time.
  DateTime? get until => _time('until');
  PlanName? get next => PlanName.parse(json['next_plan']);
  DateTime get trialEndsAt => _time('trial_ends_at')!;

  /// Given by support.
  PlanName? get granted => PlanName.parse(json['granted']);
  DateTime? get grantedUntil => _time('granted_until');

  /// Limits that support set for a time.
  List<({String kind, DateTime until})> get given => [
    for (final one in (json['given'] as List?) ?? const [])
      if (one case {'kind': final String kind, 'until': final String until})
        (kind: kind, until: DateTime.parse(until)),
  ];

  /// Whether this person may buy, change and cancel.
  bool get manages => json['manages'] == true;

  /// Only for who [manages].
  Money? get price => switch ((json['price_minor'], json['currency'])) {
    (final int minor, final String currency) => Money(minor, currency),
    _ => null,
  };
  String? get ownerEmail => json['owner_email'] as String?;

  bool get isPaid => state != PaidState.none && paid != PlanName.free;
  bool get isGranted => granted != null && granted == plan && paid != plan;
  bool isTrial(DateTime now) =>
      !isPaid && !isGranted && plan == PlanName.pro && trialEndsAt.isAfter(now);

  Map<String, int> get limits => _counts(json['limits']);
  Map<String, int> get used => _counts(json['used']);

  /// What stopped when the plan went down.
  Map<String, int> get paused => _counts(json['paused']);

  /// What the workspace has now that a lower plan does not include.
  Map<String, int> get uses => _counts(json['uses']);
  bool get onAutopilot => (json['uses'] as Map?)?['level'] == 'autopilot';
}

/// The price of a plan as its seller says it.
@immutable
class PlanPrice {
  const PlanPrice(this.plan, this.period, this.money, {this.text});

  PlanPrice.fromJson(Map<String, Object?> json)
    : this(
        PlanName.parse(json['plan'])!,
        PlanPeriod.parse(json['period'])!,
        Money(json['minor']! as int, json['currency']! as String),
      );

  final PlanName plan;
  final PlanPeriod period;
  final Money money;

  /// The words of a store, which are shown as they are.
  final String? text;
}

/// Where plans can be bought from this device.
@immutable
class Shop {
  const Shop({
    required this.channel,
    required this.seller,
    required this.prices,
    this.test = false,
  });

  final PayChannel channel;
  final String seller;
  final List<PlanPrice> prices;

  /// No money moves.
  final bool test;

  PlanPrice? price(PlanName plan, PlanPeriod period) =>
      prices.where((p) => p.plan == plan && p.period == period).firstOrNull;
}

/// The prices of docs/04_PRD.md, section 4. Shown where nothing can be bought.
const List<PlanPrice> listPrices = [
  PlanPrice(PlanName.pro, PlanPeriod.month, Money(1500, 'USD')),
  PlanPrice(PlanName.pro, PlanPeriod.year, Money(14400, 'USD')),
  PlanPrice(PlanName.team, PlanPeriod.month, Money(3900, 'USD')),
  PlanPrice(PlanName.team, PlanPeriod.year, Money(37200, 'USD')),
];

/// "Save 20%" of a year against twelve months, rounded down.
int savedPercent(Money month, Money year) =>
    ((12 * month.minor - year.minor) * 100) ~/ (12 * month.minor);

/// A change of the plan before it is made.
@immutable
class PlanChange {
  const PlanChange({this.today, this.from});

  /// What is paid now. Null when the change waits.
  final Money? today;

  /// When a change that waits happens.
  final DateTime? from;
}

@immutable
class PlanPayment {
  const PlanPayment(this.row);

  final Map<String, Object?> row;

  String get id => row['id']! as String;
  DateTime get at => DateTime.parse(row['at']! as String);
  PlanName? get plan => PlanName.parse(row['plan']);
  PlanPeriod? get period => PlanPeriod.parse(row['period']);
  Money get amount =>
      Money(row['amount_minor']! as int, row['currency']! as String);

  /// paid, refunded or failed.
  String get state => row['state']! as String;
}

enum PlanAct { change, keep, resume, cancel }

/// The server did not do it. Nothing changed.
class BillingRefused implements Exception {
  const BillingRefused(this.code);

  final String code;
}

/// The plan of a workspace on the server. Calls throw a [SyncFailure] or
/// [BillingRefused].
abstract interface class BillingServer {
  Future<BillingState> state(String workspaceId);

  /// Null when nothing can be bought on the web.
  Future<Shop?> shop();

  /// The payment page. Null when the plan is there already, which only a
  /// server in memory does.
  Future<Uri?> start(String workspaceId, PlanName plan, PlanPeriod period);
  Future<PlanChange> preview(
    String workspaceId,
    PlanName plan,
    PlanPeriod period,
  );
  Future<void> act(
    String workspaceId,
    PlanAct act, {
    PlanName? plan,
    PlanPeriod? period,
    String? reason,
    String? words,
  });

  /// The seller's page for cards and addresses. Null when it has none.
  Future<Uri?> manage(String workspaceId);
  Future<Uri?> receipt(String workspaceId, String paymentId);

  /// Plays a purchase in a phone's store, where the server allows tests.
  Future<void> playStore(
    String workspaceId,
    PlanName plan,
    PlanPeriod period,
    PayChannel channel,
  );
}

enum StoreAnswer { bought, left, waiting, otherWorkspace, failed }

/// The store of a phone.
abstract interface class StoreBilling {
  PayChannel get channel;
  Future<Shop> shop(String workspaceId);
  Future<StoreAnswer> buy(
    String workspaceId,
    PlanName plan,
    PlanPeriod period, {
    PlanName? from,
    PlanPeriod? fromPeriod,
  });

  /// What this store account bought before, for this workspace.
  Future<StoreAnswer> restore(String workspaceId);

  /// The store's own screen for subscriptions.
  Future<bool> manage(String workspaceId);
}

/// The same day in the next month or year, or the last day of a shorter month.
DateTime periodAfter(DateTime from, PlanPeriod period) {
  final month = from.month + (period == PlanPeriod.year ? 12 : 1);
  final last = DateTime(from.year, month + 1, 0).day;
  return DateTime(from.year, month, from.day > last ? last : from.day);
}
