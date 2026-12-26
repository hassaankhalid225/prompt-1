import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Whether this device usually has a keyboard.
bool get hasKeyboard => switch (defaultTargetPlatform) {
  TargetPlatform.android || TargetPlatform.iOS => false,
  _ => true,
};

/// Listens to the keyboard for the whole app. A web page has no focus until
/// something in it is pressed, so shortcuts can't wait for one.
class AppKeys {
  AppKeys._();

  static final instance = AppKeys._();

  final List<_PlaceKeysState> _places = [];
  DateTime? _firstKey;

  /// Off for people whose tools press single keys.
  bool singleKeys = true;

  /// How long a second key may follow the first.
  static const pause = Duration(seconds: 1);

  void _add(_PlaceKeysState place) {
    if (_places.isEmpty) HardwareKeyboard.instance.addHandler(_pressed);
    _places.add(place);
  }

  void _remove(_PlaceKeysState place) {
    _places.remove(place);
    if (_places.isEmpty) HardwareKeyboard.instance.removeHandler(_pressed);
  }

  static bool get _typing =>
      primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>() !=
          null ||
      primaryFocus?.context?.widget is EditableText;

  bool _pressed(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final keyboard = HardwareKeyboard.instance;
    final open = _places.where((p) => p._active).toList();
    // What came last is the nearest to the person.
    for (final place in open.reversed) {
      for (final MapEntry(:key, :value) in place.widget.commands.entries) {
        if ((keyboard.isControlPressed || keyboard.isMetaPressed) &&
            !keyboard.isAltPressed &&
            !keyboard.isShiftPressed &&
            event.logicalKey == key) {
          value();
          return true;
        }
      }
    }
    final sign = event.character?.toLowerCase();
    if (_typing ||
        keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        keyboard.isAltPressed) {
      _firstKey = null;
      return false;
    }
    for (final place in open.reversed) {
      if (place.widget.keys[event.logicalKey] case final act?) {
        act();
        return true;
      }
    }
    if (!singleKeys || sign == null) return false;
    final first = _firstKey;
    _firstKey = null;
    if (first != null && DateTime.now().difference(first) < pause) {
      for (final place in open.reversed) {
        if (place.widget.signs['g $sign'] case final act?) {
          act();
          return true;
        }
      }
    }
    for (final place in open.reversed) {
      if (place.widget.signs[sign] case final act?) {
        act();
        return true;
      }
    }
    if (sign == 'g') {
      _firstKey = DateTime.now();
      return true;
    }
    return false;
  }
}

/// The shortcuts of a place, while it is on top and nothing covers it.
class PlaceKeys extends StatefulWidget {
  const PlaceKeys({
    required this.child,
    super.key,
    this.commands = const {},
    this.keys = const {},
    this.signs = const {},
  });

  /// With Ctrl or Cmd. They work while typing too.
  final Map<LogicalKeyboardKey, VoidCallback> commands;

  /// Keys that write nothing, such as Page Up.
  final Map<LogicalKeyboardKey, VoidCallback> keys;

  /// Single signs such as `c` and `?`, and pairs such as `g l`.
  final Map<String, VoidCallback> signs;
  final Widget child;

  @override
  State<PlaceKeys> createState() => _PlaceKeysState();
}

class _PlaceKeysState extends State<PlaceKeys> {
  bool _shown = true;

  bool get _active {
    if (!mounted || !_shown) return false;
    // A dialog lies over the route of the whole app, not of this place.
    Route<Object?>? top;
    Navigator.maybeOf(context, rootNavigator: true)?.popUntil((route) {
      top = route;
      return true;
    });
    if (top is PopupRoute) return false;
    return ModalRoute.of(context)?.isCurrent ?? true;
  }

  @override
  void initState() {
    super.initState();
    AppKeys.instance._add(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The other places stay alive behind the open one, without their tickers.
    _shown = TickerMode.valuesOf(context).enabled;
  }

  @override
  void dispose() {
    AppKeys.instance._remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
