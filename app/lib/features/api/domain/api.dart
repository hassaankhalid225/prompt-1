import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/domain/billing.dart';

typedef Json = Map<String, Object?>;

/// What a key may do.
enum KeyRight { read, leads, clients }

enum KeyState { active, paused, expired, revoked }

/// SET-12: a key with which another program works in this workspace.
class ApiKey {
  ApiKey(Json json)
    : id = json['id']! as String,
      name = json['name']! as String,
      starts = json['starts']! as String,
      may = {
        for (final right in json['may']! as List)
          KeyRight.values.byName('$right'),
      },
      madeBy = json['made_by'] as String? ?? '',
      madeAt = DateTime.parse(json['created_at']! as String),
      expiresAt = _time(json['expires_at']),
      usedAt = _time(json['last_used_at']),
      limitedAt = _time(json['limited_at']),
      revokedAt = _time(json['revoked_at']),
      makerLeft = json['revoked_for'] == 'left';

  final String id;
  final String name;

  /// The first characters of the key.
  final String starts;
  final Set<KeyRight> may;
  final String madeBy;
  final DateTime madeAt;
  final DateTime? expiresAt;
  final DateTime? usedAt;

  /// When it last made too many requests in a minute.
  final DateTime? limitedAt;
  final DateTime? revokedAt;

  /// It was revoked because the person who made it is no admin any more.
  final bool makerLeft;

  KeyState state(PlanName plan, DateTime now) => revokedAt != null
      ? KeyState.revoked
      : expiresAt != null && !expiresAt!.isAfter(now)
      ? KeyState.expired
      : plan == PlanName.free
      ? KeyState.paused
      : KeyState.active;
}

enum EndpointState {
  on,
  off,

  /// Nothing got through for three days.
  failing,

  /// The person who made it is no admin any more.
  check,
}

/// SET-13: an address that is told what happens in this workspace.
class Endpoint {
  Endpoint(Json json)
    : id = json['id']! as String,
      address = json['address']! as String,
      about = json['about'] as String? ?? '',
      events = {for (final e in json['events']! as List) '$e'},
      state = EndpointState.values.byName('${json['state']}'),
      madeBy = json['made_by'] as String? ?? '',
      lastAt = _time(json['last_at']),
      delivered = json['last_result'] == 'delivered';

  final String id;
  final String address;
  final String about;
  final Set<String> events;
  final EndpointState state;
  final String madeBy;
  final DateTime? lastAt;

  /// Whether the last message arrived.
  final bool delivered;
}

/// What an address can be told, in the order of the form. The server knows
/// the same names: `private.event_names`.
const endpointEvents = [
  'lead.created',
  'lead.scored',
  'lead.stage_changed',
  'proposal.sent',
  'proposal.viewed',
  'proposal.accepted',
  'proposal.declined',
  'contract.signed',
  'invoice.sent',
  'invoice.viewed',
  'invoice.paid',
  'invoice.overdue',
  'payment.recorded',
  'booking.created',
  'client.created',
];

enum DeliveryState { waiting, delivered, failed }

/// One message to an endpoint.
class Delivery {
  Delivery(Json json)
    : id = json['id']! as String,
      event = json['event']! as String,
      body = json['body'] as Json? ?? const {},
      state = DeliveryState.values.byName('${json['state']}'),
      at = DateTime.parse(json['created_at']! as String),
      nextAt = _time(json['next_at']),
      tries = json['tries'] as int? ?? 0,
      code = json['code'] as int?,
      ms = json['ms'] as int?,
      reply = json['reply'] as String? ?? '',
      problem = json['problem'] as String?,
      tried = [
        for (final t in json['tried'] as List? ?? const [])
          DateTime.parse((t as Json)['at']! as String),
      ];

  final String id;
  final String event;
  final Json body;
  final DeliveryState state;
  final DateTime at;
  final DateTime? nextAt;
  final int tries;

  /// The number of the answer, such as 200. Null when nobody answered.
  final int? code;
  final int? ms;

  /// Written by a stranger: it is only ever shown.
  final String reply;
  final String? problem;
  final List<DateTime> tried;
}

DateTime? _time(Object? value) =>
    value == null ? null : DateTime.parse('$value');

class ApiSetup {
  ApiSetup(Json json)
    : plan = PlanName.values.byName('${json['plan']}'),
      keys = [for (final k in json['keys']! as List) ApiKey(k as Json)],
      endpoints = [
        for (final e in json['endpoints']! as List) Endpoint(e as Json),
      ];

  final PlanName plan;
  final List<ApiKey> keys;
  final List<Endpoint> endpoints;
}

const mostKeys = 10;
const mostEndpoints = 5;

/// Why a change was not made: `plan`, `most`, `name`, `same`, `https`,
/// `port`, `address`, `events`, `check`, `off`, `busy` or `gone`.
class ApiRefused extends ServerTrouble {
  const ApiRefused(this.why);

  final String why;
}

abstract interface class ApiServer {
  Future<ApiSetup> all(String workspaceId);

  /// The full key. It is given this once.
  Future<String> makeKey(
    String workspaceId,
    String name,
    Set<KeyRight> may, {
    int? days,
  });

  Future<void> revokeKey(String workspaceId, String id);

  /// [action]: new, save, on, off, keep, secret, test or delete. The answer
  /// has a secret after new, keep and secret.
  Future<({String? id, String? secret})> changeEndpoint(
    String workspaceId,
    String action, {
    String? id,
    Json data = const {},
  });

  /// The last hundred messages, newest first.
  Future<List<Delivery>> log(String endpoint);

  Future<bool> sendAgain(String delivery);
}
