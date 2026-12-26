import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/components/word_list.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/boards/data/my_boards.dart';
import 'package:tapish/features/boards/domain/boards.dart';
import 'package:tapish/features/boards/presentation/board_words.dart';
import 'package:tapish/features/boards/presentation/boards_screen.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/mail/presentation/mail_settings.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// FEED-04: what to look for, how often, and where the matches go.
class SearchEditor extends ConsumerStatefulWidget {
  const SearchEditor(this.id, {super.key});

  /// "new" for a search that does not exist yet.
  final String id;

  @override
  ConsumerState<SearchEditor> createState() => _SearchEditorState();
}

class _SearchEditorState extends ConsumerState<SearchEditor> {
  final _name = TextEditingController();
  final _line = TextEditingController();
  final _look = GlobalKey<WordListState>();
  final _leave = GlobalKey<WordListState>();
  JobSearch? _search;
  bool _edited = false;
  bool _asked = false;
  bool _busy = false;
  SearchPreview? _found;
  Timer? _soon;
  int _turn = 0;

  bool get _isNew => widget.id == 'new';

  @override
  void dispose() {
    _soon?.cancel();
    _name.dispose();
    _line.dispose();
    super.dispose();
  }

  void _fill(Strings s, JobBoards all) {
    final basis = ref.read(scoreBasisProvider);
    final search = _isNew
        ? JobSearch(
            name: s.searchDefault(all.searches.length + 1),
            boards: all.on,
            lookFor: basis.skills.take(30).toList(),
            leaveOut: basis.rules.blocked.take(30).toList(),
          )
        : all.searches.where((x) => x.id == widget.id).firstOrNull;
    if (search == null) return;
    _search = search;
    _name.text = search.name;
    _line.text = '${search.line}';
    _look2();
  }

