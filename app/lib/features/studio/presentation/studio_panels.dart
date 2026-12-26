import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/text_diff.dart';
import 'package:tapish/features/studio/domain/checklist.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/presentation/studio_session.dart';
import 'package:tapish/features/studio/presentation/studio_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// What the panels ask the studio for, because it needs more than the text.
abstract interface class StudioHost {
  StudioSession get session;

  /// Whether the AI can be asked now: with a permission or a question for one.
  bool get aiReady;

  void openBrief();
  void openEditor();
  void openVersionsByAngle();
  Future<void> write();
  Future<void> rewriteAs(Angle angle);
  Future<void> rewriteClaim(Claim claim);
  Future<void> addToProfile(Claim claim);
  void removeClaim(Claim claim);

  /// Null where no snippet can be made here.
  VoidCallback? get newSnippet;
  void tell(String text);
}

Widget _quiet(BuildContext context, String text) =>
    Text(text, style: TapishType.bodySm.copyWith(color: context.colors.ink2));

Widget _lines(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: TapishSpace.s3,
  children: children,
);

class _Row extends StatelessWidget {
  const _Row({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(top: TapishSpace.s3),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.colors.rule)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s1,
      children: children,
    ),
  );
}

/// STUDIO-03.
class ClaimsPanel extends StatelessWidget {
  const ClaimsPanel(this.host, {super.key});

