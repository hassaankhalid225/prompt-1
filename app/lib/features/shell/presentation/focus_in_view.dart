import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';

/// On the bar that floats over the end of a page on a phone.
final GlobalKey dockKey = GlobalKey();

/// Keeps what has the focus where it can be seen: not outside the scrolled part
/// of a page and not under the floating bar.
///
/// Flutter scrolls to the next control by itself, but it does not know about the
/// bar, and it leaves out some jumps, such as the one from the end to the start.
class FocusInView extends StatefulWidget {
  const FocusInView({required this.child, super.key});

  final Widget child;

  @override
  State<FocusInView> createState() => _FocusInViewState();
}

class _FocusInViewState extends State<FocusInView> {
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_changed);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    // With a finger or a mouse the person sees what they press.
    if (_asked ||
        FocusManager.instance.highlightMode != FocusHighlightMode.traditional) {
      return;
    }
    _asked = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _asked = false;
      if (mounted) _show();
    });
  }

  void _show() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null || !context.mounted) return;
    final box = context.findRenderObject();
    final scroll = Scrollable.maybeOf(context, axis: Axis.vertical);
    final page = scroll?.context.findRenderObject();
    if (box is! RenderBox || page is! RenderBox || !box.hasSize) return;
    const ring = TapishSpace.s2;
    final place = box.localToGlobal(Offset.zero) & box.size;
    final from = page.localToGlobal(Offset.zero).dy + ring;
    var to = page.localToGlobal(Offset(0, page.size.height)).dy - ring;
    final dock = dockKey.currentContext?.findRenderObject();
    if (dock is RenderBox && dock.attached && !isIn(context, dockKey)) {
      to = min(to, dock.localToGlobal(Offset.zero).dy - ring);
    }
    // Something taller than the page shows its start.
    final by = place.top < from || place.height > to - from
        ? place.top - from
        : max(0, place.bottom - to).toDouble();
    if (by == 0) return;
    final position = scroll!.position;
    final target = (position.pixels + by).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() > 0.5) position.jumpTo(target);
  }

  static bool isIn(BuildContext context, GlobalKey key) {
    var found = false;
    context.visitAncestorElements((above) {
      found = identical(above.widget.key, key);
      return !found;
    });
    return found;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
