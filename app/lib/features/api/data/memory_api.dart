import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/api/domain/api.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:uuid/uuid.dart';

/// Keys and endpoints in memory, for the demo and the tests. Nothing is sent.
class MemoryApi implements ApiServer {
  MemoryApi(this._rows, {this._now = DateTime.now});

  final MemoryRows _rows;
  final DateTime Function() _now;

  final List<Json> keys = [];
  final List<Json> endpoints = [];
  final List<Json> deliveries = [];

  /// Set by a test.
  String? plan;

  String get _moment => _now().toUtc().toIso8601String();
  String _ago(Duration time) => _now().subtract(time).toUtc().toIso8601String();

  /// What the demo starts with.
  void learn() {
    keys.add({
      'id': 'demo-key',
      'name': 'Website chat',
      'starts': 'tap_live_7c1e',
      'may': ['read', 'leads'],
      'made_by': 'You',
      'created_at': _ago(const Duration(days: 40)),
      'last_used_at': _ago(const Duration(hours: 3)),
    });
    endpoints.add({
      'id': 'demo-endpoint',
      'address': 'https://hooks.example.com/tapish',
      'about': 'Adds paid invoices to our books',
      'events': ['invoice.paid', 'payment.recorded', 'proposal.accepted'],
      'state': 'on',
      'made_by': 'You',
      'last_at': _ago(const Duration(hours: 20)),
      'last_result': 'delivered',
    });
    void sent(String event, Duration ago, int? code, Json data) =>
        deliveries.add({
          'id': 'demo-${deliveries.length}',
          'endpoint': 'demo-endpoint',
          'event': event,
          'state': code == 200 ? 'delivered' : 'failed',
          'created_at': _ago(ago),
          'code': code,
          'ms': 212,
          'tries': code == 200 ? 1 : 8,
          'reply': code == 200 ? 'ok' : 'Service unavailable',
          'body': {'event': event, 'data': data},
          'tried': [
            {'at': _ago(ago)},
          ],
        });
    sent('invoice.paid', const Duration(hours: 20), 200, {
      'number': 'INV-0012',
      'state': 'paid',
      'total': '2400.00',
      'currency': 'USD',
    });
    sent('proposal.accepted', const Duration(days: 9), 503, {
      'number': 'PRO-0007',
      'state': 'accepted',
    });
  }

  List<Json> _table(String name) => _rows.tables.putIfAbsent(name, () => []);

  String get _me =>
      _table('accounts')
              .where((a) => a['id'] == _rows.person())
              .firstOrNull?['name']
          as String? ??
      '';

  void _need(String workspaceId) {
    if (_rows.failure case final failure?) throw failure;
    final mine = _table('memberships').where(
      (m) =>
          m['workspace_id'] == workspaceId &&
          m['account_id'] == _rows.person() &&
          m['state'] == 'active',
    );
    if (mine.isEmpty || !MemberRole.parse(mine.first['role']).manages) {
      throw const AccessEnded();
    }
  }

  String _plan(String workspaceId) {
    if (plan case final plan?) return plan;
    final e = _table('entitlements')
        .where((e) => e['workspace_id'] == workspaceId)
        .firstOrNull;
    final paid = e?['paid_plan'] as String? ?? 'free';
    final trial = DateTime.tryParse('${e?['trial_ends_at']}');
    return paid != 'free'
        ? paid
        : trial != null && trial.isAfter(_now())
        ? 'pro'
        : 'free';
  }

  @override
  Future<ApiSetup> all(String workspaceId) async {
    _need(workspaceId);
    return ApiSetup({
      'plan': _plan(workspaceId),
      'keys': [...keys],
      'endpoints': [...endpoints],
    });
  }

  @override
  Future<String> makeKey(
    String workspaceId,
    String name,
    Set<KeyRight> may, {
    int? days,
  }) async {
    _need(workspaceId);
    final active = keys.where((k) => k['revoked_at'] == null);
    if (_plan(workspaceId) == 'free') throw const ApiRefused('plan');
    if (active.length >= mostKeys) throw const ApiRefused('most');
    if (active.any((k) => '${k['name']}'.toLowerCase() == name.toLowerCase())) {
      throw const ApiRefused('name');
    }
    final key = 'tap_live_${const Uuid().v4().replaceAll('-', '')}';
    keys.insert(0, {
      'id': const Uuid().v4(),
      'name': name,
      'starts': key.substring(0, 13),
      'may': [for (final right in may) right.name],
      'made_by': _me,
      'created_at': _moment,
      'expires_at': days == null
          ? null
          : _now().add(Duration(days: days)).toUtc().toIso8601String(),
    });
    return key;
  }

  @override
  Future<void> revokeKey(String workspaceId, String id) async {
    _need(workspaceId);
    keys.firstWhere((k) => k['id'] == id)['revoked_at'] = _moment;
  }

  @override
  Future<({String? id, String? secret})> changeEndpoint(
    String workspaceId,
    String action, {
    String? id,
    Json data = const {},
  }) async {
    _need(workspaceId);
    final found = endpoints.where((e) => e['id'] == id).firstOrNull;
    if (action != 'new' && found == null) throw const ApiRefused('gone');
    if (action == 'new' || action == 'save') {
      final address = '${data['address']}';
      final uri = Uri.tryParse(address);
      if (uri == null || uri.scheme != 'https') throw const ApiRefused('https');
      if (uri.hasPort && uri.port != 443) throw const ApiRefused('port');
      if (!uri.host.contains('.') || uri.userInfo.isNotEmpty) {
        throw const ApiRefused('address');
      }
      if (endpoints.any((e) => e['address'] == address && e['id'] != id)) {
        throw const ApiRefused('same');
      }
      if (action == 'new' && endpoints.length >= mostEndpoints) {
        throw const ApiRefused('most');
      }
    }
    final secret = 'whsec_${const Uuid().v4().replaceAll('-', '')}';
    switch (action) {
      case 'new':
        final made = const Uuid().v4();
        endpoints.add({'id': made, ...data, 'state': 'on', 'made_by': _me});
        return (id: made, secret: secret);
      case 'save':
        found!.addAll(data);
      case 'on':
        if (found!['state'] == 'check') throw const ApiRefused('check');
        found['state'] = 'on';
      case 'off':
        found!['state'] = 'off';
      case 'keep':
        found!.addAll({'state': 'on', 'made_by': _me});
        return (id: id, secret: secret);
      case 'secret':
        return (id: id, secret: secret);
      case 'test':
        if (found!['state'] != 'on') throw const ApiRefused('off');
        found.addAll({'last_at': _moment, 'last_result': 'delivered'});
        deliveries.insert(0, {
          'id': const Uuid().v4(),
          'endpoint': id,
          'event': 'test.ping',
          'state': 'delivered',
          'created_at': _moment,
          'code': 200,
          'ms': 0,
          'tries': 1,
          'reply': 'ok',
          'body': {
            'event': 'test.ping',
            'data': {'message': 'A test from Tapish.'},
          },
          'tried': [
            {'at': _moment},
          ],
        });
      case 'delete':
        endpoints.remove(found);
        deliveries.removeWhere((d) => d['endpoint'] == id);
    }
    return (id: id, secret: null);
  }

  @override
  Future<List<Delivery>> log(String endpoint) async => [
    for (final d in deliveries)
      if (d['endpoint'] == endpoint) Delivery(d),
  ];

  @override
  Future<bool> sendAgain(String delivery) async {
    final row = deliveries.where((d) => d['id'] == delivery).firstOrNull;
    if (row == null) return false;
    row.addAll({'state': 'delivered', 'code': 200, 'reply': 'ok'});
    return true;
  }
}
