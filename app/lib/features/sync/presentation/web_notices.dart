import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/platform/leave_warning.dart';
import 'package:tapish/core/platform/new_version.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Asks the web server for the mark of its present version.
final servedVersionProvider = Provider<Future<String?> Function()>(
  (ref) => servedVersion,
);

/// Whether the server gives out another version than at the start.
class NewVersionNotifier extends Notifier<bool> {
  static const _interval = Duration(minutes: 30);

  @override
  bool build() {
    final ask = ref.watch(servedVersionProvider);
    final first = ask();
    Future<void> check() async {
      final before = await first;
      if (before == null) return;
      final now = await ask();
      if (now != null && now != before && ref.mounted) state = true;
    }

    final timer = Timer.periodic(_interval, (_) => unawaited(check()));
    final life = AppLifecycleListener(onResume: () => unawaited(check()));
    ref
      ..onDispose(timer.cancel)
      ..onDispose(life.dispose);
    return false;
  }
}

final NotifierProvider<NewVersionNotifier, bool> newVersionProvider =
    NotifierProvider.autoDispose<NewVersionNotifier, bool>(
      NewVersionNotifier.new,
    );

/// SYNC-06: at most one line above the signed-in app.
class WebNotices extends ConsumerWidget {
  const WebNotices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final storage = ref.watch(storageNoticeProvider);
    final suspended = ref.watch(roomProvider.select((r) => r.suspended));
    final Widget? banner;
    if (ref.watch(newVersionProvider)) {
      banner = TapishBanner(
        title: s.newVersion,
        text: s.newVersionText,
        action: TapishButton(
          label: s.reload,
          kind: ButtonKind.secondary,
          onPressed: () {
            // Unsent changes are kept through a reload.
            warnBeforeLeaving(on: false);
            reloadPage();
          },
        ),
      );
    } else if (suspended != null) {
      banner = TapishBanner(
        kind: BannerKind.error,
        title: s.suspendedTitle,
        text: s.suspendedReason(suspended),
        action: TapishButton(
          label: s.suspendedHelp,
          kind: ButtonKind.secondary,
          onPressed: () => GoRouter.of(context).go(Routes.helpWrite),
        ),
      );
    } else if (storage != null) {
      banner = TapishBanner(
        kind: BannerKind.warning,
        title: switch (storage) {
          StorageNotice.cleared => s.storageCleared,
          StorageNotice.notKept => s.storageNotKept,
          StorageNotice.oneTab => s.storageOneTab,
        },
        text: switch (storage) {
          StorageNotice.cleared => s.storageClearedText,
          StorageNotice.notKept => s.storageNotKeptText,
          StorageNotice.oneTab => s.storageOneTabText,
        },
        action: TapishButton(
          label: s.closeWord,
          kind: ButtonKind.ghost,
          onPressed: ref.read(storageNoticeProvider.notifier).close,
        ),
      );
    } else {
      banner = null;
    }
    if (banner == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TapishSpace.s4,
        TapishSpace.s3,
        TapishSpace.s4,
        0,
      ),
      child: banner,
    );
  }
}
