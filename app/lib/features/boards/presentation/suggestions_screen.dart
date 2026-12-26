import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/boards/data/my_boards.dart';
import 'package:tapish/features/boards/domain/boards.dart';
import 'package:tapish/features/boards/presentation/board_words.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/scoring/presentation/score_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// FEED-01: what the saved searches found and did not add by themselves.
class SuggestionsScreen extends ConsumerStatefulWidget {
  const SuggestionsScreen({super.key});

  @override
  ConsumerState<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends ConsumerState<SuggestionsScreen> {
  final _word = TextEditingController();
  String? _search;
  String? _board;
  bool _newest = false;
  int _most = 30;

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? true;
    return BoardPage(
      title: s.suggestions,
      text: s.suggestionsText,
      backTo: Routes.myLeads,
      backLabel: s.backToLeads,
      builder: (all) {
        final settings = Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishButton(
            label: s.searchesTitle,
            icon: TapishIcons.settings,
            kind: ButtonKind.ghost,
            onPressed: () => context.go(Routes.boards),
          ),
        );
        if (all.searches.isEmpty) {
          return [
            StateMessage(
              icon: TapishIcons.search,
              title: s.searchFirst,
              text: manages ? null : s.searchAskOwner,
              action: manages ? s.searchNew : null,
              onAction: manages ? () => context.go(Routes.boards) : null,
            ),
          ];
        }
        final word = _word.text.trim().toLowerCase();
        final shown = [
          for (final l in all.suggestions)
            if ((_search == null || l.searches.contains(_search)) &&
                (_board == null || l.board == _board) &&
                (word.isEmpty ||
                    '${l.title} ${l.company} ${l.tags.join(' ')}'
                        .toLowerCase()
                        .contains(word)))
              l,
        ];
        final score = ref.watch(listingScoreProvider);
        int points(Listing l) => score(l).score.score;
        shown.sort(
          (a, b) => _newest
              ? b.postedAt.compareTo(a.postedAt)
              : points(b).compareTo(points(a)),
        );
        Widget chip(
          String text, {
          required bool on,
          required VoidCallback tap,
        }) =>
            PickChip(text: text, selected: on, onPressed: () => setState(tap));
        return [
          if (all.suggestions.isEmpty)
            StateMessage(icon: TapishIcons.success, title: s.suggestionsNone)
          else ...[
            TapishField(
              label: s.suggestionsFilter,
              controller: _word,
              icon: TapishIcons.search,
              onChanged: (_) => setState(() {}),
            ),
            Wrap(
              spacing: TapishSpace.s2,
              runSpacing: TapishSpace.s2,
              children: [
                chip(
                  s.suggestionsBest,
                  on: !_newest,
                  tap: () => _newest = false,
                ),
                chip(s.suggestionsNew, on: _newest, tap: () => _newest = true),
                if (all.searches.length > 1)
                  for (final x in all.searches)
                    chip(
                      x.name,
                      on: _search == x.id,
                      tap: () => _search = _search == x.id ? null : x.id,
                    ),
                if (all.on.length > 1)
                  for (final b in all.on)
                    chip(
                      boardTitle(b),
                      on: _board == b,
                      tap: () => _board = _board == b ? null : b,
                    ),
              ],
            ),
            if (shown.isEmpty) StateMessage(title: s.suggestionsFilterNone),
            for (final l in shown.take(_most))
              _Card(l, points(l), all.searches, key: ValueKey(l.id)),
            if (shown.length > _most)
              TapishButton(
                label: s.suggestionMore,
                kind: ButtonKind.secondary,
                onPressed: () => setState(() => _most += 30),
              ),
          ],
          Text(s.boardSource, style: TapishType.bodySm.copyWith(color: c.ink2)),
          settings,
        ];
      },
    );
  }
}

String whyWords(Strings s, Listing listing) => switch (listing.why) {
  'limit' => s.suggestionMost,
  'only' => s.suggestionOnly,
  _ => s.suggestionLine,
};

class _Card extends StatelessWidget {
  const _Card(this.listing, this.score, this.searches, {super.key});