  final StudioHost host;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final session = host.session;
    final data = session.data;
    final draft = session.draft;
    if (draft.isEmpty) return _quiet(context, s.claimsEmpty);
    final claims = draft.presentClaims;
    final decisions = draft.decisions;
    final open = session.openFlags;
    final traced = [
      for (final claim in claims)
        if (draft.stateOf(claim, data.facts) == ClaimState.traced ||
            decisions[claim.id]?.state == 'added')
          claim,
    ].length;
    final reason = switch (session.checkProblem) {
      'offline' => s.checkOffline,
      'paused' => s.checkPaused,
      'unavailable' => s.checkUnavailable,
      _ when data.sample && !data.demo => s.checkUnavailable,
      _ => null,
    };
    final small = Wrap(
      children: [
        TapishButton(
          label: s.checkNow,
          kind: ButtonKind.secondary,
          icon: TapishIcons.retry,
          onPressed: session.checking || session.running ? null : session.check,
        ),
      ],
    );
    return _lines([
      if (session.checking)
        Semantics(
          liveRegion: true,
          child: Row(
            spacing: TapishSpace.s2,
            children: [
              TapishIcon(TapishIcons.hourglass, color: c.ink2),
              Text(
                s.checkingClaims,
                style: TapishType.body.copyWith(color: c.ink2),
              ),
            ],
          ),
        )
      else if (draft.aiUnchecked)
        TapishBanner(
          kind: BannerKind.warning,
          title: s.claimsUnchecked,
          text: [s.claimsUncheckedText, ?reason].join(' '),
          action: small,
        )
      else if (!draft.isChecked) ...[
        _quiet(
          context,
          reason == null ? s.ownNotCheckedYet : s.ownNotChecked(reason),
        ),
        if (!data.sample || data.demo) small,
      ],
      if (data.demo) _quiet(context, s.demoCheck),
      if (draft.isChecked || claims.isNotEmpty)
        Row(
          spacing: TapishSpace.s2,
          children: [
            if (open.isEmpty && claims.isNotEmpty)
              TapishIcon(TapishIcons.success, color: c.ink),
            Expanded(
              child: Text(
                claims.isEmpty
                    ? s.noClaims
                    : open.isEmpty
                    ? s.allTraced(claims.length)
                    : s.claimsSummary(claims.length, traced, open.length),
                style: TapishType.body.copyWith(color: c.ink).weight(600),
              ),
            ),
          ],
        ),
      for (final claim in claims)
        _claim(
          context,
          s,
          f,
          claim,
          draft.stateOf(claim, data.facts),
          decisions[claim.id],
        ),
    ]);
  }

  Widget _claim(
    BuildContext context,
    Strings s,
    Formats f,
    Claim claim,
    ClaimState state,
    Decision? decision,
  ) {
    final session = host.session;
    final data = session.data;
    final fact = data.facts.where((held) => held.id == claim.fact).firstOrNull;
    final closed = state == ClaimState.traced || decision != null;
    final words = switch (decision?.state) {
      'dismissed' => s.dismissedBy(decision?.name ?? s.you),
      'kept' => s.keptByYou,
      'added' => s.nowInProfile,
      _ when state == ClaimState.traced && fact != null => s.fromProfileFact(
        factLine(s, f, fact),
      ),
      _ => flagReason(s, state),
    };
    final edits = data.online && host.aiReady;
    return _Row(
      children: [
        MenuRow(
          label: '“${claim.words}”',
          icon: closed ? TapishIcons.check : TapishIcons.warning,
          detail: '${claim.kind.word(s)} · $words',
          onPressed: () {
            host.openEditor();
            session.goTo(claim.words);
          },
        ),
        if (!closed)
          Wrap(
            spacing: TapishSpace.s1,
            children: [
              if (state == ClaimState.notTicked)
                TapishButton(
                  label: s.allowForDraft,
                  kind: ButtonKind.secondary,
                  onPressed: () => session.allow(claim),
                ),
              if (state == ClaimState.instruction)
                TapishButton(
                  label: s.keepWord,
                  kind: ButtonKind.secondary,
                  onPressed: () => session.decide(
                    claim,
                    'kept',
                    name: data.fields['my.name'],
                  ),
                ),
              TapishButton(
                label: s.removeWord,
                kind: ButtonKind.secondary,
                onPressed: () => host.removeClaim(claim),
              ),
              if (state != ClaimState.instruction)
                TapishButton(
                  label: edits ? s.rewriteWord : s.editMyself,
                  kind: ButtonKind.secondary,
                  onPressed: edits
                      ? () => host.rewriteClaim(claim)
                      : () {
                          host.openEditor();
                          session.goTo(claim.words);
                        },
                ),
              if (state == ClaimState.notInProfile) ...[
                TapishButton(
                  label: s.addToMyProfile,
                  kind: ButtonKind.secondary,
                  onPressed: data.online
                      ? () => host.addToProfile(claim)
                      : null,
                ),
                TapishButton(
                  label: s.notAboutMe,
                  kind: ButtonKind.ghost,
                  onPressed: () => session.decide(
                    claim,
                    'dismissed',
                    name: data.fields['my.name'],
                  ),
                ),
              ],
            ],
          )
        else if (decision != null && decision.state != 'added')
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(
              label: s.undo,
              kind: ButtonKind.ghost,
              onPressed: () => session.decide(claim, null),
            ),
          ),
      ],
    );
  }
}

enum CheckMark { pass, fix, unknown }

typedef CheckLine = ({CheckMark mark, String text, (int, int)? place});

