import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/platform/app_keys.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/add_lead.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/search/data/recent.dart';
import 'package:tapish/features/search/domain/search.dart';
import 'package:tapish/features/search/presentation/keys_dialog.dart';
import 'package:tapish/features/search/presentation/search_entries.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/workspaces.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SRCH-01 over the screen that is open. On a phone it fills the screen.
void openSearch(BuildContext context) {
  final phone = MediaQuery.sizeOf(context).width < TapishLayout.breakpointRail;
  showDialog<void>(
    context: context,
    barrierColor: context.colors.scrim,
    builder: (context) {
      final c = context.colors;
      if (phone) {
        return Material(
          color: c.bg,
          child: const SafeArea(bottom: false, child: SearchView(dialog: true)),
        );
      }
      return SafeArea(
        child: Align(
          alignment: const Alignment(0, -.6),
          child: Padding(
            padding: const EdgeInsets.all(TapishSpace.s4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640, maxHeight: 620),
              child: Material(
                color: c.surfaceRaised,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: c.rule),
                  borderRadius: BorderRadius.circular(TapishRadius.lg),
                ),
                clipBehavior: Clip.antiAlias,
                child: Semantics(
                  scopesRoute: true,
                  explicitChildNodes: true,
                  label: Strings.of(context).searchTitle,
                  child: const SearchView(dialog: true),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// SRCH-02: every result, at an address that can be kept.
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key, this.text = '', this.kind});

  final String text;
  final FoundKind? kind;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 800),
      child: SearchView(text: text, kind: kind),
    ),
  );
}

sealed class _Line;

class _Head extends _Line {
  _Head(this.text, {this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;
}

class _Hit extends _Line {
  _Hit(this.entry);

  final Entry entry;
}

class _More extends _Line {
  _More(this.kind, this.count);

  final FoundKind kind;
  final int count;
}

class _Words extends _Line {
  _Words(this.text);

  final String text;
}

class SearchView extends ConsumerStatefulWidget {
  const SearchView({super.key, this.dialog = false, this.text = '', this.kind});

  final bool dialog;
  final String text;
  final FoundKind? kind;

  @override
  ConsumerState<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends ConsumerState<SearchView> {
  static const _each = 5;

  late final _box = TextEditingController(text: widget.text);
  final _focus = FocusNode();
  final _scroll = ScrollController();
  late FoundKind? _kind = widget.kind;
  late String _typed = widget.text;
  int _at = 0;
  Timer? _wait;
  SearchIndex _index = SearchIndex(const []);
  List<Object?> _made = const [];
  List<_Line> _lines = const [];
  final GlobalKey _marked = GlobalKey();

  @override
  void initState() {
    super.initState();
    // After the frame: the dialog takes the focus while it opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (widget.dialog || widget.text.isEmpty)) {
        _focus.requestFocus();
      }
    });
  }

  @override
  void didUpdateWidget(SearchView old) {
    super.didUpdateWidget(old);
    // Another address: a link, or the way back.
    if (widget.text != old.text && widget.text != _typed) {
      _wait?.cancel();
      _box.text = _typed = widget.text;
    }
    if (widget.kind != old.kind) _kind = widget.kind;
  }

