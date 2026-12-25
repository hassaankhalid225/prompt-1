import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/demo/presentation/demo_chip.dart';
import 'package:tapish/features/shell/presentation/shell.dart';

/// The title of a screen. Under 1200 it also carries the shell's controls,
/// which move to the sidebar on wider windows.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    required this.title,
    super.key,
    this.subtitle,
    this.mark = const DemoChip(),
  });

  final String title;
  final String? subtitle;

  /// The demo's marker, or the state of sync in the signed-in app.
  final Widget mark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = WindowSize.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TapishSpace.s4,
        TapishSpace.s4,
        TapishSpace.s4,
        TapishSpace.s3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style:
                        (size == WindowSize.phone
                                ? TapishType.title
                                : TapishType.titleLg)
                            .copyWith(color: c.ink),
                  ),
                ),
              ),
              if (!size.hasSidebar) mark,
            ],
          ),
          if (subtitle != null)
            Text(subtitle!, style: TapishType.bodySm.copyWith(color: c.ink2)),
        ],
      ),
    );
  }
}
