import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/boards/domain/boards.dart';
import 'package:tapish/features/my_leads/domain/captured.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final boardsServerProvider = Provider<BoardsServer?>((ref) => null);

/// The job boards, the saved searches and what they found.
final AsyncNotifierProvider<BoardsNotifier, JobBoards?> boardsProvider =
    AsyncNotifierProvider.autoDispose(BoardsNotifier.new);

class BoardsNotifier extends AsyncNotifier<JobBoards?> {
  @override
  Future<JobBoards?> build() async {
    final server = ref.watch(boardsServerProvider);
    final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    ref
      ..watch(onlineProvider)
      ..watch(
        noticesProvider.select(
          (all) => all.value?.where((n) => n.kind == 'lead').length,
        ),
      );
    return server == null || id == null ? null : await server.all(id);
  }

  Future<T> _then<T>(
    Future<T> Function(BoardsServer server, String room) act,
  ) async {
    final server = ref.read(boardsServerProvider)!;
    final id = ref.read(myWorkspaceProvider).requireValue.id;
    final device = ref.read(deviceProvider);
    final result = await act(server, id);
    if (ref.mounted) state = AsyncData(await server.all(id));
    unawaited(device?.engine.sync());
    return result;
  }

  Future<void> board(String name, {required bool on}) =>
      _then((s, room) => s.changeBoard(room, name, on: on));

  Future<JobSearch> search(String action, {String? id, JobSearch? search}) =>
      _then((s, room) => s.changeSearch(room, action, id: id, search: search));

  Future<String?> suggestion(String listing, String action) =>
      _then((s, room) => s.changeSuggestion(room, listing, action));

  Future<SearchPreview> preview(JobSearch search) => ref
      .read(boardsServerProvider)!
      .preview(ref.read(myWorkspaceProvider).requireValue.id, search);
}

/// The rules of the workspace applied to listings, with the same result as on
/// the server.
typedef ListingScore = ({LeadFacts facts, LeadScore score});

final Provider<ListingScore Function(Listing listing)> listingScoreProvider =
    Provider((ref) {
      final basis = ref.watch(scoreBasisProvider);
      final reader = readerFor(ref.watch(myWorkspaceProvider).value);
      final known = <String, ListingScore>{};
      return (listing) => known.putIfAbsent(listing.id, () {
        final now = DateTime.now();
        final facts = listing.facts(reader, now);
        return (
          facts: facts,
          score: Scoring.score(
            facts,
            basis.rules,
            now: now,
            today: DateTime(now.year, now.month, now.day),
            mySkills: basis.skills,
          ),
        );
      });
    });
