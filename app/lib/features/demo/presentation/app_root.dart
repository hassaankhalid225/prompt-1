import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/app.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/data/demo_server.dart';

/// The whole app, with its real services or with those of the demo. Changing
/// between the two starts the app anew, so nothing of one reaches the other.
class AppRoot extends StatefulWidget {
  const AppRoot({
    required this.preferences,
    super.key,
    this.overrides = const [],
    this.demo,
  });

  final SharedPreferences preferences;

  /// The real services. The demo has its own.
  final List<Override> overrides;

  /// Set when the app starts in the demo.
  final DemoServer? demo;

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> implements DemoSwitch {
  late DemoServer? _demo = widget.demo;

  /// Where the app starts. Null is the address it was opened with.
  String? _start;
  int _starts = 0;

  void _restart(DemoServer? demo, String at) {
    if (!mounted) return;
    setState(() {
      _demo = demo;
      _start = at;
      _starts++;
    });
  }

  @override
  Future<void> enter() async {
    final demo = await DemoServer.load(rootBundle);
    await widget.preferences.setBool(DemoSwitch.key, true);
    _restart(demo, Routes.today);
  }

  @override
  Future<void> leave() async {
    await widget.preferences.remove(DemoSwitch.key);
    _restart(null, Routes.welcome);
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    key: ValueKey(_starts),
    // A failed read is shown with a "Try again" button, not retried in the
    // background.
    retry: (_, _) => null,
    overrides: [
      demoSwitchProvider.overrideWithValue(this),
      startProvider.overrideWithValue(_start),
      if (_demo case final demo?)
        ...demo.overrides(widget.preferences)
      else ...[
        preferencesProvider.overrideWithValue(widget.preferences),
        ...widget.overrides,
      ],
    ],
    child: const TapishApp(),
  );
}
