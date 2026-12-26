import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/presentation/demo_chip.dart';
import 'package:tapish/features/settings/presentation/keep_account.dart';
import 'package:tapish/features/shell/presentation/side_pane.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/sync/presentation/sync_mark.dart';
import 'package:tapish/features/sync/presentation/web_notices.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The five window sizes of the product.
enum WindowSize {
  phone,
  rail,
  railTwoPane,
  sidebar,
  sidebarThreePane;

  factory WindowSize.of(BuildContext context) =>
      switch (MediaQuery.sizeOf(context).width) {
        >= TapishLayout.breakpointThreePane => sidebarThreePane,
        >= TapishLayout.breakpointSidebar => sidebar,
        >= TapishLayout.breakpointTwoPane => railTwoPane,
        >= TapishLayout.breakpointRail => rail,
        _ => phone,
      };

  bool get twoPane => index >= railTwoPane.index;
  bool get hasSidebar => index >= sidebar.index;
}

typedef _Place = ({String name, TapishIconData icon, String path});

/// SHELL-01 and SHELL-03: the frame around every screen of the demo and of the
/// signed-in app. A place joins the navigation in the phase that builds its
/// first screen.
class TapishShell extends ConsumerStatefulWidget {
  const TapishShell({
    required this.location,
    required this.shell,
    super.key,
    this.demo = false,
  });

  final String location;
  final StatefulNavigationShell shell;
  final bool demo;

  @override
  ConsumerState<TapishShell> createState() => _TapishShellState();
}

class _TapishShellState extends ConsumerState<TapishShell> {
  final _content = FocusNode(debugLabel: 'content', skipTraversal: true);

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TapishShell(:location, :shell, :demo) = widget;
    final s = Strings.of(context);
    final size = WindowSize.of(context);
    if (!demo) {
      if (ref.watch(myWorkspaceProvider).error case DeletionAsked(:final on)) {
        return KeepAccount(on);
      }
    }
    // Keeps the database open and in sync while the signed-in app is shown.
    if (!demo) ref.watch(deviceProvider);
    final leads = demo ? Routes.leads : Routes.myLeads;
    final places = demo
        ? <_Place>[
            (name: s.today, icon: TapishIcons.today, path: Routes.today),
            (name: s.leads, icon: TapishIcons.leads, path: leads),
            (
              name: s.pipeline,
              icon: TapishIcons.pipeline,
              path: Routes.pipeline,
            ),
          ]
        : <_Place>[
            (name: s.leads, icon: TapishIcons.leads, path: leads),
            (
              name: s.settings,
              icon: TapishIcons.settings,
              path: Routes.settings,
            ),
          ];
    final current = places.indexWhere((p) => location.startsWith(p.path));
    final title = current < 0 ? s.notFoundWindow : places[current].name;

    // Opening the current place again goes back to its first screen.
    void open(int i) => shell.goBranch(i, initialLocation: i == current);

    final onRecord = size == WindowSize.phone && location.startsWith('$leads/');
    final content = Semantics(
      container: true,
      explicitChildNodes: true,
      child: Focus(
        focusNode: _content,
        child: demo
            ? shell
            : Column(
                children: [
                  const WebNotices(),
                  Expanded(child: shell),
                ],
              ),
      ),
    );
    final nav = _Navigation(
      places: places,
      current: current,
      onOpen: open,
      size: size,
      workspace:
          (demo
              ? ref.watch(workspaceProvider).value?.name
              : ref.watch(myWorkspaceProvider).value?.name) ??
          '',
      mark: demo ? const DemoChip() : const SyncMark(word: true),
    );
    return Title(
      title: demo ? s.windowTitle(title) : s.accountWindow(title),
      color: context.colors.ink,
      child: Scaffold(
        // Lists run on under the bar and know its height, and messages at the
        // foot of the screen stand above it.
        extendBody: true,
        bottomNavigationBar:
            size == WindowSize.phone &&
                !onRecord &&
                MediaQuery.viewInsetsOf(context).bottom == 0
            ? nav
            : null,
        body: switch (size) {
          WindowSize.phone => SafeArea(bottom: false, child: content),
          _ => SafeArea(
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    nav,
                    Expanded(child: content),
                    // The studio fills the third pane itself.
                    if (demo &&
                        size == WindowSize.sidebarThreePane &&
                        !location.endsWith('/proposal'))
                      SidePane(
                        leadId: location.startsWith('$leads/')
                            ? location.split('/').last
                            : null,
                      ),
                  ],
                ),
                _SkipLink(
                  onPressed: () => _content
                    ..requestFocus()
                    ..nextFocus(),
                ),
              ],
            ),
          ),
        },
      ),
    );
  }
}

/// The first Tab stop: jumps over the navigation. Seen only while focused.
class _SkipLink extends StatefulWidget {
  const _SkipLink({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_SkipLink> createState() => _SkipLinkState();
}

class _SkipLinkState extends State<_SkipLink> {
  bool _seen = false;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (v) => setState(() => _seen = v),
    child: IgnorePointer(
      ignoring: !_seen,
      child: Opacity(
        opacity: _seen ? 1 : 0,
        alwaysIncludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.all(TapishSpace.s2),
          child: TapishButton(
            label: Strings.of(context).skipToContent,
            onPressed: widget.onPressed,
          ),
        ),
      ),
    ),
  );
}

