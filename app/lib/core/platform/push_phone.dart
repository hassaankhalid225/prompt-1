import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:tapish/core/platform/push_state.dart';

const _project = String.fromEnvironment('FIREBASE_PROJECT_ID');
const _sender = String.fromEnvironment('FIREBASE_SENDER_ID');
const _androidApp = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
const _androidKey = String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
const _iosApp = String.fromEnvironment('FIREBASE_IOS_APP_ID');
const _iosKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');

/// Phones get push through Firebase, in a build that has its public values.
DevicePush devicePush() {
  final (app, key) = switch (defaultTargetPlatform) {
    TargetPlatform.android => (_androidApp, _androidKey),
    TargetPlatform.iOS => (_iosApp, _iosKey),
    _ => ('', ''),
  };
  return [_project, _sender, app, key].any((value) => value.isEmpty)
      ? const NoPush()
      : _PhonePush(
          FirebaseOptions(
            apiKey: key,
            appId: app,
            messagingSenderId: _sender,
            projectId: _project,
          ),
        );
}

class _PhonePush implements DevicePush {
  _PhonePush(this._options);

  final FirebaseOptions _options;
  late final Future<FirebaseApp> _ready = Firebase.initializeApp(
    options: _options,
  );
  String? _address;

  Future<FirebaseMessaging> get _messages async {
    await _ready;
    return FirebaseMessaging.instance;
  }

  bool _allows(NotificationSettings settings) => const {
    AuthorizationStatus.authorized,
    AuthorizationStatus.provisional,
  }.contains(settings.authorizationStatus);

  Future<String?> _register() async {
    final messages = await _messages;
    final told = messages.onRegistered.first;
    await messages.register();
    return _address = await told.timeout(const Duration(seconds: 20));
  }

  @override
  Future<PushState> state() async {
    try {
      final settings = await (await _messages).getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return PushState.blocked;
      }
      return _allows(settings) ? PushState.on : PushState.off;
    } on Object {
      return PushState.cannot;
    }
  }

  @override
  Future<String?> address() async {
    if (await state() != PushState.on) return null;
    try {
      return _address ?? await _register();
    } on Object {
      return null;
    }
  }

  @override
  Future<PushTicket?> turnOn(String? key) async {
    try {
      final messages = await _messages;
      if (!_allows(await messages.requestPermission())) return null;
      final address = await _register();
      return address == null
          ? null
          : PushTicket(
              kind: 'phone',
              address: address,
              name: defaultTargetPlatform == TargetPlatform.iOS
                  ? 'iPhone or iPad'
                  : 'Android phone',
            );
    } on Object {
      return null;
    }
  }

  @override
  Future<void> turnOff() async {
    try {
      await (await _messages).unregister();
      _address = null;
    } on Object {
      // The server forgets the device all the same.
    }
  }

  @override
  late final Stream<String> opened = _opened();

  Stream<String> _opened() async* {
    final messages = await _messages;
    final first = await messages.getInitialMessage();
    if (first?.data['path'] case final String path) yield path;
    yield* FirebaseMessaging.onMessageOpenedApp
        .map((message) => message.data['path'])
        .where((path) => path is String)
        .cast<String>();
  }
}
