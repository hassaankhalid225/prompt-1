import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/features/demo/domain/workspace.dart';

/// Set in main() before the app starts.
final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('Set in main()'),
);

/// The sample workspace. It is a file inside the app: no network, no account.
final workspaceProvider = FutureProvider<Workspace>((ref) async {
  final text = await rootBundle.loadString('assets/demo/workspace.json');
  return Workspace.fromJson(jsonDecode(text) as Map<String, Object?>);
});

/// Small choices kept on the device. Resetting the demo forgets them.
@immutable
class DemoSettings {
  const DemoSettings({
    required this.introSeen,
    required this.sidePaneOpen,
    required this.theme,
  });

  final bool introSeen;
  final bool sidePaneOpen;
  final ThemeMode theme;
}

class DemoSettingsNotifier extends Notifier<DemoSettings> {
  static const _intro = 'demo.introSeen';
  static const _pane = 'demo.sidePaneOpen';
  static const _theme = 'demo.theme';

  SharedPreferences get _store => ref.read(preferencesProvider);

  @override
  DemoSettings build() => DemoSettings(
    introSeen: _store.getBool(_intro) ?? false,
    sidePaneOpen: _store.getBool(_pane) ?? true,
    theme:
        ThemeMode.values.asNameMap()[_store.getString(_theme)] ??
        ThemeMode.system,
  );

  Future<void> closeIntro() async {
    await _store.setBool(_intro, true);
    state = build();
  }

  Future<void> showSidePane({required bool open}) async {
    await _store.setBool(_pane, open);
    state = build();
  }

  Future<void> setTheme(ThemeMode mode) async {
    await _store.setString(_theme, mode.name);
    state = build();
  }

  Future<void> reset() async {
    for (final key in [_intro, _pane, _theme]) {
      await _store.remove(key);
    }
    state = build();
  }
}

final demoSettingsProvider =
    NotifierProvider<DemoSettingsNotifier, DemoSettings>(
      DemoSettingsNotifier.new,
    );
