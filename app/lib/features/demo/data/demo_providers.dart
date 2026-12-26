import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Set in main() before the app starts.
final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('Set in main()'),
);

/// Whether this is the demo: the real app with sample data and no server.
final demoProvider = Provider<bool>((ref) => false);

/// Goes into the demo, starts it anew, and leaves it.
abstract interface class DemoSwitch {
  /// Kept on the device, so that loading the page again stays in the demo.
  static const key = 'demo.on';

  Future<void> enter();
  Future<void> leave();
}

final demoSwitchProvider = Provider<DemoSwitch>(
  (ref) => throw StateError('Set by the root of the app'),
);

/// Where the app starts. Null is the address it was opened with.
final startProvider = Provider<String?>((ref) => null);

/// Small choices kept on the device. Resetting the demo forgets them.
@immutable
class DemoSettings {
  const DemoSettings({required this.introSeen, required this.theme});

  final bool introSeen;
  final ThemeMode theme;
}

class DemoSettingsNotifier extends Notifier<DemoSettings> {
  static const _intro = 'demo.introSeen';
  static const _theme = 'demo.theme';

  SharedPreferences get _store => ref.read(preferencesProvider);

  @override
  DemoSettings build() => DemoSettings(
    introSeen: _store.getBool(_intro) ?? false,
    theme:
        ThemeMode.values.asNameMap()[_store.getString(_theme)] ??
        ThemeMode.system,
  );

  Future<void> closeIntro() async {
    await _store.setBool(_intro, true);
    state = build();
  }

  Future<void> setTheme(ThemeMode mode) async {
    await _store.setString(_theme, mode.name);
    state = build();
  }

  Future<void> reset() async {
    for (final key in [_intro, _theme]) {
      await _store.remove(key);
    }
    state = build();
  }
}

final demoSettingsProvider =
    NotifierProvider<DemoSettingsNotifier, DemoSettings>(
      DemoSettingsNotifier.new,
    );
