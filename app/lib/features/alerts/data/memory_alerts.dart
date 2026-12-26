import 'package:tapish/features/alerts/domain/alerts.dart';

/// Devices and chats in memory, for the demo and the tests. Nothing is sent.
class MemoryAlerts implements AlertServer {
  MemoryAlerts({this.services = const AlertServices()});

  final AlertServices services;
  final List<Json> devices = [];
  final List<Json> chats = [];
  int tests = 0;

  /// The code that was given out last.
  String? given;
  int _made = 0;

  /// What the demo starts with.
  void learn() => chats.add({
    'id': 'demo-chat',
    'channel': 'slack',
    'name': '#leads, Northlight',
  });

  /// Somebody pressed Start in the chat with the bot.
  void pressStart(String name) =>
      chats.add({'id': 'chat-${++_made}', 'channel': 'telegram', 'name': name});

  @override
  Future<AlertSetup> all(String workspaceId) async => AlertSetup(
    services,
    devices: [
      for (final row in devices) AlertDevice({...row}),
    ],
    chats: [
      for (final row in chats) AlertChat({...row}),
    ],
  );

  @override
  Future<String> addDevice(Json ticket) async {
    devices.removeWhere((d) => d['address'] == ticket['address']);
    final id = 'device-${++_made}';
    devices.add({...ticket, 'id': id});
    return id;
  }

  @override
  Future<void> forget({String? id, String? address}) async =>
      devices.removeWhere(
        (d) => d['id'] == id || address != null && d['address'] == address,
      );

  @override
  Future<void> setDetails(String id, {required bool on}) async {
    for (final row in [...devices, ...chats]) {
      if (row['id'] == id) row['details'] = on;
    }
  }

  @override
  Future<void> disconnect(String chatId) async =>
      chats.removeWhere((c) => c['id'] == chatId);

  @override
  Future<String> code(String workspaceId, String channel) async =>
      given = '${++_made}'.padLeft(40, '0');

  @override
  Future<String> finishSlack(String code, String state) async {
    if (state != given) throw const AlertRefused('expired');
    chats
      ..removeWhere((c) => c['channel'] == 'slack')
      ..add({'id': 'chat-${++_made}', 'channel': 'slack', 'name': '#leads'});
    return '#leads';
  }

  @override
  Future<void> test(String workspaceId) async => tests++;
}
