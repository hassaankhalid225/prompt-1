import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/platform/app_keys.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/data/sync_engine.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/automation/presentation/notices_screen.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/my_leads/presentation/add_lead.dart';
import 'package:tapish/features/projects/presentation/time_parts.dart';
import 'package:tapish/features/search/data/recent.dart';
import 'package:tapish/features/search/presentation/keys_dialog.dart';
import 'package:tapish/features/search/presentation/search_view.dart';
import 'package:tapish/features/settings/presentation/keep_account.dart';
import 'package:tapish/features/shell/presentation/focus_in_view.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/sync/presentation/sync_mark.dart';
import 'package:tapish/features/sync/presentation/web_notices.dart';
import 'package:tapish/features/team/presentation/workspaces.dart';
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

/// Where a place stands: in every form, only in the sidebar, or only in the
/// bar and the rail. A place that is switched off keeps its number and stands
/// nowhere.
enum _Where { all, sidebar, bar, nowhere }

typedef _Place = ({
  String name,
  TapishIconData icon,
  String path,
  _Where where,
});

/// SHELL-01 and SHELL-03: the frame around every screen of the app. A place
/// joins the navigation in the phase that builds its first screen.
class TapishShell extends ConsumerStatefulWidget {
  const TapishShell({required this.location, required this.shell, super.key});

  final String location;
  final StatefulNavigationShell shell;

  @override
  ConsumerState<TapishShell> createState() => _TapishShellState();
}

class _TapishShellState extends ConsumerState<TapishShell> {
  final _content = FocusNode(debugLabel: 'content', skipTraversal: true);

  @override
  void initState() {
    super.initState();
    ref.read(singleKeysProvider);
    _remember();
  }

  @override
  void didUpdateWidget(TapishShell old) {
    super.didUpdateWidget(old);
    if (old.location != widget.location) _remember();
  }

