import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/theme.dart';

/// A raised card.
class TapishCard extends StatelessWidget {
  const TapishCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(TapishSpace.s4),
    this.raised = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool raised;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        border: Border.all(color: c.rule),
        borderRadius: BorderRadius.circular(TapishRadius.lg),
        boxShadow: raised ? context.elevation : null,
      ),
      child: child,
    );
  }
}

enum BannerKind { info, warning, error, offline }

/// A message that stays until it no longer applies.
class TapishBanner extends StatelessWidget {
  const TapishBanner({
    required this.title,
    super.key,
    this.text,
    this.kind = BannerKind.info,
    this.icon,
    this.action,
  });

  final String title;
  final String? text;
  final BannerKind kind;
  final TapishIconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final error = kind == BannerKind.error;
    final color = error ? c.crimson : c.ink;
    return Semantics(
      container: true,
      liveRegion: error || kind == BannerKind.offline,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TapishRadius.md),
        child: DecoratedBox(
          decoration: BoxDecoration(color: error ? c.crimsonWash : c.bg2),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(
                  color: error ? c.crimson : c.ruleStrong,
                  width: TapishStroke.selected,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                TapishSpace.s5,
                TapishSpace.s3,
                TapishSpace.s4,
                TapishSpace.s3,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s3,
                children: [
                  TapishIcon(
                    icon ??
                        switch (kind) {
                          BannerKind.info => TapishIcons.info,
                          BannerKind.warning => TapishIcons.warning,
                          BannerKind.error => TapishIcons.error,
                          BannerKind.offline => TapishIcons.offline,
                        },
                    color: error ? c.crimson : c.ink2,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TapishType.body
                              .copyWith(color: color)
                              .weight(600),
                        ),
                        if (text != null)
                          Text(
                            text!,
                            style: TapishType.body.copyWith(
                              color: error ? c.ink : c.ink2,
                            ),
                          ),
                        if (action != null)
                          Padding(
                            padding: const EdgeInsets.only(top: TapishSpace.s2),
                            child: action,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A grey shape in the place of something that is loading.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 14});

  final double? width;
  final double height;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: .55,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: FadeTransition(
      opacity: _pulse,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: context.colors.skeleton,
          borderRadius: BorderRadius.circular(TapishRadius.xs),
        ),
      ),
    ),
  );
}

/// The shape of a lead list while it loads.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({required this.label, super.key, this.rows = 5});

  final String label;
  final int rows;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: Column(
      children: [
        for (var i = 0; i < rows; i++)
          const Padding(
            padding: EdgeInsets.all(TapishSpace.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TapishSpace.s4,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: TapishSpace.s2,
                    children: [
                      FractionallySizedBox(
                        widthFactor: .8,
                        child: Skeleton(height: 16),
                      ),
                      FractionallySizedBox(widthFactor: .5, child: Skeleton()),
                    ],
                  ),
                ),
                Skeleton(width: 40, height: 28),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Nothing here, an error, or an address that does not exist: what it is and
/// one way on.
class StateMessage extends StatelessWidget {
  const StateMessage({
    required this.title,
    super.key,
    this.text,
    this.icon,
    this.action,
    this.onAction,
  });

  final String title;
  final String? text;
  final TapishIconData? icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: TapishLayout.dialogWidth),
        child: Padding(
          padding: const EdgeInsets.all(TapishSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: TapishSpace.s4),
                  child: TapishIcon(icon!, size: 32, color: c.ink3),
                ),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TapishType.titleSm.copyWith(color: c.ink),
                ),
              ),
              if (text != null)
                Padding(
                  padding: const EdgeInsets.only(top: TapishSpace.s2),
                  child: Text(
                    text!,
                    textAlign: TextAlign.center,
                    style: TapishType.body.copyWith(color: c.ink2),
                  ),
                ),
              if (action != null)
                Padding(
                  padding: const EdgeInsets.only(top: TapishSpace.s4),
                  child: TapishButton(
                    label: action!,
                    kind: ButtonKind.secondary,
                    onPressed: onAction,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One thing the app did by itself: when, what and why.
class DoneRow extends StatelessWidget {
  const DoneRow({required this.what, required this.why, super.key});

  final String what;
  final String why;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.rule)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s3,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: TapishSpace.s1),
              child: TapishIcon(TapishIcons.glyphCheck, color: c.ink2),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(what, style: TapishType.body.copyWith(color: c.ink)),
                  Text(why, style: TapishType.caption.copyWith(color: c.ink3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The page of a modal question. Show it with [showTapishDialog].
class TapishDialog extends StatelessWidget {
  const TapishDialog({
    required this.title,
    required this.actions,
    super.key,
    this.text,
    this.child,
  });

  final String title;
  final String? text;
  final Widget? child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(maxWidth: TapishLayout.dialogWidth),
      margin: const EdgeInsets.all(TapishSpace.s4),
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        border: Border.all(color: c.rule),
        borderRadius: BorderRadius.circular(TapishRadius.lg),
        boxShadow: context.elevation,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(TapishSpace.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s3,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: TapishType.titleSm.copyWith(color: c.ink),
              ),
            ),
            if (text != null)
              Text(text!, style: TapishType.body.copyWith(color: c.ink2)),
            ?child,
            if (actions.isNotEmpty)
              Wrap(
                alignment: WrapAlignment.end,
                spacing: TapishSpace.s2,
                children: actions,
              ),
          ],
        ),
      ),
    );
  }
}