/// STUDIO-04: the five lines for the text as it is.
List<CheckLine> checkLines(Strings s, Formats f, StudioSession session) {
  final draft = session.draft;
  final text = draft.text;
  final brief = session.brief;
  final length = brief.length ?? session.data.usualLength;
  final words = countWords(text);
  final over = brief.limit != null && text.length > brief.limit!;
  final opening = Checklist.opening(
    text,
    title: session.data.lead.title,
    skills: session.data.lead.skills,
  );
  final blanks = Checklist.blanks(text);
  final open = session.openFlags;
  final dismissed = draft.decisions.values
      .where((d) => d.state == 'dismissed')
      .length;
  CheckLine line(CheckMark mark, String text, [(int, int)? place]) =>
      (mark: mark, text: text, place: place);
  return [
    if (over)
      line(
        CheckMark.fix,
        s.overLimit(f.integer(text.length), f.integer(brief.limit!)),
      )
    else if (words < length.least || words > length.most)
      line(
        CheckMark.fix,
        s.lengthOff(words, length.word(s), length.least, length.most),
      )
    else
      line(CheckMark.pass, s.lengthRight(length.word(s), words)),
    switch (opening) {
      null => line(CheckMark.pass, s.openingRight),
      OpeningProblem.aboutYou => line(CheckMark.fix, s.openingYou, (0, 0)),
      OpeningProblem.notAboutJob => line(CheckMark.fix, s.openingJob, (0, 0)),
    },
    if (Checklist.asks(text))
      line(CheckMark.pass, s.hasQuestion)
    else
      line(CheckMark.fix, s.needsQuestion, (text.length, text.length)),
    if (open.isNotEmpty)
      line(
        CheckMark.fix,
        s.openClaims(open.length),
        findWords(text, open.first.words),
      )
    else if (!draft.isChecked)
      line(
        CheckMark.unknown,
        draft.aiUnchecked ? s.claimsUnchecked : s.claimsNotChecked,
      )
    else
      line(
        CheckMark.pass,
        dismissed == 0
            ? s.everyClaim
            : '${s.noOpenClaims} ${s.dismissedCount(dismissed)}',
      ),
    if (blanks.isEmpty)
      line(CheckMark.pass, s.noBlanks)
    else
      line(
        CheckMark.fix,
        s.blanksLeft(
          blanks.length,
          text.substring(blanks.first.$1, blanks.first.$2),
        ),
        blanks.first,
      ),
  ];
}

class ChecklistPanel extends StatelessWidget {
  const ChecklistPanel(this.host, {super.key});

  final StudioHost host;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    if (host.session.draft.isEmpty) return _quiet(context, s.checklistEmpty);
    return Column(
      children: [
        for (final line in checkLines(s, Formats.of(context), host.session))
          MenuRow(
            label: line.text,
            icon: switch (line.mark) {
              CheckMark.pass => TapishIcons.success,
              CheckMark.fix => TapishIcons.warning,
              CheckMark.unknown => TapishIcons.info,
            },
            detail: switch (line.mark) {
              CheckMark.pass => s.checkPass,
              CheckMark.fix => s.checkFix,
              CheckMark.unknown => s.checkUnknown,
            },
            onPressed: () {
              if (line.place case final place?) {
                host.openEditor();
                host.session.select(place);
              }
            },
          ),
      ],
    );
  }
}

/// STUDIO-12.
class AnglesPanel extends StatelessWidget {
  const AnglesPanel(this.host, {super.key});

  final StudioHost host;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final session = host.session;
    final data = session.data;
    final draft = session.draft;
    final openings = draft.openings;
    final brief = session.brief;
    final brieflyOpen = TapishButton(
      label: s.openBrief,
      kind: ButtonKind.secondary,
      onPressed: host.openBrief,
    );
    if (draft.briefUsed == null) {
      return _lines([
        _quiet(context, draft.isEmpty ? s.anglesEmpty : s.anglesByHand),
        if (draft.isEmpty)
          brieflyOpen
        else
          TapishButton(
            label: s.writeDraft,
            kind: ButtonKind.secondary,
            onPressed: host.write,
          ),
      ]);
    }
    final used = brief.angle;
    final others = [
      for (final angle in Angle.values)
        if (angle != used && openings.containsKey(angle)) angle,
    ];
    Widget name(Angle angle) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(angle.word(s), style: TapishType.headingSm.copyWith(color: c.ink)),
        _quiet(context, angle.about(s)),
      ],
    );
    return _lines([
      Text(s.anglesIntro, style: TapishType.body.copyWith(color: c.ink2)),
      TapishCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s2,
          children: [
            Row(
              spacing: TapishSpace.s2,
              children: [
                const TapishIcon(TapishIcons.check, size: TapishSize.iconSm),
                Text(
                  s.inThisDraft,
                  style: TapishType.labelSm.copyWith(color: c.ink2),
                ),
              ],
            ),
            name(used),
          ],
        ),
      ),
      for (final angle in others)
        TapishCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s2,
            children: [
              name(angle),
              Text(
                openings[angle]!,
                style: TapishType.body.copyWith(color: c.ink),
              ),
              Wrap(
                spacing: TapishSpace.s2,
                children: [
                  TapishButton(
                    label: s.useOpening,
                    kind: ButtonKind.secondary,
                    onPressed: session.running
                        ? null
                        : () async {
                            await session.useOpening(angle, openings[angle]!);
                            host.openEditor();
                          },
                  ),
                  if (!data.sample || data.demo)
                    TapishButton(
                      label: s.rewriteThisWay,
                      kind: ButtonKind.ghost,
                      onPressed: session.running || !data.online
                          ? null
                          : () => host.rewriteAs(angle),
                    ),
                ],
              ),
            ],
          ),
        ),
      if (others.isEmpty) ...[_quiet(context, s.noOtherAngle), brieflyOpen],
      if (used != Angle.similar && !openings.containsKey(Angle.similar))
        _quiet(context, s.similarNot),
      if (used != Angle.plan && brief.length == DraftLength.short)
        _quiet(context, s.planNot),
      if (!data.sample) _quiet(context, s.changesLeft(draft.changesLeft)),
      TapishButton(
        label: s.compareVersions,
        kind: ButtonKind.ghost,
        onPressed: host.openVersionsByAngle,
      ),
    ]);
  }
}