  /// The record that is open joins the ones opened last.
  void _remember() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) ref.read(recentProvider.notifier).opened(widget.location);
  });

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TapishShell(:location, :shell) = widget;
    final demo = ref.watch(demoProvider);
    final s = Strings.of(context);
    final size = WindowSize.of(context);
    if (ref.watch(myWorkspaceProvider).error case DeletionAsked(:final on)) {
      return KeepAccount(on);
    }
    // Keeps the database open and in sync while the signed-in app is shown.
    ref.watch(deviceProvider);
    final places = <_Place>[
      // In the order of the branches of the router.
      for (final (name, icon, path, where) in [
        (s.today, TapishIcons.today, Routes.today, _Where.all),
        (s.leads, TapishIcons.leads, Routes.myLeads, _Where.all),
        (s.pipeline, TapishIcons.pipeline, Routes.pipeline, _Where.all),
        (s.moneyPlace, TapishIcons.money, Routes.money, _Where.all),
        (s.clients, TapishIcons.clients, Routes.clients, _Where.sidebar),
        (
          s.documentsPlace,
          TapishIcons.contracts,
          Routes.documents,
          _Where.sidebar,
        ),
        (
          s.projectsPlace,
          TapishIcons.projects,
          Routes.projects,
          _Where.sidebar,
        ),
        (s.calendar, TapishIcons.calendar, Routes.calendar, _Where.sidebar),
        (s.analytics, TapishIcons.analytics, Routes.analytics, _Where.sidebar),
        (
          s.assistant,
          TapishIcons.assistant,
          Routes.assistant,
          ref.watch(featureProvider(Feature.assistant))
              ? _Where.sidebar
              : _Where.nowhere,
        ),
        (
          s.automations,
          TapishIcons.automations,
          Routes.automations,
          _Where.sidebar,
        ),
        (s.settings, TapishIcons.settings, Routes.settings, _Where.sidebar),
        (s.more, TapishIcons.more, Routes.more, _Where.bar),
      ])
        (name: name, icon: icon, path: path, where: where),
    ];
    final current = places.indexWhere((p) => location.startsWith(p.path));
    final title = location == Routes.notices
        ? s.notifications
        : location == Routes.search
        ? s.searchTitle
        : current < 0
        ? s.notFoundWindow
        : places[current].name;
    ref
      ..watch(scoreReporterProvider)
      ..listen(syncStatusProvider.select((sync) => sync.phase), (_, phase) {
        // Taken out of the workspace, or paused in it.
        if (phase == SyncPhase.accessEnded) {
          unawaited(ref.read(myWorkspaceProvider.notifier).again());
        }
      })
      ..listen(lostWorkspaceProvider, (_, lost) {
        if (lost == null) return;
        showTapishSnack(context, s.workspaceLost(lost.name));
        unawaited(ref.read(deviceProvider)?.store.forget(lost.id));
        GoRouter.of(context).go(Routes.today);
      });

    // Opening the current place again goes back to its first screen.
    void open(int i) => shell.goBranch(i, initialLocation: i == current);

    final onRecord =
        size == WindowSize.phone &&
        (location.startsWith('${Routes.myLeads}/') ||
            location.startsWith('${Routes.clients}/') ||
            location.startsWith('${Routes.calendar}/') ||
            location.startsWith(Routes.assistant) ||
            location.startsWith('${Routes.documents}/') &&
                location != Routes.contracts ||
            location.startsWith('${Routes.projects}/') &&
                location != Routes.time ||
            location.startsWith('${Routes.money}/') &&
                location != Routes.schedules ||
            location.startsWith('${Routes.automations}/rule') ||
            location == Routes.newAutomation);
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
      workspace: ref.watch(myWorkspaceProvider).value?.name ?? '',
      onWorkspace: demo ? null : () => showWorkspaces(context),
      approvals: ref.watch(waitingForYesProvider),
      mark: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RunningClock(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: SyncMark(word: true)),
              NoticeBell(),
            ],
          ),
        ],
      ),
    );
    void go(String path) => shell.goBranch(
      places.indexWhere((p) => p.path == path),
      initialLocation: true,
    );
    final app = Title(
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
    return PlaceKeys(
      commands: {LogicalKeyboardKey.keyK: () => openSearch(context)},
      signs: {
        'c': () => showAddLead(context),
        'g t': () => go(Routes.today),
        'g l': () => go(Routes.myLeads),
        'g p': () => go(Routes.pipeline),
        'g m': () => go(Routes.money),
        '?': () => showKeys(context),
      },
      child: app,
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
    required this.onWorkspace,
    required this.approvals,
    required this.mark,
  });

  final List<_Place> places;
  final int current;
  final ValueChanged<int> onOpen;
  final WindowSize size;
  final String workspace;

  /// Opens the list of workspaces. The demo has one.
  final VoidCallback? onWorkspace;

  /// How much waits for a yes, on Today.
  final int approvals;

  /// Stands at the foot of the sidebar.
  final Widget mark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final items = [
      for (final (i, p) in places.indexed)
        if (p.where == _Where.all ||
            p.where == (size.hasSidebar ? _Where.sidebar : _Where.bar))
          _NavItem(
            place: p,
            current:
                i == current ||
                (p.where == _Where.bar &&
                    current >= 0 &&
                    places[current].where == _Where.sidebar),
            count: i == 0 ? approvals : 0,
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
    Widget switcher(Widget child) => onWorkspace == null
        ? child
        : Pressable(
            label: s.workspacesOpen(workspace),
            onPressed: onWorkspace,
            radius: TapishRadius.sm,
            builder: (context, state) => ConstrainedBox(
              constraints: const BoxConstraints(minHeight: TapishSize.touch),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: state.hover ? c.selectedWash : null,
                  borderRadius: BorderRadius.circular(TapishRadius.sm),
                ),
                child: Center(widthFactor: 1, heightFactor: 1, child: child),
              ),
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
                Tooltip(message: workspace, child: switcher(initial)),
                const SearchButton(),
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
              switcher(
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
                      if (onWorkspace != null)
                        TapishIcon(
                          TapishIcons.sort,
                          size: TapishSize.iconSm,
                          color: c.ink2,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: TapishSpace.s2),
              const SearchButton(wide: true),
              const SizedBox(height: TapishSpace.s2),
              Expanded(
                child: ListView(padding: EdgeInsets.zero, children: items),
              ),
              mark,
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
        key: dockKey,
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
    required this.count,
    required this.size,
    required this.onPressed,
  });

  final _Place place;
  final bool current;
  final int count;
  final WindowSize size;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final row = size.hasSidebar;
    final name = count > 0 ? s.navApprovals(count) : place.name;
    final color = current ? c.ink : c.ink2;
    final style = (row ? TapishType.body : TapishType.caption)
        .copyWith(color: color)
        .weight(current ? 700 : 500);
    return Pressable(
      onPressed: onPressed,
      selected: current,
      label: current ? s.currentPage(name) : name,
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
                  if (count > 0) CountBadge(count),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                spacing: TapishSpace.half,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      TapishIcon(
                        place.icon,
                        size: TapishSize.iconLg,
                        color: color,
                      ),
                      if (count > 0)
                        PositionedDirectional(
                          top: -TapishSpace.s2,
                          start: TapishSpace.s4,
                          child: CountBadge(count),
                        ),
                    ],
                  ),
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
