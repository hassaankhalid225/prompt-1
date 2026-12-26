import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/data/sync_engine.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/presentation/demo_chip.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum SyncMarkState { synced, waiting, syncing, problem }

bool isProblem(OutboxData entry) =>
    entry.refusal != null || entry.tries >= LocalStore.triesForProblem;

/// What the mark says now. The worst state wins.
final Provider<SyncMarkState> syncMarkProvider =
    Provider.autoDispose<SyncMarkState>((ref) {
      final phase = ref.watch(syncStatusProvider.select((s) => s.phase));
      final waiting = ref.watch(waitingChangesProvider).value ?? const [];
      return switch (phase) {
        SyncPhase.signInNeeded ||
        SyncPhase.accessEnded => SyncMarkState.problem,
        _ when waiting.any((w) => isProblem(w.entry)) => SyncMarkState.problem,
        SyncPhase.syncing => SyncMarkState.syncing,
        _ when waiting.isNotEmpty => SyncMarkState.waiting,
        _ => SyncMarkState.synced,
      };
    });

/// SYNC-01: always on screen in the signed-in app. With [word] the state is
/// written beside the icon. The demo has its own marker in this place.
class SyncMark extends ConsumerWidget {
  const SyncMark({super.key, this.word = false});

  final bool word;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(demoProvider) ? const DemoChip() : _SyncMark(word: word);
}

class _SyncMark extends ConsumerStatefulWidget {
  const _SyncMark({required this.word});

  final bool word;

  @override
  ConsumerState<_SyncMark> createState() => _SyncMarkState();
}

class _SyncMarkState extends ConsumerState<_SyncMark> {
  late SyncMarkState _shown = ref.read(syncMarkProvider);
  Timer? _hold;

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  /// A state holds for a second before it is shown, so the mark does not
  /// flicker. A problem shows at once.
  void _take(SyncMarkState next) {
    _hold?.cancel();
    if (next == _shown) return;
    if (next == SyncMarkState.problem) return _show(next);
    _hold = Timer(const Duration(seconds: 1), () => _show(next));
  }

  void _show(SyncMarkState next) {
    final s = Strings.of(context);
    final spoken = next == SyncMarkState.problem
        ? s.syncProblem
        : _shown == SyncMarkState.problem && next == SyncMarkState.synced
        ? s.allSynced
        : null;
    setState(() => _shown = next);
    if (spoken != null) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          spoken,
          Directionality.of(context),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(syncMarkProvider, (_, next) => _take(next));
    final s = Strings.of(context);
    final c = context.colors;
    final count = ref.watch(waitingChangesProvider).value?.length ?? 0;
    final (icon, text) = switch (_shown) {
      SyncMarkState.synced => (TapishIcons.check, s.synced),
      SyncMarkState.waiting => (TapishIcons.hourglass, s.waitingToSync(count)),
      SyncMarkState.syncing => (TapishIcons.sync, s.syncing),
      SyncMarkState.problem => (TapishIcons.warning, s.syncProblem),
    };
    final color = _shown == SyncMarkState.problem ? c.crimson : c.ink2;
    final mark = Pressable(
      onPressed: () => context.go(Routes.sync),
      label: text,
      excludeChild: true,
      builder: (context, state) => Container(
        constraints: const BoxConstraints(
          minHeight: TapishSize.controlMd,
          minWidth: TapishSize.controlMd,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: widget.word ? TapishSpace.s3 : 0,
        ),
        decoration: BoxDecoration(
          color: stateLayer(c, state),
          borderRadius: BorderRadius.circular(TapishRadius.md),
        ),
        child: Row(
          mainAxisSize: widget.word ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: widget.word
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          spacing: TapishSpace.s3,
          children: [
            TapishIcon(icon, color: color),
            if (widget.word)
              Flexible(
                child: Text(
                  text,
                  style: TapishType.body.copyWith(color: color),
                ),
              ),
          ],
        ),
      ),
    );
    return widget.word ? mark : Tooltip(message: text, child: mark);
  }
}
