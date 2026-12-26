import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:tapish/core/platform/push_state.dart';
import 'package:web/web.dart';

DevicePush devicePush() => _WebPush();

/// Push of the browser itself, without a service of somebody else. Its own
/// small worker, web/push_sw.js, does nothing but show them.
class _WebPush implements DevicePush {
  static const _scope = '/push/';

  bool get _can =>
      window.has('PushManager') &&
      window.has('Notification') &&
      (window.navigator as JSObject).has('serviceWorker');

  Future<PushSubscription?> _now() async {
    final found = await window.navigator.serviceWorker
        .getRegistration(_scope)
        .toDart;
    return found == null
        ? null
        : await found.pushManager.getSubscription().toDart;
  }

  @override
  Future<PushState> state() async {
    if (!_can) return PushState.cannot;
    if (Notification.permission == 'denied') return PushState.blocked;
    if (Notification.permission != 'granted') return PushState.off;
    return await _now() == null ? PushState.off : PushState.on;
  }

  @override
  Future<String?> address() async => _can ? (await _now())?.endpoint : null;

  @override
  Future<PushTicket?> turnOn(String? key) async {
    if (!_can || key == null) return null;
    final allowed = await Notification.requestPermission().toDart;
    if (allowed.toDart != 'granted') return null;
    try {
      final worker = await window.navigator.serviceWorker
          .register('/push_sw.js'.toJS, RegistrationOptions(scope: _scope))
          .toDart;
      for (var i = 0; worker.active == null && i < 50; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      // One made with another key cannot be used.
      await (await worker.pushManager.getSubscription().toDart)
          ?.unsubscribe()
          .toDart;
      final made = await worker.pushManager
          .subscribe(
            PushSubscriptionOptionsInit(
              userVisibleOnly: true,
              applicationServerKey: base64Url
                  .decode(base64Url.normalize(key))
                  .toJS,
            ),
          )
          .toDart;
      String part(String name) => base64Url
          .encode(Uint8List.view(made.getKey(name)!.toDart))
          .replaceAll('=', '');
      return PushTicket(
        kind: 'web',
        address: made.endpoint,
        name: browserName(window.navigator.userAgent),
        p256dh: part('p256dh'),
        auth: part('auth'),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<void> turnOff() async {
    if (_can) await (await _now())?.unsubscribe().toDart;
  }

  @override
  late final Stream<String> opened = _messages();

  Stream<String> _messages() {
    if (!_can) return const Stream.empty();
    final said = StreamController<String>.broadcast();
    window.navigator.serviceWorker.addEventListener(
      'message',
      (MessageEvent event) {
        final data = event.data.dartify();
        if (data case {'tapish': 'open', 'path': final String path}) {
          said.add(path);
        }
      }.toJS,
    );
    return said.stream;
  }
}

/// "Chrome, Windows": enough to know which device it is.
String browserName(String agent) {
  String first(Map<String, String> names) => names.entries
      .firstWhere(
        (e) => agent.contains(e.key),
        orElse: () => const MapEntry('', 'Browser'),
      )
      .value;
  final browser = first(const {
    'Edg': 'Edge',
    'OPR/': 'Opera',
    'Firefox/': 'Firefox',
    'Chrome/': 'Chrome',
    'Safari/': 'Safari',
  });
  final system = first(const {
    'iPhone': 'iPhone',
    'iPad': 'iPad',
    'Android': 'Android',
    'Windows': 'Windows',
    'Mac OS': 'Mac',
    'Linux': 'Linux',
  });
  return '$browser, $system';
}
