import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/automation/presentation/notices_screen.dart';
import 'package:tapish/features/search/presentation/search_view.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/sync/presentation/sync_mark.dart';

/// The title of a screen. Under 1200 it also carries the shell's controls,
/// which move to the sidebar on wider windows.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    required this.title,
    super.key,
    this.subtitle,
    this.mark = const SyncMark(),
    this.backLabel,
    this.onBack,
  });

  final String title;
  final String? subtitle;

  /// The state of sync, or the marker of the demo.
  final Widget mark;

  /// The way to the screen this one belongs to.
  final String? backLabel;
  final VoidCallback? onBack;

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
              if (onBack != null)
                TapishIconButton(
                  icon: TapishIcons.arrowStart,
                  label: backLabel!,
                  onPressed: onBack,
                ),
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
              // With large text on a small phone the title needs the room, and
              // More has the search too.
              if (size == WindowSize.phone &&
                  MediaQuery.sizeOf(context).width >
                      MediaQuery.textScalerOf(context).scale(200))
                const SearchButton(),
              if (!size.hasSidebar) ...[const NoticeBell(), mark],
            ],
          ),
          if (subtitle != null)
            Text(subtitle!, style: TapishType.bodySm.copyWith(color: c.ink2)),
        ],
      ),
    );
  }
}