  final Listing listing;
  final int score;
  final List<JobSearch> searches;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    final pay = listing.pay;
    final names = [
      for (final x in searches)
        if (listing.searches.contains(x.id)) x.name,
    ];
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s4,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: TapishSpace.s1,
                  children: [
                    Text(
                      listing.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TapishType.headingSm.copyWith(color: c.ink),
                    ),
                    Text(
                      [
                        if (listing.company.isNotEmpty) listing.company,
                        momentWords(
                          s,
                          f,
                          listing.postedAt.toLocal(),
                          DateTime.now(),
                        ),
                        if (listing.work.isNotEmpty) listing.work,
                        if (listing.place.isNotEmpty) listing.place,
                      ].join(' · '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: soft,
                    ),
                    if (pay != null)
                      Text(
                        payWords(s, f, pay),
                        style: TapishType.body.copyWith(color: c.ink),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ScoreMark(score),
                  Text(
                    s.suggestionScore,
                    style: TapishType.caption.copyWith(color: c.ink2),
                  ),
                ],
              ),
            ],
          ),
          if (listing.tags.isNotEmpty)
            Text(
              listing.tags.take(5).join(', '),
              style: TapishType.bodySm.copyWith(color: c.ink),
            ),
          Text(
            [
              s.suggestionBy(names.join(', ')),
              whyWords(s, listing),
            ].join(' · '),
            style: soft,
          ),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TapishButton(
                label: s.open,
                kind: ButtonKind.ghost,
                onPressed: () => context.go(Routes.suggestion(listing.id)),
              ),
              ListingActions(listing),
              CreditLink(
                s.suggestionVia(boardTitle(listing.board)),
                listing.url,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Save as lead" and "Hide".
class ListingActions extends ConsumerStatefulWidget {
  const ListingActions(this.listing, {super.key, this.leaves = false});

  final Listing listing;

  /// The page shows this listing only, so it goes back to the list.
  final bool leaves;

  @override
  ConsumerState<ListingActions> createState() => _ListingActionsState();
}

class _ListingActionsState extends ConsumerState<ListingActions> {
  bool _busy = false;

  Future<void> _do(String action) async {
    final s = Strings.of(context);
    // The card is gone when "Undo" is pressed.
    final page = Navigator.of(context, rootNavigator: true).context;
    final router = GoRouter.of(context);
    final boards = ref.read(boardsProvider.notifier);
    final id = widget.listing.id;
    setState(() => _busy = true);
    String? lead;
    final done = await tryBoard(
      context,
      boards.suggestion(id, action).then((made) => lead = made),
    );
    if (mounted) setState(() => _busy = false);
    if (!done || !page.mounted) return;
    if (widget.leaves) router.go(Routes.suggestions);
    lead == null
        ? showTapishSnack(
            page,
            s.suggestionHidden,
            action: s.undo,
            onAction: () => tryBoard(page, boards.suggestion(id, 'back')),
          )
        : showTapishSnack(
            page,
            s.suggestionSaved,
            action: s.openLead,
            onAction: () => router.go(Routes.myLead(lead!)),
          );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Wrap(
      spacing: TapishSpace.s2,
      runSpacing: TapishSpace.s2,
      children: [
        TapishButton(
          label: s.suggestionSave,
          kind: widget.leaves ? ButtonKind.primary : ButtonKind.secondary,
          loading: _busy,
          onPressed: () => _do('save'),
        ),
        TapishButton(
          label: s.suggestionHide,
          kind: ButtonKind.ghost,
          onPressed: _busy ? null : () => _do('hide'),
        ),
      ],
    );
  }
}

/// FEED-02.
class SuggestionScreen extends ConsumerWidget {
  const SuggestionScreen(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final listing = ref
        .watch(boardsProvider)
        .value
        ?.suggestions
        .where((l) => l.id == id)
        .firstOrNull;
    return BoardPage(
      title: listing?.title ?? s.suggestions,
      text: listing == null || listing.company.isEmpty ? null : listing.company,
      backTo: Routes.suggestions,
      backLabel: s.suggestionsBack,
      builder: (all) {
        if (listing == null) {
          return [
            StateMessage(
              title: s.suggestionGone,
              action: s.suggestionsBack,
              onAction: () => context.go(Routes.suggestions),
            ),
          ];
        }
        final board = boardTitle(listing.board);
        final body = TapishType.body.copyWith(color: c.ink);
        final (:facts, :score) = ref.watch(listingScoreProvider)(listing);
        final words = ScoreWords(
          s,
          f,
          facts,
          score,
          ref.watch(scoreBasisProvider).rules,
        );
        return [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CreditLink(s.suggestionOriginal(board), listing.url),
          ),
          Text(
            [
              s.suggestionPosted(
                momentWords(s, f, listing.postedAt.toLocal(), DateTime.now()),
              ),
              if (listing.work.isNotEmpty) listing.work,
              if (listing.place.isNotEmpty) listing.place,
              if (listing.pay case final pay?) payWords(s, f, pay),
            ].join(' · '),
            style: body,
          ),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              ListingActions(listing, leaves: true),
              TapishButton(
                label: s.suggestionApply(board),
                icon: TapishIcons.external,
                kind: ButtonKind.secondary,
                onPressed: () => openListing(context, ref, listing.applyUrl),
              ),
            ],
          ),
          if (listing.description.isNotEmpty)
            SelectableText(listing.description, style: body),
          const SizedBox(height: TapishSpace.s2),
          Text(
            s.suggestionScore,
            style: TapishType.headingSm.copyWith(color: c.ink),
          ),
          ScoreMark(score.score, size: ScoreSize.card),
          Ledger(score: score.score, entries: words.ledger(onFlag: null)),
        ];
      },
    );
  }
}
