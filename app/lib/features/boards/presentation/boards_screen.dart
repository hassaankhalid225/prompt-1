import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/boards/data/my_boards.dart';
import 'package:tapish/features/boards/domain/boards.dart';
import 'package:tapish/features/boards/presentation/board_words.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// FEED-03: which boards are searched, and the saved searches.
class BoardsScreen extends ConsumerWidget {
  const BoardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? true;
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    return BoardPage(
      title: s.boards,
      text: s.boardsText,
      builder: (all) => [
        if (ref.watch(demoProvider))
          TapishBanner(title: s.boardsDemo, icon: TapishIcons.info),
        SettingsSection(
          title: s.searchBoards,
          children: [
            for (final board in all.boards)
              Semantics(
                container: true,
                explicitChildNodes: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TapishCheck(
                      kind: CheckKind.toggle,
                      label: boardTitle(board.name),
                      value: board.on,
                      onChanged: !manages
                          ? null
                          : (on) => tryBoard(
                              context,
                              ref
                                  .read(boardsProvider.notifier)
                                  .board(board.name, on: on),
                            ),
                    ),
                    Text(s.boardLine(boardTitle(board.name)), style: soft),
                  ],
                ),
              ),
          ],
        ),
        SettingsSection(
          title: s.searchesTitle,
          children: [
            if (all.on.isEmpty)
              TapishBanner(title: s.boardNoneOn, icon: TapishIcons.info),
            if (all.searches.isEmpty)
              Text(
                s.searchesNone,
                style: TapishType.body.copyWith(color: c.ink),
              ),
            for (final search in all.searches)
              _SearchCard(
                search,
                f,
                manages: manages,
                key: ValueKey(search.id),
              ),
            if (all.searches.isNotEmpty)
              Text(s.searchToday(all.addedToday), style: soft),
            if (!manages) Text(s.searchNobody, style: soft),
            if (manages && all.on.isNotEmpty)
              TapishButton(
                label: s.searchNew,
                icon: TapishIcons.plus,
                kind: all.searches.isEmpty
                    ? ButtonKind.primary
                    : ButtonKind.secondary,
                onPressed: () => context.go(Routes.jobSearch('new')),
              ),
            if (all.searches.isNotEmpty)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: s.suggestionsLine(all.suggestions.length),
                  icon: TapishIcons.search,
                  kind: ButtonKind.ghost,
                  onPressed: () => context.go(Routes.suggestions),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SearchCard extends ConsumerWidget {
  const _SearchCard(this.search, this.f, {required this.manages, super.key});

  final JobSearch search;
  final Formats f;
  final bool manages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    final last = search.lastAt;
    final next = search.nextAt;
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          Text(search.name, style: TapishType.headingSm.copyWith(color: c.ink)),
          Text(
            [
              if (search.paused) s.searchPaused else s.searchOn,
              everyWords(s, f, search),
              search.boards.map(boardTitle).join(', '),
            ].join(' · '),
            style: soft,
          ),
          Text(
            search.lookFor.take(6).join(', '),
            style: TapishType.body.copyWith(color: c.ink),
          ),
          Text(
            [
              if (search.addStrong)
                s.searchInbox(search.line)
              else
                s.searchOnlySuggest,
              if (last != null)
                s.searchLast(
                  momentWords(s, f, last.toLocal(), now),
                  search.lastAdded,
                  search.lastSuggested,
                ),
              if (next != null && !search.paused && next.isAfter(now))
                s.searchNext(momentWords(s, f, next.toLocal(), now)),
            ].join('\n'),
            style: soft,
          ),
          if (manages)
            Wrap(
              spacing: TapishSpace.s2,
              runSpacing: TapishSpace.s2,
              children: [
                TapishButton(
                  label: s.open,
                  kind: ButtonKind.secondary,
                  onPressed: () => context.go(Routes.jobSearch(search.id!)),
                ),
                SearchButtons(search),
              ],
            ),
        ],
      ),
    );
  }
}

/// "Run now", "Pause" and "Delete".
class SearchButtons extends ConsumerWidget {
  const SearchButtons(this.search, {super.key, this.leaves = false});

  final JobSearch search;
  final bool leaves;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final page = Navigator.of(context, rootNavigator: true).context;
    final boards = ref.read(boardsProvider.notifier);
    Future<bool> act(String action) =>
        tryBoard(page, boards.search(action, id: search.id));
    return Wrap(
      spacing: TapishSpace.s2,
      runSpacing: TapishSpace.s2,
      children: [
        if (!search.paused)
          TapishButton(
            label: s.searchRun,
            kind: ButtonKind.ghost,
            onPressed: () async {
              if (await act('run') && page.mounted) {
                showTapishSnack(page, s.searchRunning);
              }
            },
          ),
        TapishButton(
          label: search.paused ? s.formResume : s.seqPause,
          kind: ButtonKind.ghost,
          onPressed: () => act(search.paused ? 'resume' : 'pause'),
        ),
        TapishButton(
          label: s.heldDelete,
          kind: ButtonKind.ghost,
          onPressed: () async {
            final router = GoRouter.of(context);
            if (!await act('delete')) return;
            if (leaves) router.go(Routes.boards);
            if (page.mounted) {
              showTapishSnack(
                page,
                s.searchDeleted,
                action: s.undo,
                onAction: () => act('back'),
              );
            }
          },
        ),
      ],
    );
  }
}