/// STUDIO-06.
class SnippetsPanel extends StatefulWidget {
  const SnippetsPanel(this.host, {super.key});

  final StudioHost host;

  @override
  State<SnippetsPanel> createState() => _SnippetsPanelState();
}

class _SnippetsPanelState extends State<SnippetsPanel> {
  static String _start(String body) {
    final line = body.replaceAll('\n', ' ');
    return line.length <= 80 ? line : '${line.characters.take(80)}…';
  }

  final _search = TextEditingController();
  String? _tag;
  String? _open;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final host = widget.host;
    final all = [
      for (final text in host.session.data.texts)
        if (text.isSnippet) text,
    ];
    final typed = _search.text.trim().toLowerCase();
    final shown = [
      for (final text in all)
        if ((_tag == null || text.tags.contains(_tag)) &&
            '${text.name} ${text.body}'.toLowerCase().contains(typed))
          text,
    ];
    final tags = {for (final text in all) ...text.tags};
    return _lines([
      if (all.isEmpty)
        _quiet(context, s.snippetsEmpty)
      else ...[
        TapishField(
          label: s.searchSnippets,
          hint: s.searchSnippets,
          showLabel: false,
          icon: TapishIcons.search,
          controller: _search,
          onChanged: (_) => setState(() {}),
        ),
        if (tags.isNotEmpty)
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              for (final tag in tags)
                PickChip(
                  text: tag,
                  selected: tag == _tag,
                  onPressed: () =>
                      setState(() => _tag = tag == _tag ? null : tag),
                ),
            ],
          ),
        if (shown.isEmpty) _quiet(context, s.noSnippet(_search.text.trim())),
        for (final text in shown)
          _Row(
            children: [
              MenuRow(
                label: text.name,
                detail: _open == text.id ? null : _start(text.body),
                onPressed: () =>
                    setState(() => _open = _open == text.id ? null : text.id),
              ),
              if (_open == text.id)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TapishSpace.s3,
                  ),
                  child: Text(
                    text.body,
                    style: TapishType.body.copyWith(color: c.ink2),
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: s.insertWord,
                  icon: TapishIcons.plus,
                  kind: ButtonKind.secondary,
                  onPressed: host.session.running
                      ? null
                      : () {
                          if (host.session.insert(text.body)) {
                            host
                              ..openEditor()
                              ..tell(s.snippetAdded(text.name));
                          } else {
                            host.tell(s.snippetTooLong);
                          }
                        },
                ),
              ),
            ],
          ),
      ],
      if (host.newSnippet case final make?)
        TapishButton(
          label: s.newSnippet,
          kind: ButtonKind.ghost,
          onPressed: make,
        ),
    ]);
  }
}

/// STUDIO-05.
class VersionsPanel extends StatefulWidget {
  const VersionsPanel(this.host, {super.key, this.byAngle = false});

  final StudioHost host;
  final bool byAngle;

  @override
  State<VersionsPanel> createState() => _VersionsPanelState();
}

