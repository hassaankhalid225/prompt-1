import 'package:tapish/core/sync/domain/sync_server.dart';

typedef Json = Map<String, Object?>;

/// The ways to tell a person outside the app. Slack and Telegram share one
/// choice.
enum AlertWay { push, email, chat }

/// The rows of the settings, with their starting settings for push, email and
/// chat. Null: not offered there. The same as private.alert_starts() of the
/// database; a test compares them.
enum AlertKind {
  hot(push: true, email: false, chat: true),
  lead(push: true, email: false, chat: false),
  assigned(push: true, email: false, chat: false),
  replied(push: true, email: true, chat: true),
  approval(push: true, email: false, chat: false),
  booked(push: true, email: true, chat: false),
  document(push: true, email: true, chat: true),
  opened(push: false, email: false, chat: false),
  paid(push: true, email: true, chat: false),
  words(push: true, email: false, chat: false),
  bounced(push: true, email: false, chat: false),
  automation(push: true, email: false, chat: false),
  team(push: false, email: false, chat: false),
  connection(push: true, email: true, chat: null);

  const AlertKind({
    required this.push,
    required this.email,
    required this.chat,
  });

  final bool push;
  final bool email;
  final bool? chat;

  bool? starts(AlertWay way) => switch (way) {
    AlertWay.push => push,
    AlertWay.email => email,
    AlertWay.chat => chat,
  };
}

/// What a person chose, as it stands in accounts.alerts.
extension type const AlertChoices(Json json) {
  AlertChoices.of(Object? value)
    : this({...?(value as Map?)?.cast<String, Object?>()});

  Json _part(String name) => {
    ...?(json[name] as Map?)?.cast<String, Object?>(),
  };

  AlertChoices _with(String name, Json values) => AlertChoices({
    ...json,
    name: {..._part(name), ...values},
  });

  bool on(AlertWay way, AlertKind kind) =>
      _part(way.name)[kind.name] as bool? ?? kind.starts(way) ?? false;
  AlertChoices set(AlertWay way, AlertKind kind, {required bool on}) =>
      _with(way.name, {kind.name: on});

  bool get quiet => _part('quiet')['on'] as bool? ?? false;
  int get quietFrom => _minutes(_part('quiet')['from'], 22 * 60);
  int get quietTo => _minutes(_part('quiet')['to'], 7 * 60);
  List<int> get quietDays =>
      (_part('quiet')['days'] as List?)?.cast<int>() ??
      const [1, 2, 3, 4, 5, 6, 7];
  List<String> get still =>
      (_part('quiet')['still'] as List?)?.cast<String>() ?? const [];
  AlertChoices setQuiet({
    bool? on,
    int? from,
    int? to,
    List<int>? days,
    List<String>? still,
  }) => _with('quiet', {
    'on': ?on,
    'from': ?_clock(from),
    'to': ?_clock(to),
    'days': ?days,
    'still': ?still,
  });

  bool get digest => _part('digest')['on'] as bool? ?? true;
  int get digestAt => _minutes(_part('digest')['at'], 8 * 60);
  bool get weekdaysOnly => _part('digest')['weekdays'] as bool? ?? false;
  AlertChoices setDigest({bool? on, int? at, bool? weekdays}) =>
      _with('digest', {'on': ?on, 'at': ?_clock(at), 'weekdays': ?weekdays});

  bool get weekly => json['weekly'] as bool? ?? true;
  AlertChoices setWeekly({required bool on}) =>
      AlertChoices({...json, 'weekly': on});

  static int _minutes(Object? clock, int start) {
    final [hour, minute] = switch (clock) {
      final String text => text.split(':').map(int.parse).toList(),
      _ => [start ~/ 60, start % 60],
    };
    return hour * 60 + minute;
  }

  static String? _clock(int? minutes) => minutes == null
      ? null
      : '${'${minutes ~/ 60}'.padLeft(2, '0')}:'
            '${'${minutes % 60}'.padLeft(2, '0')}';
}

/// What this server can do. Null or false: not set up, so not shown.
class AlertServices {
  const AlertServices({
    this.pushKey,
    this.phone = false,
    this.slack,
    this.telegram,
  });

  AlertServices.of(Json json)
    : pushKey = json['push'] as String?,
      phone = json['phone'] as bool? ?? false,
      slack = json['slack'] as String?,
      telegram = json['telegram'] as String?;

  /// The public key for push in browsers.
  final String? pushKey;
  final bool phone;

  /// The number of our app at Slack.
  final String? slack;

  /// The name of our bot, without @.
  final String? telegram;

  bool get chat => slack != null || telegram != null;
}

extension type AlertDevice(Json json) {
  String get id => json['id']! as String;
  String get name => json['name'] as String? ?? '';
  bool get details => json['details'] as bool? ?? false;
}

extension type AlertChat(Json json) {
  String get id => json['id']! as String;
  bool get isSlack => json['channel'] == 'slack';
  String get name => json['name'] as String? ?? '';
  bool get details => json['details'] as bool? ?? false;
  bool get broken => json['problem'] != null;
}

class AlertSetup {
  const AlertSetup(
    this.services, {
    this.devices = const [],
    this.chats = const [],
    this.here,
  });

  final AlertServices services;
  final List<AlertDevice> devices;
  final List<AlertChat> chats;

  /// The number of this device, when push is on here.
  final String? here;

  AlertSetup at(String? here) =>
      AlertSetup(services, devices: devices, chats: chats, here: here);
}

class AlertRefused extends ServerTrouble {
  const AlertRefused(this.why);

  final String why;
}

abstract interface class AlertServer {
  Future<AlertSetup> all(String workspaceId);

  /// Stores this device. Returns its number.
  Future<String> addDevice(Json ticket);

  /// Forgets a device by its number, or this one by its address.
  Future<void> forget({String? id, String? address});
  Future<void> setDetails(String id, {required bool on});
  Future<void> disconnect(String chatId);

  /// A code for connecting one chat. It works once and for ten minutes.
  Future<String> code(String workspaceId, String channel);

  /// Finishes what Slack began. Returns the name of the channel.
  Future<String> finishSlack(String code, String state);
  Future<void> test(String workspaceId);
}
