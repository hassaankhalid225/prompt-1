import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';

/// How a control looks right now.
@immutable
class PressState {
  const PressState({
    this.hover = false,
    this.focus = false,
    this.pressed = false,
    this.disabled = false,
  });

  static const rest = PressState();

  final bool hover;
  final bool focus;
  final bool pressed;
  final bool disabled;
}

/// Shows its subtree in one fixed state. Only the component gallery uses it.
class ForcedState extends InheritedWidget {
  const ForcedState({required this.state, required super.child, super.key});

  final PressState state;

  static PressState? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ForcedState>()?.state;

  @override
  bool updateShouldNotify(ForcedState oldWidget) => oldWidget.state != state;
}

/// The base of every control: pointer, touch, keyboard, focus ring, screen
/// reader role and a touch target of at least 48 in both directions.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.builder,
    required this.onPressed,
    super.key,
    this.label,
    this.radius = TapishRadius.md,
    this.selected,
    this.checked,
    this.button = true,
    this.excludeChild = false,
    this.minTarget = true,
    this.insetRing = false,
    this.onKey,
  });

  final Widget Function(BuildContext context, PressState state) builder;
  final VoidCallback? onPressed;
  final String? label;
  final double radius;
  final bool? selected;
  final bool? checked;
  final bool button;

  /// True when [label] says everything and the visible text is not read.
  final bool excludeChild;
  final bool minTarget;

  /// Draws the ring inside, for a full-width row whose edges are clipped.
  final bool insetRing;

  /// Sees a key before Enter and Space press the control.
  final KeyEventResult Function(KeyEvent event)? onKey;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hover = false;
  bool _focus = false;
  bool _pressed = false;
  late final _node = FocusNode(
    onKeyEvent: (_, event) =>
        widget.onKey?.call(event) ?? KeyEventResult.ignored,
  );

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  void _activate() {
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final state =
        ForcedState.of(context) ??
        PressState(
          hover: _hover && enabled,
          focus: _focus,
          pressed: _pressed && enabled,
          disabled: !enabled,
        );
    final colors = context.colors;
    final gap = widget.insetRing
        ? -TapishStroke.focus
        : TapishStroke.focus + TapishStroke.focusOffset;
    Widget child = Stack(
      clipBehavior: Clip.none,
      // The control decides its own size; the ring only follows it.
      fit: StackFit.passthrough,
      children: [
        widget.builder(context, state),
        if (state.focus)
          PositionedDirectional(
            start: widget.insetRing ? 0 : -gap,
            end: widget.insetRing ? 0 : -gap,
            top: widget.insetRing ? 0 : -gap,
            bottom: widget.insetRing ? 0 : -gap,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: colors.focus,
                    width: TapishStroke.focus,
                  ),
                  borderRadius: BorderRadius.circular(
                    widget.insetRing ? TapishRadius.xs : widget.radius + gap,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    if (widget.minTarget) {
      child = ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: TapishSize.touch,
          minHeight: TapishSize.touch,
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      );
    }
    return Semantics(
      container: true,
      button: widget.button,
      enabled: enabled,
      selected: widget.selected,
      checked: widget.checked,
      label: widget.label,
      child: FocusableActionDetector(
        focusNode: _node,
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        onShowHoverHighlight: (v) => setState(() => _hover = v),
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? _activate : null,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          child: ExcludeSemantics(excluding: widget.excludeChild, child: child),
        ),
      ),
    );
  }
}

/// The wash a neutral control shows on hover and press.
Color stateLayer(TapishColors c, PressState s) => s.pressed
    ? c.statePressed
    : s.hover
    ? c.stateHover
    : c.stateHover.withValues(alpha: 0);