class _VersionsPanelState extends State<VersionsPanel> {
  late bool _byAngle = widget.byAngle;

  Future<void> _view(DraftVersion version) async {
    final s = Strings.of(context);
    final session = widget.host.session;
    final now = session.text.text;
    final same = version.text == now;
    final restore = await showTapishDialog<bool>(
      context,
      (context) => _VersionView(version: version, now: now, same: same),
    );
    if (!(restore ?? false)) return;
    await session.restore(version);
    widget.host
      ..openEditor()
      ..tell(s.versionRestored);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final session = widget.host.session;
    final all = session.data.versions;
    if (all.isEmpty) return _quiet(context, s.versionsEmpty);
    final angles = <Angle>{};
    final shown = [
      for (final version in all)
        if (!_byAngle ||
            (version.brief.json['angle'] != null &&
                angles.add(version.brief.angle)))
          version,
    ];
    final pins = all.where((v) => v.pinned).length;
    return _lines([
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: PickChip(
          text: s.oneEachAngle,
          selected: _byAngle,
          onPressed: () => setState(() => _byAngle = !_byAngle),
        ),
      ),
      for (final version in shown)
        _Row(
          children: [
            MenuRow(
              label: [
                if (version.number case final number?) s.versionNumber(number),
                version.made.word(s, version),
              ].join(' · '),
              icon: version.pinned ? TapishIcons.bookmark : null,
              detail: [
                '${f.day(version.madeAt.toLocal())}, ${f.time(version.madeAt.toLocal())}',
                if (version.brief.json['angle'] != null)
                  version.brief.angle.word(s),
                if (version.brief.length case final length?) length.word(s),
                s.wordCount(countWords(version.text)),
              ].join(' · '),
              onPressed: () => _view(version),
            ),
            if (version.number != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: version.pinned ? s.unpinWord : s.keepWord,
                  kind: ButtonKind.ghost,
                  onPressed: !version.pinned && pins >= 10
                      ? null
                      : () => session.pin(version, on: !version.pinned),
                ),
              ),
          ],
        ),
      _quiet(context, s.versionsKept),
    ]);
  }
}

class _VersionView extends StatefulWidget {
  const _VersionView({
    required this.version,
    required this.now,
    required this.same,
  });

  final DraftVersion version;
  final String now;
  final bool same;

  @override
  State<_VersionView> createState() => _VersionViewState();
}

class _VersionViewState extends State<_VersionView> {
  bool _compare = false;

  Widget _marked(
    BuildContext context,
    List<TextPart> parts, {
    required bool struck,
  }) {
    final c = context.colors;
    return Text.rich(
      TextSpan(
        children: [
          for (final part in parts)
            TextSpan(
              text: part.text,
              style: !part.changed
                  ? null
                  : TextStyle(
                      backgroundColor: c.selectedWash,
                      decoration: struck
                          ? TextDecoration.lineThrough
                          : TextDecoration.underline,
                    ),
            ),
        ],
      ),
      style: TapishType.body.copyWith(color: c.ink),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final version = widget.version;
    final compared = compareTexts(version.text, widget.now);
    return TapishDialog(
      title: [
        if (version.number case final number?) s.versionNumber(number),
        version.made.word(s, version),
      ].join(' · '),
      actions: [
        TapishButton(
          label: s.closeWord,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        if (!widget.same) ...[
          TapishButton(
            label: _compare ? s.viewText : s.compareNow,
            kind: ButtonKind.secondary,
            onPressed: () => setState(() => _compare = !_compare),
          ),
          TapishButton(
            label: s.restoreWord,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ],
      child: _compare
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s2,
              children: [
                Overline(s.thatVersion, color: c.ink),
                _marked(context, compared.$1, struck: true),
                Overline(s.textNow, color: c.ink),
                _marked(context, compared.$2, struck: false),
                _quiet(context, '${s.addedWords} ${s.removedWords}'),
              ],
            )
          : SelectableText(
              version.text,
              style: TapishType.body.copyWith(color: c.ink),
            ),
    );
  }
}