Future<T?> showTapishDialog<T>(BuildContext context, WidgetBuilder builder) =>
    showDialog<T>(
      context: context,
      barrierColor: context.colors.scrim,
      builder: (context) => Center(
        child: Material(
          type: MaterialType.transparency,
          child: builder(context),
        ),
      ),
    );

/// A short message at the foot of the screen.
void showTapishSnack(
  BuildContext context,
  String text, {
  String? action,
  VoidCallback? onAction,
}) {
  final c = context.colors;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        backgroundColor: c.inverse,
        behavior: SnackBarBehavior.floating,
        width: MediaQuery.sizeOf(context).width < 480 ? null : 440,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TapishRadius.md),
        ),
        content: Text(
          text,
          style: TapishType.body.copyWith(color: c.onInverse),
        ),
        persist: false,
        duration: Duration(seconds: action == null ? 4 : 8),
        action: action == null
            ? null
            : SnackBarAction(
                label: action,
                textColor: c.onInverse,
                onPressed: onAction!,
              ),
      ),
    );
}

/// A row in a menu or a settings list.
class MenuRow extends StatelessWidget {
  const MenuRow({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.detail,
  });

  final String label;
  final TapishIconData? icon;

  /// A second, quieter line.
  final String? detail;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onPressed: onPressed,
      radius: TapishRadius.sm,
      builder: (context, s) => Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: TapishSize.touch),
        padding: const EdgeInsets.symmetric(
          horizontal: TapishSpace.s3,
          vertical: TapishSpace.s2,
        ),
        decoration: BoxDecoration(
          color: stateLayer(c, s),
          borderRadius: BorderRadius.circular(TapishRadius.sm),
        ),
        child: Row(
          spacing: TapishSpace.s3,
          children: [
            if (icon != null)
              TapishIcon(icon!, color: s.disabled ? c.inkDisabled : c.ink2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TapishType.body.copyWith(
                      color: s.disabled ? c.inkDisabled : c.ink,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: TapishType.bodySm.copyWith(
                        color: s.disabled ? c.inkDisabled : c.ink2,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How much of a limit is used.
class TapishMeter extends StatelessWidget {
  const TapishMeter(this.name, this.value, this.share, {super.key});

  final String name;

  /// The amounts in words.
  final String value;

  /// From 0 to 1; more is shown as full.
  final double share;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s1h,
        children: [
          Row(
            spacing: TapishSpace.s2,
            children: [
              Expanded(
                child: Text(
                  name,
                  style: TapishType.body.copyWith(color: c.ink),
                ),
              ),
              Text(value, style: TapishType.label.copyWith(color: c.ink2)),
            ],
          ),
          Container(
            height: TapishSpace.s1h,
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: c.bg2,
              border: Border.all(color: c.rule),
              borderRadius: BorderRadius.circular(TapishRadius.xs),
            ),
            child: FractionallySizedBox(
              widthFactor: share.clamp(0, 1),
              heightFactor: 1,
              child: ColoredBox(color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}
