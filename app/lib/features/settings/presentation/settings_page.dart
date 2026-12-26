import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/sync/presentation/sync_mark.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The page of every settings screen: a title, the way back and one column.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.title,
    required this.children,
    super.key,
    this.text,
    this.backTo = Routes.settings,
    this.backLabel,
  });

  final String title;
  final String? text;
  final List<Widget> children;

  /// The screen this one belongs to. The settings list itself stands beside
  /// its screens on wide windows, where no way back to it is needed.
  final String backTo;

  /// The words for the way back, where it is neither settings nor the profile.
  final String? backLabel;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final home = backTo == Routes.settings;
    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
      ),
      children: [
        ScreenHeader(
          title: title,
          subtitle: text,
          mark: const SyncMark(),
          backLabel: backLabel ?? (home ? s.backToSettings : s.backToProfile),
          onBack: home && WindowSize.of(context).twoPane
              ? null
              : () => context.go(backTo),
        ),
        Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(TapishSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TapishSpace.s4,
                children: children,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A part of a settings screen with its own heading.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    super.key,
    this.text,
  });

  final String title;
  final String? text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: TapishSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: TapishType.headingSm.copyWith(color: c.ink),
            ),
          ),
          if (text != null)
            Text(text!, style: TapishType.body.copyWith(color: c.ink2)),
          ...children,
        ],
      ),
    );
  }
}
