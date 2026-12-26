import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final teamServerProvider = Provider<TeamServer?>((ref) => null);

/// The people of the open workspace. It shows what the device kept until the
/// server answers, and when it cannot.
final AsyncNotifierProvider<TeamNotifier, TeamState> teamProvider =
    AsyncNotifierProvider.autoDispose(TeamNotifier.new);

class TeamNotifier extends AsyncNotifier<TeamState> {
  /// The key of the copy on the device.
  static const kept = 'team';

  @override
  Future<TeamState> build() async {
    final server = ref.watch(teamServerProvider);
    // What a person may see here depends on who they are.
    ref.watch(accountProvider);
    final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    if (server == null || id == null) return TeamState.empty;
    // A notice about the team says that something changed.
    ref.listen(
      noticesProvider.select(
        (all) => all.value?.where((n) => n.kind == 'team').length,
      ),
      (before, now) {
        if (before == null || before == now) return;
        unawaited(refresh());
        unawaited(ref.read(myWorkspaceProvider.notifier).again());
      },
    );
    final online = ref.watch(onlineProvider).value ?? true;
    final old = _kept(id);
    if (!online && old != null) return old;
    if (old != null) state = AsyncData(old);
    try {
      return _keep(id, await server.state(id));
    } on SyncFailure {
      if (old != null) return old;
      rethrow;
    }
  }

  TeamState _keep(String id, TeamState found) {
    unawaited(
      ref
          .read(preferencesProvider)
          .setString(kept, jsonEncode({'id': id, 'state': found.json})),
    );
    return found;
  }

  TeamState? _kept(String id) {
    final text = ref.read(preferencesProvider).getString(kept);
    if (text == null) return null;
    try {
      final copy = jsonDecode(text) as Map<String, Object?>;
      return copy['id'] == id
          ? TeamState(copy['state']! as Map<String, Object?>)
          : null;
    } on Object {
      return null;
    }
  }

  /// Asks the server again and leaves what is shown when it does not answer.
  Future<void> refresh() async {
    final server = ref.read(teamServerProvider);
    final id = ref.read(myWorkspaceProvider).value?.id;
    if (server == null || id == null) return;
    try {
      final found = _keep(id, await server.state(id));
      if (ref.mounted) state = AsyncData(found);
    } on SyncFailure {
      // The old state stays.
    }
  }
}

/// The people who can have leads and tasks. Empty for someone on their own:
/// then no screen speaks of assigning.
final Provider<List<TeamPerson>> teammatesProvider =
    Provider.autoDispose<List<TeamPerson>>((ref) {
      final team = ref.watch(teamProvider).value;
      if (team == null || !team.onTeam) return const [];
      final people = team.active;
      return people.length < 2 ? const [] : people;
    });

/// The id of the signed-in person.
final meProvider = Provider<String?>((ref) => ref.watch(accountProvider)?.id);

/// Whether lists show only what is the person's own, or nobody's.
class OnlyMineNotifier extends Notifier<bool> {
  static const _key = 'only.mine';

  @override
  bool build() => ref.watch(preferencesProvider).getBool(_key) ?? false;

  void set({required bool on}) {
    state = on;
    unawaited(ref.read(preferencesProvider).setBool(_key, on));
  }
}

final onlyMineProvider = NotifierProvider<OnlyMineNotifier, bool>(
  OnlyMineNotifier.new,
);

/// Says whether a record of this person, or of nobody, is shown now.
final Provider<bool Function(String? assigned)> shownToMeProvider =
    Provider.autoDispose((ref) {
      final me = ref.watch(meProvider);
      final only =
          ref.watch(onlyMineProvider) &&
          ref.watch(teammatesProvider).isNotEmpty;
      return (assigned) => !only || assigned == null || assigned == me;
    });

final FutureProvider<List<WorkspaceLine>> workspacesProvider =
    FutureProvider.autoDispose<List<WorkspaceLine>>((ref) async {
      ref.watch(accountProvider);
      return await ref.watch(teamServerProvider)?.workspaces() ?? const [];
    });

final FutureProvider<List<InvitationView>> myInvitationsProvider =
    FutureProvider.autoDispose<List<InvitationView>>((ref) async {
      ref.watch(accountProvider);
      return await ref.watch(teamServerProvider)?.mine() ?? const [];
    });
