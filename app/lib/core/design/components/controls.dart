import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/theme.dart';

enum ButtonKind { primary, secondary, ghost, destructive }

/// A text button. While [loading] it keeps its size and cannot be pressed.
class TapishButton extends StatelessWidget {
  const TapishButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.kind = ButtonKind.primary,
    this.icon,
    this.mark,
    this.large = false,
    this.expand = false,
    this.loading = false,
    this.loadingLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final TapishIconData? icon;

  /// The sign of another company, in its own colours.
  final Widget? mark;
  final bool large;
  final bool expand;
  final bool loading;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onPressed: loading ? null : onPressed,
      label: loading ? loadingLabel : null,
      builder: (context, s) {
        final off = s.disabled && !loading;
        final (Color fill, Color text, Color border) = switch (kind) {
          _ when off && kind == ButtonKind.ghost => (
            Colors.transparent,
            c.inkDisabled,
            Colors.transparent,
          ),
          _ when off => (c.disabledFill, c.inkDisabled, c.disabledRule),
          ButtonKind.primary => (
            s.pressed
                ? c.actionPressed
                : s.hover
                ? c.actionHover
                : c.action,
            c.onAction,
            Colors.transparent,
          ),
          ButtonKind.destructive => (
            s.pressed
                ? c.crimsonFillPressed
                : s.hover
                ? c.crimsonFillHover
                : c.crimsonFill,
            c.onCrimson,
            Colors.transparent,
          ),
          ButtonKind.secondary => (
            Color.alphaBlend(stateLayer(c, s), c.surfaceRaised),
            c.ink,
            c.ruleStrong,
          ),
          ButtonKind.ghost => (stateLayer(c, s), c.ink, Colors.transparent),
        };
        final style = large
            ? TapishType.label.copyWith(fontSize: 15)
            : TapishType.label;
        return AnimatedContainer(
          duration: TapishMotion.of(context, TapishMotion.fast),
          width: expand ? double.infinity : null,
          constraints: BoxConstraints(
            minHeight: large ? TapishSize.controlLg : TapishSize.controlMd,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: TapishSpace.s4,
            vertical: TapishSpace.s1,
          ),
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(TapishRadius.md),
          ),
          child: DefaultTextStyle(
            style: style.copyWith(color: text),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: TapishSpace.s2,
              children: [
                if (loading)
                  TapishSpinner(color: text)
                else if (icon != null)
                  TapishIcon(icon!)
                else
                  ?mark,
                Flexible(child: Text(label)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class TapishSpinner extends StatelessWidget {
  const TapishSpinner({super.key, this.color, this.size = TapishSize.iconSm});

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CircularProgressIndicator(
      // With reduced motion the arc stands still.
      value: MediaQuery.disableAnimationsOf(context) ? .7 : null,
      strokeWidth: TapishStroke.focus,
      color: color ?? context.colors.ink,
      backgroundColor: Colors.transparent,
    ),
  );
}

/// A button that shows only an icon. [label] is its name and its tooltip.
class TapishIconButton extends StatelessWidget {
  const TapishIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
    this.bordered = false,
    this.selected,
  });

  final TapishIconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool bordered;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Pressable(
        onPressed: onPressed,
        label: label,
        selected: selected,
        builder: (context, s) => AnimatedContainer(
          duration: TapishMotion.of(context, TapishMotion.fast),
          width: TapishSize.controlMd,
          height: TapishSize.controlMd,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: (selected ?? false) ? c.selectedWash : stateLayer(c, s),
            border: bordered
                ? Border.all(color: s.disabled ? c.disabledRule : c.ruleStrong)
                : null,
            borderRadius: BorderRadius.circular(TapishRadius.md),
          ),
          child: TapishIcon(icon, color: s.disabled ? c.inkDisabled : c.ink),
        ),
      ),
    );
  }
}

