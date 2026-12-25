import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/gallery/presentation/gallery_screen.dart';
import 'package:tapish/features/gallery/presentation/text_page.dart';
import 'package:tapish/features/leads/presentation/leads_screen.dart';
import 'package:tapish/features/pipeline/presentation/pipeline_screen.dart';
import 'package:tapish/features/shell/presentation/not_found_screen.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/today/presentation/today_screen.dart';
import 'package:tapish/features/welcome/presentation/welcome_screen.dart';

/// The component gallery is for developers and testers. A release build has it
/// only when it is built with --dart-define=GALLERY=true.
const bool galleryEnabled = kDebugMode || bool.fromEnvironment('GALLERY');

abstract final class Routes {
  static const welcome = '/welcome';
  static const today = '/demo/today';
  static const leads = '/demo/leads';
  static const pipeline = '/demo/pipeline';
  static const gallery = '/gallery';
  static const galleryText = '/gallery/text';

  static String lead(String id) => '$leads/$id';
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Routes.welcome,
    routes: [
      GoRoute(path: '/', redirect: (_, _) => Routes.welcome),
      GoRoute(
        path: Routes.welcome,
        pageBuilder: (_, state) => _page(state.pageKey, const WelcomeScreen()),
      ),
      GoRoute(path: '/demo', redirect: (_, _) => Routes.today),
      if (galleryEnabled) ...[
        GoRoute(
          path: Routes.gallery,
          pageBuilder: (_, state) =>
              _page(state.pageKey, const GalleryScreen()),
        ),
        GoRoute(
          path: Routes.galleryText,
          pageBuilder: (_, state) => _page(state.pageKey, const TextPage()),
        ),
      ],
      StatefulShellRoute.indexedStack(
        builder: (_, state, shell) =>
            TapishShell(location: state.uri.path, shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.today,
                pageBuilder: (_, state) =>
                    _page(state.pageKey, const TodayScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            // The list and an open lead are one page with one key, so the
            // list keeps its place, search and filter when a lead opens.
            routes: [
              GoRoute(
                path: Routes.leads,
                pageBuilder: (_, _) =>
                    _page(const ValueKey('leads'), const LeadsScreen()),
              ),
              GoRoute(
                path: '${Routes.leads}/:id',
                pageBuilder: (_, state) => _page(
                  const ValueKey('leads'),
                  LeadsScreen(openId: state.pathParameters['id']),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.pipeline,
                pageBuilder: (_, state) =>
                    _page(state.pageKey, const PipelineScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            initialLocation: '/demo/not-found',
            routes: [
              GoRoute(
                path: '/demo/:rest(.*)',
                pageBuilder: (_, state) =>
                    _page(state.pageKey, const NotFoundScreen()),
              ),
            ],
          ),
        ],
      ),
    ],
    errorPageBuilder: (_, state) => _page(
      state.pageKey,
      const Scaffold(body: SafeArea(child: NotFoundScreen())),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Pages change with a short fade, or at once under reduced motion.
Page<void> _page(LocalKey key, Widget child) => CustomTransitionPage(
  key: key,
  transitionDuration: TapishMotion.fast,
  reverseTransitionDuration: TapishMotion.fast,
  transitionsBuilder: (context, animation, _, child) =>
      MediaQuery.disableAnimationsOf(context)
      ? child
      : FadeTransition(opacity: animation, child: child),
  child: child,
);
