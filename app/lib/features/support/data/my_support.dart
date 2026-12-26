import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderFamily;
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/platform/app_version.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in the demo and in a build without a server. Set in main().
final supportServerProvider = Provider<SupportServer?>((ref) => null);

/// What the server says about the open workspace: asked at the start, when the
/// app comes back and every 15 minutes. The device keeps the last answer.
final NotifierProvider<RoomNotifier, RoomState> roomProvider =
    NotifierProvider.autoDispose<RoomNotifier, RoomState>(RoomNotifier.new);

class RoomNotifier extends Notifier<RoomState> {
  static const kept = 'room';

  @override
  RoomState build() {
    final server = ref.watch(supportServerProvider);
    final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    if (server == null || id == null) return RoomState.open;
    Future<void> check() async {
      try {
        final found = await server.room(id, appVersion);
        if (!ref.mounted) return;
        state = found;
        await ref
            .read(preferencesProvider)
            .setString(kept, jsonEncode({'id': id, 'state': found.json}));
      } on SyncFailure {
        // The last answer stays.
      }
    }

    // Staff did something, or answered a question about it.
    ref.listen(
      noticesProvider.select(
        (all) => all.value?.where((n) => n.kind == 'support').length,
      ),
      (before, now) {
        if (before != null && before != now) unawaited(check());
      },
    );
    final timer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => unawaited(check()),
    );
    final life = AppLifecycleListener(onResume: () => unawaited(check()));
    ref
      ..onDispose(timer.cancel)
      ..onDispose(life.dispose);
    unawaited(Future(check));
    return _kept(id) ?? RoomState.open;
  }

  RoomState? _kept(String id) {
    try {
      final copy = jsonDecode(
        ref.read(preferencesProvider).getString(kept) ?? '',
      ) as Map<String, Object?>;
      return copy['id'] == id
          ? RoomState(copy['state']! as Map<String, Object?>)
          : null;
    } on Object {
      return null;
    }
  }

  void supportUntil(DateTime? until) => state = RoomState({
    ...state.json,
    'support_until': until?.toUtc().toIso8601String(),
  });
}

/// Whether a part of the app is switched on here.
final ProviderFamily<bool, Feature> featureProvider = Provider.autoDispose
    .family(
      (ref, feature) => ref.watch(roomProvider.select((r) => r.has(feature))),
    );

final FutureProvider<List<SupportTicket>> ticketsProvider =
    FutureProvider.autoDispose((ref) async {
      ref
        ..watch(accountProvider)
        ..watch(onlineProvider)
        // An answer comes with a notice.
        ..watch(
          noticesProvider.select(
            (all) => all.value?.where((n) => n.kind == 'support').length,
          ),
        );
      return await ref.watch(supportServerProvider)?.tickets() ?? const [];
    });

final FutureProvider<SupportAccess?> supportAccessProvider =
    FutureProvider.autoDispose((ref) async {
      final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
      ref
        ..watch(onlineProvider)
        ..watch(
          noticesProvider.select(
            (all) => all.value?.where((n) => n.kind == 'support').length,
          ),
        );
      final server = ref.watch(supportServerProvider);
      return id == null ? null : await server?.access(id);
    });