/// Two or more choices of which one is on.
class TapishSegmented<T> extends StatelessWidget {
  const TapishSegmented({
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(TapishSpace.half),
      decoration: BoxDecoration(
        color: c.bg2,
        border: Border.all(color: c.rule),
        borderRadius: BorderRadius.circular(TapishRadius.md),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final MapEntry(:key, value: text) in options.entries)
            Flexible(
              child: Pressable(
                onPressed: onChanged == null ? null : () => onChanged!(key),
                selected: key == value,
                radius: TapishRadius.md - TapishSpace.half,
                builder: (context, s) => AnimatedContainer(
                  duration: TapishMotion.of(context, TapishMotion.fast),
                  constraints: const BoxConstraints(
                    minHeight: TapishSize.controlMd,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: TapishSpace.s4,
                    vertical: TapishSpace.s1h,
                  ),
                  decoration: BoxDecoration(
                    color: key == value ? c.surfaceRaised : stateLayer(c, s),
                    border: Border.all(
                      color: key == value ? c.ruleStrong : Colors.transparent,
                    ),
                    borderRadius: BorderRadius.circular(
                      TapishRadius.md - TapishSpace.half,
                    ),
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      text,
                      style: TapishType.label.copyWith(
                        color: s.disabled
                            ? c.inkDisabled
                            : key == value
                            ? c.ink
                            : c.ink2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A labelled text field with help or an error under it.
class TapishField extends StatefulWidget {
  const TapishField({
    required this.label,
    super.key,
    this.controller,
    this.hint,
    this.help,
    this.error,
    this.icon,
    this.enabled = true,
    this.showLabel = true,
    this.lines = 1,
    this.onChanged,
    this.onSubmitted,
    this.keepsFocus = false,
    this.focusNode,
    this.keyboard,
    this.autofill,
    this.obscured = false,
    this.trailing,
    this.style,
    this.inputFormatters,
    this.textInputAction,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? help;
  final String? error;
  final TapishIconData? icon;
  final bool enabled;
  final bool showLabel;
  final int lines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// For a field that takes one thing after another: Enter does not leave it.
  /// Leaving and coming back would lose what is typed next in a browser.
  final bool keepsFocus;
  final FocusNode? focusNode;
  final TextInputType? keyboard;
  final Iterable<String>? autofill;

  /// Hides what is typed, for passwords.
  final bool obscured;

  /// A small control inside the field, at its end.
  final Widget? trailing;
  final TextStyle? style;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;

  @override
  State<TapishField> createState() => _TapishFieldState();
}

class _TapishFieldState extends State<TapishField> {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final forced = ForcedState.of(context) ?? PressState.rest;
    final error = widget.error;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderSide: BorderSide(color: color, width: width),
          borderRadius: BorderRadius.circular(TapishRadius.md),
        );
    final edge = error != null
        ? border(c.crimson, TapishStroke.emphasis)
        : forced.focus
        ? border(c.focus, TapishStroke.focus)
        : border(forced.hover ? c.ink2 : c.ruleStrong);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s1h,
      children: [
        if (widget.showLabel)
          ExcludeSemantics(
            child: Text(
              widget.label,
              style: TapishType.label.copyWith(color: c.ink),
            ),
          ),
        Semantics(
          // Its name is the label alone, not also the words that follow it.
          container: true,
          label: widget.label,
          child: TextField(
            controller: widget.controller,
            enabled: widget.enabled,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            onEditingComplete: widget.keepsFocus
                ? widget.controller?.clearComposing ?? () {}
                : null,
            focusNode: widget.focusNode,
            keyboardType: widget.keyboard,
            autofillHints: widget.enabled ? widget.autofill : null,
            obscureText: widget.obscured,
            autocorrect: !widget.obscured && widget.autofill == null,
            enableSuggestions: !widget.obscured && widget.autofill == null,
            inputFormatters: widget.inputFormatters,
            // Any other action opens the line to the browser anew, and with a
            // screen reader on nothing typed after that arrives.
            textInputAction: widget.keepsFocus && kIsWeb
                ? TextInputAction.unspecified
                : widget.textInputAction,
            minLines: widget.lines,
            maxLines: widget.lines,
            style: (widget.style ?? TapishType.bodyLg).copyWith(
              color: widget.enabled ? c.ink : c.inkDisabled,
            ),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: TapishType.bodyLg.copyWith(
                color: widget.enabled ? c.ink3 : c.inkDisabled,
              ),
              filled: true,
              fillColor: widget.enabled ? c.surfaceRaised : c.disabledFill,
              hoverColor: Colors.transparent,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: TapishSpace.s3,
                vertical: TapishSpace.s3,
              ),
              prefixIcon: widget.icon == null
                  ? null
                  : Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: TapishSpace.s3,
                          end: TapishSpace.s2,
                        ),
                        child: TapishIcon(widget.icon!, color: c.ink2),
                      ),
                    ),
              prefixIconConstraints: const BoxConstraints(),
              suffixIcon: widget.trailing,
              suffixIconConstraints: const BoxConstraints(),
              enabledBorder: edge,
              disabledBorder: border(c.disabledRule),
              focusedBorder: border(
                error == null ? c.focus : c.crimson,
                TapishStroke.focus,
              ),
            ),
          ),
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TapishSpace.s1h,
              children: [
                TapishIcon(
                  TapishIcons.error,
                  size: TapishSize.iconSm,
                  color: c.crimson,
                ),
                Flexible(
                  child: Text(
                    error,
                    style: TapishType.caption.copyWith(color: c.crimson),
                  ),
                ),
              ],
            ),
          )
        else if (widget.help != null)
          Text(widget.help!, style: TapishType.caption.copyWith(color: c.ink3)),
      ],
    );
  }
}

enum CheckKind { checkbox, radio, toggle }

/// A checkbox, radio button or switch with its words. All of it is pressable.
class TapishCheck extends StatelessWidget {
  const TapishCheck({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
    this.kind = CheckKind.checkbox,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final CheckKind kind;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // In a stretched column it stays at the start of the line.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      heightFactor: 1,
      child: Pressable(
        button: false,
        checked: value,
        onPressed: onChanged == null ? null : () => onChanged!(!value),
        builder: (context, s) {
          final on = s.disabled ? c.inkDisabled : c.ink;
          final edge = s.disabled
              ? c.disabledRule
              : value
              ? c.ink
              : s.hover
              ? c.ink2
              : c.ruleStrong;
          final mark = switch (kind) {
            CheckKind.toggle => AnimatedContainer(
              duration: TapishMotion.of(context, TapishMotion.base),
              curve: TapishMotion.curve,
              width: TapishSize.switchWidth,
              height: TapishSize.switchHeight,
              padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s1),
              alignment: value
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              decoration: BoxDecoration(
                color: value ? on : c.surfaceRaised,
                border: Border.all(color: edge),
                borderRadius: BorderRadius.circular(TapishRadius.full),
              ),
              child: Container(
                width: TapishSize.switchThumb,
                height: TapishSize.switchThumb,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? c.onInk : edge,
                ),
              ),
            ),
            _ => Container(
              width: TapishSize.check,
              height: TapishSize.check,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: value && kind == CheckKind.checkbox
                    ? on
                    : c.surfaceRaised,
                border: Border.all(
                  color: edge,
                  width: value ? TapishStroke.emphasis : TapishStroke.control,
                ),
                borderRadius: BorderRadius.circular(
                  kind == CheckKind.radio ? TapishRadius.full : TapishRadius.sm,
                ),
              ),
              child: !value
                  ? null
                  : kind == CheckKind.radio
                  ? Container(
                      width: TapishSpace.s2h,
                      height: TapishSpace.s2h,
                      decoration: BoxDecoration(
                        color: on,
                        shape: BoxShape.circle,
                      ),
                    )
                  : TapishIcon(TapishIcons.glyphCheck, color: c.onInk),
            ),
          };
          return Row(
            mainAxisSize: MainAxisSize.min,
            spacing: TapishSpace.s2h,
            children: [
              // A pressed mark darkens; the ring stays clear of the last letter.
              ColorFiltered(
                colorFilter: ColorFilter.mode(
                  s.pressed ? c.statePressed : Colors.transparent,
                  BlendMode.srcATop,
                ),
                child: mark,
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: TapishSpace.s1,
                  ),
                  child: Text(
                    label,
                    style: TapishType.body.copyWith(
                      color: s.disabled ? c.inkDisabled : c.ink,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