  @override
  void dispose() {
    _wait?.cancel();
    _box.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Rights get _rights => (
    manages: ref.watch(myWorkspaceProvider).value?.manages ?? true,
    demo: ref.watch(demoProvider),
    assistant: ref.watch(featureProvider(Feature.assistant)),
    helped: ref.watch(supportServerProvider) != null,
    moreWorkspaces: !ref.watch(demoProvider) && _workspaces > 1,
  );

  int get _workspaces => ref.watch(workspacesProvider).value?.length ?? 1;

  void _learn(Strings s, Formats f) {
    final sources = [
      ref.watch(myLeadsProvider).value,
      ref.watch(clientsProvider).value,
      ref.watch(contactsProvider).value,
      ref.watch(notesProvider).value,
      ref.watch(papersProvider).value,
      ref.watch(projectsProvider).value,
      _rights,
      s,
      f,
    ];
    if (listEquals(sources, _made)) return;
    _made = sources;
    _index = SearchIndex([
      ...commandEntries(s, _rights),
      ...recordEntries(
        s,
        f,
        leads: ref.read(myLeadsProvider).value ?? const [],
        clients: ref.read(clientsProvider).value ?? const [],
        contacts: ref.read(contactsProvider).value ?? const [],
        notes: ref.read(notesProvider).value ?? const <LeadNote>[],
        papers: ref.read(papersProvider).value ?? const [],
        projects: ref.read(projectsProvider).value ?? const [],
      ),
      ...settingEntries(s, _rights),
    ]);
  }

  void _changed(String text) {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      setState(() {
        _typed = text;
        _at = 0;
      });
      _address();
    });
  }

  void _pick(FoundKind? kind) {
    setState(() {
      _kind = kind;
      _at = 0;
    });
    _address();
  }

  /// The page can be linked. The way back skips each letter.
  void _address() {
    if (widget.dialog) return;
    Router.neglect(
      context,
      () => context.go(Routes.searchFor(_typed.trim(), _kind?.name)),
    );
  }

  void _open(Entry entry) {
    final app = Navigator.of(context, rootNavigator: true).context;
    final router = GoRouter.of(context);
    final theme = ref.read(demoSettingsProvider.notifier);
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (widget.dialog) Navigator.pop(context);
    switch (entry.path) {
      case Command.newLead:
        if (!widget.dialog) router.go(Routes.myLeads);
        unawaited(showAddLead(app));
      case Command.theme:
        unawaited(theme.setTheme(dark ? ThemeMode.light : ThemeMode.dark));
      case Command.keys:
        unawaited(showKeys(app));
      case Command.workspaces:
        unawaited(showWorkspaces(app));
      case final path:
        router.go(path);
    }
  }

  void _move(int by) {
    final hits = _lines.whereType<_Hit>().toList();
    if (hits.isEmpty) return;
    setState(() => _at = (_at + by) % hits.length);
    final entry = hits[_at].entry;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        [entry.title, entry.line].where((t) => t.isNotEmpty).join(', '),
        Directionality.of(context),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_marked.currentContext case final shown?) {
        Scrollable.ensureVisible(shown, alignment: .5);
      }
    });
  }

  void _enter() {
    // What was typed a moment ago counts too.
    if (_box.text != _typed) {
      _wait?.cancel();
      setState(() {
        _typed = _box.text;
        _at = 0;
      });
      _look(Strings.of(context));
    }
    final hits = _lines.whereType<_Hit>().toList();
    if (_at < hits.length) _open(hits[_at].entry);
  }

  void _look(Strings s) {
    final only = _typed.trimLeft().startsWith('>');
    final text = only ? _typed.trimLeft().substring(1) : _typed;
    final kind = only ? FoundKind.command : _kind;
    final short = fold(text).trim().length < 2;
    if (short) {
      final recent = [
        for (final path in ref.read(recentProvider)) ?_index.at(path),
      ];
      final commands = commandEntries(s, _rightsNow);
      _lines = [
        if (kind == null) ...[
          _Head(
            s.recentWord,
            action: recent.isEmpty ? null : s.recentClear,
            onAction: () => ref.read(recentProvider.notifier).clear(),
          ),
          if (recent.isEmpty) _Words(s.recentNone),
          for (final entry in recent) _Hit(entry),
        ],
        if (kind == null || kind == FoundKind.command) ...[
          _Head(s.commandsWord),
          for (final entry in kind == null ? commands.take(6) : commands)
            _Hit(entry),
        ],
        if (kind != null && kind != FoundKind.command) _Words(s.searchMore),
      ];
      return;
    }
    final found = _index.find(text);
    _lines = [
      for (final MapEntry(key: held, value: entries) in found.entries)
        if (kind == null || kind == held) ...[
          _Head(foundWord(s, held)),
          for (final entry in kind == null ? entries.take(_each) : entries)
            _Hit(entry),
          if (kind == null && entries.length > _each)
            _More(held, entries.length),
        ],
    ];
    if (_lines.isEmpty) _lines = [_Words(s.searchNothing(text.trim()))];
  }

  late Rights _rightsNow;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    _learn(s, Formats.of(context));
    _rightsNow = _rights;
    ref.watch(recentProvider);
    _look(s);
    final phone =
        MediaQuery.sizeOf(context).width < TapishLayout.breakpointRail;
    var hit = -1;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
      },
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TapishSpace.s4,
              TapishSpace.s4,
              TapishSpace.s4,
              TapishSpace.s2,
            ),
            child: Row(
              spacing: TapishSpace.s2,
              children: [
                Expanded(
                  child: TapishField(
                    label: s.searchTitle,
                    showLabel: false,
                    hint: s.searchHint,
                    icon: TapishIcons.search,
                    controller: _box,
                    focusNode: _focus,
                    keepsFocus: true,
                    textInputAction: TextInputAction.search,
                    onChanged: _changed,
                    onSubmitted: (_) => _enter(),
                  ),
                ),
                if (widget.dialog)
                  TapishIconButton(
                    icon: TapishIcons.close,
                    label: s.closeSearch,
                    onPressed: () => Navigator.pop(context),
                  ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
            child: Row(
              spacing: TapishSpace.s2,
              children: [
                PickChip(
                  text: s.filterAll,
                  selected: _kind == null,
                  onPressed: () => _pick(null),
                ),
                for (final kind in [
                  ...FoundKind.values.skip(1),
                  FoundKind.command,
                ])
                  PickChip(
                    text: foundWord(s, kind),
                    selected: _kind == kind,
                    onPressed: () => _pick(kind),
                  ),
              ],
            ),
          ),
          const SizedBox(height: TapishSpace.s2),
          Expanded(
            child: ListView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                TapishSpace.s2,
                0,
                TapishSpace.s2,
                MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
              ),
              children: [
                for (final line in _lines)
                  switch (line) {
                    _Head() => Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: TapishSpace.s3,
                        top: TapishSpace.s2,
                        bottom: TapishSpace.s1,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Overline(line.text, color: c.ink2),
                            ),
                          ),
                          if (line.action case final action?)
                            TapishButton(
                              label: action,
                              kind: ButtonKind.ghost,
                              onPressed: line.onAction,
                            ),
                        ],
                      ),
                    ),
                    _Hit() => _Row(
                      line.entry,
                      typed: _typed,
                      key: ++hit == _at ? _marked : null,
                      chosen: hit == _at && (hasKeyboard || !phone),
                      onPressed: () => _open(line.entry),
                    ),
                    _More() => Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TapishButton(
                        label: s.showAllCount(line.count),
                        kind: ButtonKind.ghost,
                        onPressed: () {
                          if (!widget.dialog) return _pick(line.kind);
                          final router = GoRouter.of(context);
                          Navigator.pop(context);
                          router.go(
                            Routes.searchFor(_typed.trim(), line.kind.name),
                          );
                        },
                      ),
                    ),
                    _Words() => Padding(
                      padding: const EdgeInsets.all(TapishSpace.s3),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          line.text,
                          style: TapishType.body.copyWith(color: c.ink2),
                        ),
                      ),
                    ),
                  },
              ],
            ),
          ),
          if (widget.dialog && hasKeyboard && !phone)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: TapishSpace.s4,
                vertical: TapishSpace.s2,
              ),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.rule)),
              ),
              child: Text(
                s.searchKeys,
                style: TapishType.caption.copyWith(color: c.ink2),
              ),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(
    this.entry, {
    required this.typed,
    required this.chosen,
    required this.onPressed,
    super.key,
  });

  final Entry entry;
  final String typed;
  final bool chosen;
  final VoidCallback onPressed;

  /// The part of a long text around the first word that fits.
  String get _part {
    final title = entry.title;
    if (title.length < 120) return title;
    final parts = marked(title, typed);
    final before = parts.isEmpty || parts.first.$2 || parts.length < 2
        ? 0
        : parts.first.$1.length;
    if (before < 60) return title;
    final from = title.lastIndexOf(' ', before - 30) + 1;
    return '…${title.substring(from)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = TapishType.body.copyWith(color: c.ink);
    return Semantics(
      selected: chosen,
      child: Pressable(
        onPressed: onPressed,
        radius: TapishRadius.sm,
        builder: (context, state) => Container(
          constraints: const BoxConstraints(minHeight: TapishSize.touch),
          padding: const EdgeInsets.symmetric(
            horizontal: TapishSpace.s3,
            vertical: TapishSpace.s2,
          ),
          decoration: BoxDecoration(
            color: chosen ? c.selectedWash : stateLayer(c, state),
            borderRadius: BorderRadius.circular(TapishRadius.sm),
          ),
          child: Row(
            spacing: TapishSpace.s3,
            children: [
              TapishIcon(foundIcon(entry.kind), color: c.ink2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          for (final (text, match) in marked(_part, typed))
                            TextSpan(
                              text: text,
                              style: match ? style.weight(700) : style,
                            ),
                        ],
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (entry.line.isNotEmpty)
                      Text(
                        entry.line,
                        style: TapishType.bodySm.copyWith(color: c.ink2),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the search. Wide in the sidebar, with its keys.
class SearchButton extends StatelessWidget {
  const SearchButton({super.key, this.wide = false});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    if (!wide) {
      return TapishIconButton(
        icon: TapishIcons.search,
        label: s.searchOpen,
        onPressed: () => openSearch(context),
      );
    }
    final c = context.colors;
    return Pressable(
      label: s.searchOpen,
      excludeChild: true,
      onPressed: () => openSearch(context),
      builder: (context, state) => Container(
        constraints: const BoxConstraints(minHeight: TapishSize.controlMd),
        padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s3),
        decoration: BoxDecoration(
          color: state.hover ? c.selectedWash : c.surfaceRaised,
          border: Border.all(color: c.ruleStrong),
          borderRadius: BorderRadius.circular(TapishRadius.md),
        ),
        child: Row(
          spacing: TapishSpace.s3,
          children: [
            TapishIcon(TapishIcons.search, color: c.ink2),
            Expanded(
              child: Text(
                s.searchOpen,
                style: TapishType.body.copyWith(color: c.ink2),
              ),
            ),
            if (hasKeyboard)
              Text(
                commandKey('K'),
                style: TapishType.caption.copyWith(color: c.ink2),
              ),
          ],
        ),
      ),
    );
  }
}