  /// Asks for the preview when the person has stopped for a moment.
  void _look2() {
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 500), () async {
      final search = _search;
      if (!mounted || search == null) return;
      final turn = ++_turn;
      if (search.boards.isEmpty || search.lookFor.isEmpty) {
        setState(() => _found = (count: 0, listings: const []));
        return;
      }
      try {
        final found = await ref.read(boardsProvider.notifier).preview(search);
        if (mounted && turn == _turn) setState(() => _found = found);
      } on SyncFailure {
        // The page says itself when it is offline; a preview is only an extra.
        if (mounted && turn == _turn) setState(() => _found = null);
      }
    });
  }

  void _set(JobSearch search, {bool finds = true}) {
    setState(() {
      _search = search;
      _edited = true;
    });
    if (finds) _look2();
  }

  int? get _score {
    final score = int.tryParse(_line.text.trim());
    return score == null || score < 0 || score > 100 ? null : score;
  }

  Future<void> _save() async {
    if (!(_look.currentState?.commit() ?? true) ||
        !(_leave.currentState?.commit() ?? true)) {
      return;
    }
    setState(() => _asked = true);
    final search = _search!;
    final score = search.addStrong ? _score : search.line;
    if (_name.text.trim().isEmpty ||
        search.boards.isEmpty ||
        search.lookFor.isEmpty ||
        score == null) {
      return;
    }
    setState(() => _busy = true);
    final router = GoRouter.of(context);
    final done = await tryBoard(
      context,
      ref
          .read(boardsProvider.notifier)
          .search(
            _isNew ? 'new' : 'save',
            id: search.id,
            search: search.copyWith(name: _name.text.trim(), line: score),
          ),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (done) _edited = false;
    });
    if (done) {
      ref.read(unsavedProvider.notifier).set(unsaved: false);
      router.go(Routes.boards);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final zone = ref.watch(myWorkspaceProvider).value?.timeZone ?? 'UTC';
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    return UnsavedForm(
      changed: _edited,
      child: BoardPage(
        title: _isNew ? s.searchNew : s.searchEdit,
        backTo: Routes.boards,
        backLabel: s.searchBack,
        builder: (all) {
          if (_search == null) _fill(s, all);
          final search = _search;
          if (search == null) {
            return [
              StateMessage(
                title: s.searchGone,
                action: s.searchBack,
                onAction: () => context.go(Routes.boards),
              ),
            ];
          }
          Widget wrong(String text) => Semantics(
            liveRegion: true,
            child: Text(
              text,
              style: TapishType.bodySm.copyWith(color: c.crimson),
            ),
          );
          return [
            TapishField(
              label: s.nameWord,
              controller: _name,
              error: _asked && _name.text.trim().isEmpty ? s.searchName : null,
              onChanged: (_) => _set(search, finds: false),
            ),
            if (all.on.length > 1 || search.boards.isEmpty) ...[
              Text(
                s.searchBoards,
                style: TapishType.label.copyWith(color: c.ink),
              ),
              Wrap(
                spacing: TapishSpace.s4,
                children: [
                  for (final board in all.on)
                    TapishCheck(
                      label: boardTitle(board),
                      value: search.boards.contains(board),
                      onChanged: (on) => _set(
                        search.copyWith(
                          boards: [
                            for (final b in all.on)
                              if (b == board ? on : search.boards.contains(b))
                                b,
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (_asked && search.boards.isEmpty) wrong(s.searchBoardsBad),
            ],
            WordList(
              key: _look,
              title: s.searchLook,
              addLabel: s.searchLookAdd,
              words: search.lookFor,
              onChanged: (words) => _set(_search!.copyWith(lookFor: words)),
            ),
            if (_asked && search.lookFor.isEmpty) wrong(s.searchLookBad),
            WordList(
              key: _leave,
              title: s.searchLeave,
              addLabel: s.searchLeaveAdd,
              words: search.leaveOut,
              onChanged: (words) => _set(_search!.copyWith(leaveOut: words)),
            ),
            TapishCheck(
              kind: CheckKind.toggle,
              label: s.searchContract,
              value: search.contractOnly,
              onChanged: (on) => _set(search.copyWith(contractOnly: on)),
            ),
            ChoiceField<SearchEvery>(
              label: s.searchEvery,
              value: search.every,
              options: {
                SearchEvery.hour: s.searchHourly,
                SearchEvery.day: s.repeatDay,
                SearchEvery.week: s.repeatWeek,
              },
              onPicked: (every) =>
                  _set(search.copyWith(every: every), finds: false),
            ),
            if (search.every == SearchEvery.week)
              ChoiceField<int>(
                label: s.dayWord,
                value: search.weekday,
                options: {
                  for (final (i, day) in weekdays(s).indexed) i + 1: day,
                },
                onPicked: (day) =>
                    _set(search.copyWith(weekday: day), finds: false),
              ),
            if (search.every != SearchEvery.hour)
              ChoiceField<int>(
                label: s.timeField,
                value: search.minutes,
                options: timesOfDay(f, also: search.minutes),
                help: s.searchZone(zone),
                onPicked: (at) =>
                    _set(search.copyWith(minutes: at), finds: false),
              ),
            TapishCheck(
              kind: CheckKind.toggle,
              label: s.searchAdd,
              value: search.addStrong,
              onChanged: (on) =>
                  _set(search.copyWith(addStrong: on), finds: false),
            ),
            if (search.addStrong) ...[
              TapishField(
                label: s.searchScore,
                controller: _line,
                keyboard: TextInputType.number,
                error: _asked && _score == null ? s.searchScoreBad : null,
                onChanged: (_) => _set(search, finds: false),
              ),
              Text(s.searchLimit, style: soft),
            ],
            TapishBanner(title: s.searchPromise, icon: TapishIcons.shieldCheck),
            _Preview(
              _found,
              line: search.addStrong ? _score ?? search.line : null,
            ),
            Wrap(
              spacing: TapishSpace.s2,
              runSpacing: TapishSpace.s2,
              children: [
                TapishButton(
                  label: _isNew ? s.searchCreate : s.saveChanges,
                  loading: _busy,
                  onPressed: _isNew || _edited ? _save : null,
                ),
                TapishButton(
                  label: s.cancel,
                  kind: ButtonKind.ghost,
                  onPressed: () => context.go(Routes.boards),
                ),
                if (!_isNew) SearchButtons(search, leaves: true),
              ],
            ),
          ];
        },
      ),
    );
  }
}

class _Preview extends ConsumerWidget {
  const _Preview(this.found, {required this.line});

  final SearchPreview? found;

  /// The score from which a match goes to the inbox, or null.
  final int? line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final found = this.found;
    if (found == null) return const SizedBox.shrink();
    final body = TapishType.body.copyWith(color: c.ink);
    final score = ref.watch(listingScoreProvider);
    final scored = [
      for (final l in found.listings.take(30)) (l, score(l).score.score),
    ];
    final strong = line == null ? 0 : scored.where((x) => x.$2 >= line!).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        Semantics(
          header: true,
          child: Text(
            s.searchPreview,
            style: TapishType.headingSm.copyWith(color: c.ink),
          ),
        ),
        if (found.count == 0)
          Text(s.searchPreviewNone, style: body)
        else ...[
          Text(
            [
              s.searchPreviewCount(found.count),
              s.searchPreviewSplit(
                scored.length,
                strong,
                scored.length - strong,
              ),
            ].join(' '),
            style: body,
          ),
          for (final (listing, points) in scored.take(5))
            Row(
              spacing: TapishSpace.s3,
              children: [
                Expanded(child: Text(listing.title, style: body)),
                ScoreMark(points, size: ScoreSize.table),
              ],
            ),
        ],
      ],
    );
  }
}