class _Navigation extends StatelessWidget {
  const _Navigation({
    required this.places,
    required this.current,
    required this.onOpen,
    required this.size,
    required this.workspace,
    required this.mark,
  });

  final List<_Place> places;
  final int current;
  final ValueChanged<int> onOpen;
  final WindowSize size;
  final String workspace;

  /// Stands at the foot of the sidebar.
  final Widget mark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final items = [
      for (final (i, p) in places.indexed)
        _NavItem(
          place: p,
          current: i == current,
          size: size,
          onPressed: () => onOpen(i),
        ),
    ];
    final initial = Container(
      width: TapishSize.avatarMd,
      height: TapishSize.avatarMd,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.ink,
        borderRadius: BorderRadius.circular(TapishRadius.sm),
      ),
      child: Text(
        workspace.characters.take(1).toUpperCase().string,
        style: TapishType.titleSm.copyWith(color: c.onInk),
      ),
    );
    final edge = BoxDecoration(
      color: c.bg2,
      border: BorderDirectional(end: BorderSide(color: c.rule)),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: s.mainNavigation,
      child: switch (size) {
        WindowSize.phone => _Dock(items: items),
        WindowSize.rail || WindowSize.railTwoPane => Container(
          width: TapishLayout.railWidth,
          decoration: edge,
          padding: const EdgeInsets.symmetric(vertical: TapishSpace.s4),
          child: SingleChildScrollView(
            child: Column(
              spacing: TapishSpace.s2,
              children: [
                Tooltip(message: workspace, child: initial),
                const SizedBox(height: TapishSpace.s2),
                ...items,
              ],
            ),
          ),
        ),
        _ => Container(
          width: TapishLayout.sidebarWidth,
          decoration: edge,
          padding: const EdgeInsets.symmetric(
            horizontal: TapishSpace.s3,
            vertical: TapishSpace.s4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(TapishSpace.s2),
                child: Row(
                  spacing: TapishSpace.s3,
                  children: [
                    ExcludeSemantics(child: initial),
                    Expanded(
                      child: Text(
                        workspace,
                        overflow: TextOverflow.ellipsis,
                        style: TapishType.headingSm.copyWith(color: c.ink),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TapishSpace.s3),
              Expanded(
                child: ListView(padding: EdgeInsets.zero, children: items),
              ),
              Align(alignment: AlignmentDirectional.centerStart, child: mark),
            ],
          ),
        ),
      },
    );
  }
}

/// The floating bar of the phone. Glass is dense, and solid when the device
/// asks for more contrast.
class _Dock extends StatelessWidget {
  const _Dock({required this.items});

  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final solid = MediaQuery.highContrastOf(context);
    final radius = BorderRadius.circular(TapishRadius.xl);
    final bar = DecoratedBox(
      decoration: BoxDecoration(
        color: solid ? c.glassFillOpaque : c.glassFill,
        border: Border.all(color: solid ? c.ruleStrong : c.glassEdge),
        borderRadius: radius,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: TapishLayout.navBarHeight),
        child: Row(children: [for (final i in items) Expanded(child: i)]),
      ),
    );
    final floating = SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: TapishSpace.s4),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TapishLayout.navBarInset,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: context.elevation,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: solid
                ? bar
                : BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: bar,
                  ),
          ),
        ),
      ),
    );
    // The page fades out behind the bar, so no half row shows below it.
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, .6],
          colors: [c.bg.withValues(alpha: 0), c.bg],
        ),
      ),
      child: floating,
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.place,
    required this.current,
    required this.size,
    required this.onPressed,
  });

  final _Place place;
  final bool current;
  final WindowSize size;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final row = size.hasSidebar;
    final color = current ? c.ink : c.ink2;
    final style = (row ? TapishType.body : TapishType.caption)
        .copyWith(color: color)
        .weight(current ? 700 : 500);
    return Pressable(
      onPressed: onPressed,
      selected: current,
      label: current ? s.currentPage(place.name) : place.name,
      excludeChild: true,
      minTarget: !row,
      insetRing: size == WindowSize.phone,
      builder: (context, state) => Container(
        constraints: BoxConstraints(
          minHeight: row ? TapishSize.controlMd : TapishSize.row,
          minWidth: row ? 0 : TapishSpace.s16,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: row ? TapishSpace.s3 : TapishSpace.half,
          vertical: TapishSpace.s1,
        ),
        decoration: BoxDecoration(
          color: current && size != WindowSize.phone
              ? c.selectedWash
              : stateLayer(c, state),
          borderRadius: BorderRadius.circular(TapishRadius.md),
        ),
        child: row
            ? Row(
                spacing: TapishSpace.s3,
                children: [
                  TapishIcon(place.icon, color: color),
                  Expanded(child: Text(place.name, style: style)),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                spacing: TapishSpace.half,
                children: [
                  TapishIcon(place.icon, size: TapishSize.iconLg, color: color),
                  Text(place.name, style: style, textAlign: TextAlign.center),
                  Container(
                    width: TapishSpace.s4,
                    height: TapishStroke.focus,
                    color: current ? c.ink : Colors.transparent,
                  ),
                ],
              ),
      ),
    );
  }
}
