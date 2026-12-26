import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/scoring/presentation/score_words.dart';
import 'package:tapish/features/studio/data/studio.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/presentation/studio_session.dart';
import 'package:tapish/features/studio/presentation/studio_words.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Points that follow from what is known of the lead. No AI makes them.
List<String> suggestedPoints(Strings s, Formats f, StudioLead lead) {
  String cut(String text) =>
      text.characters.take(Brief.longestPoint).toString();
  return [
    for (final match in RegExp(r'[^.!?\n]{8,}\?').allMatches(lead.words))
      cut(s.pointAnswer(match[0]!.trim())),
    if (lead.deadline case final day?) s.pointDeadline(f.day(day)),
    if (lead.budget case final budget?)
      s.pointBudget(budgetWords(s, f, budget)),
  ].take(4).toList();
}

/// STUDIO-02.
class BriefPanel extends StatefulWidget {
  const BriefPanel({required this.session, super.key, this.onProfile});

  final StudioSession session;

  /// Null in the demo, which has no profile to open.
  final VoidCallback? onProfile;

  @override
  State<BriefPanel> createState() => _BriefPanelState();
}

class _BriefPanelState extends State<BriefPanel> {
  final _point = TextEditingController();
  final _search = TextEditingController();
  late final _limit = TextEditingController(
    text: widget.session.brief.limit?.toString() ?? '',
  );

  StudioSession get _session => widget.session;

  void _set(Map<String, Object?> changes) =>
      unawaited(_session.saveBrief(_session.brief.copyWith(changes)));

  @override
  void dispose() {
    _point.dispose();
    _search.dispose();
    _limit.dispose();
    super.dispose();
  }

  bool get _limitWrong {
    final typed = _limit.text.trim();
    final value = int.tryParse(typed);
    return typed.isNotEmpty && (value == null || value < 200 || value > 10000);
  }

  void _addPoint(String text) {
    final points = _session.brief.points;
    if (text.trim().isEmpty || points.length >= Brief.mostPoints) return;
    _set({
      'points': [...points, text.trim()],
    });
    _point.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final data = _session.data;
    final brief = _session.brief;
    final facts = [
      for (final fact in data.facts)
        if (fact.inDrafts) fact,
    ];
    final typed = _search.text.trim().toLowerCase();
    final leadWords = '${data.lead.title} ${data.lead.words}'.toLowerCase();
    final hasResult = facts.any(
      (fact) => fact.kind == FactKind.result && brief.isTicked(fact),
    );
    final points = brief.points;
    final suggestions = [
      for (final point in suggestedPoints(s, f, data.lead))
        if (!points.contains(point)) point,
    ];
    Widget label(String text) => Semantics(
      header: true,
      child: Text(text, style: TapishType.label.copyWith(color: c.ink)),
    );
    Widget quiet(String text) =>
        Text(text, style: TapishType.bodySm.copyWith(color: c.ink2));
    Widget group(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: children,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s5,
      children: [
        quiet(s.briefText),
        group([
          label(s.briefLength),
          for (final length in DraftLength.values)
            TapishCheck(
              kind: CheckKind.radio,
              label: s.lengthRange(length.word(s), length.least, length.most),
              value: brief.length == length,
              onChanged: (_) => _set({'length': length.name}),
            ),
          TapishField(
            label: s.briefLimit,
            help: s.briefLimitHelp,
            error: _limitWrong ? s.briefLimitWrong : null,
            controller: _limit,
            keyboard: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(5),
            ],
            onChanged: (_) {
              setState(() {});
              if (!_limitWrong) {
                _set({'limit': int.tryParse(_limit.text)});
              }
            },
          ),
        ]),
        group([
          label(s.briefAngle),
          for (final angle in Angle.values)
            if ((angle != Angle.similar || hasResult) &&
                (angle != Angle.plan || brief.length != DraftLength.short))
              TapishCheck(
                kind: CheckKind.radio,
                label: '${angle.word(s)}. ${angle.about(s)}',
                value: brief.angle == angle,
                onChanged: (_) => _set({'angle': angle.name}),
              ),
        ]),
        // The sample drafter has one tone.
        if (!data.sample)
          group([
            label(s.briefTone),
            if (data.hasSample)
              TapishCheck(
                kind: CheckKind.radio,
                label: s.toneLike(s.myStyle),
                value: brief.tone == null,
                onChanged: (_) => _set({'tone': null}),
              ),
            for (final tone in Tone.values)
              TapishCheck(
                kind: CheckKind.radio,
                label: toneWord(s, tone.name, hasSample: false),
                value: brief.tone == null
                    ? !data.hasSample && tone == Tone.direct
                    : brief.tone == tone.name,
                onChanged: (_) => _set({'tone': tone.name}),
              ),
            if (!data.hasSample) quiet(s.toneAddSample),
          ]),
        group([
          label(s.briefPoints),
          if (!data.lead.aiMayRead) quiet(s.boardNoAiText),
          for (final (i, point) in points.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: TapishSpace.s3),
                    child: Text(
                      point,
                      style: TapishType.body.copyWith(color: c.ink),
                    ),
                  ),
                ),
                if (i > 0)
                  TapishIconButton(
                    icon: TapishIcons.chevronUp,
                    label: s.moveUp(point),
                    onPressed: () => _set({
                      'points': [...points]
                        ..removeAt(i)
                        ..insert(i - 1, point),
                    }),
                  ),
                TapishIconButton(
                  icon: TapishIcons.close,
                  label: s.removeItem(point),
                  onPressed: () => _set({
                    'points': [...points]..removeAt(i),
                  }),
                ),
              ],
            ),
          if (points.length >= Brief.mostPoints)
            quiet(s.pointsFull)
          else ...[
            TapishField(
              label: s.addPoint,
              controller: _point,
              help: _point.text.length < 100
                  ? null
                  : s.counter(
                      f.integer(_point.text.length),
                      f.integer(Brief.longestPoint),
                    ),
              inputFormatters: [
                LengthLimitingTextInputFormatter(Brief.longestPoint),
              ],
              onChanged: (_) => setState(() {}),
              keepsFocus: true,
              onSubmitted: _addPoint,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.addPoint,
                kind: ButtonKind.secondary,
                icon: TapishIcons.plus,
                onPressed: _point.text.trim().isEmpty
                    ? null
                    : () => _addPoint(_point.text),
              ),
            ),
            if (suggestions.isNotEmpty) ...[
              quiet(s.suggestedPoints),
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  for (final point in suggestions)
                    PickChip(
                      text: point,
                      adds: true,
                      spoken: s.addItem(point),
                      onPressed: () => _addPoint(point),
                    ),
                ],
              ),
            ],
          ],
        ]),
        group([
          label(s.briefFacts),
          if (facts.isEmpty) ...[
            quiet(s.noFacts),
            if (widget.onProfile case final open?)
              TapishButton(
                label: s.openProfile,
                kind: ButtonKind.secondary,
                onPressed: open,
              ),
          ] else ...[
            if (facts.length > 12)
              TapishField(
                label: s.searchFacts,
                hint: s.searchFacts,
                showLabel: false,
                icon: TapishIcons.search,
                controller: _search,
                onChanged: (_) => setState(() {}),
              ),
            for (final (name, kinds) in [
              (s.yourSkills, [FactKind.skill]),
              (s.whatYouSell, [FactKind.service]),
              (s.pastResults, [FactKind.result]),
              (s.groupSampleWork, [FactKind.sampleWork]),
              (
                s.groupAbout,
                [FactKind.role, FactKind.experience, FactKind.client],
              ),
              (s.groupRates, [FactKind.hourlyRate, FactKind.minimumProject]),
            ])
              if ([
                    for (final fact in facts)
                      if (kinds.contains(fact.kind) &&
                          factLine(s, f, fact).toLowerCase().contains(typed))
                        fact,
                  ]
                  case final held when held.isNotEmpty)
                _facts(name, held, brief, leadWords),
          ],
        ]),
      ],
    );
  }

  Widget _facts(String name, List<Fact> facts, Brief brief, String leadWords) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final all = facts.every(brief.isTicked);
    void tick(List<Fact> facts, {required bool on}) =>
        unawaited(_session.saveBrief(brief.tick(facts, on: on)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Overline(name, color: context.colors.ink)),
            if (facts.length > 1)
              TapishButton(
                label: all ? s.untickAll : s.tickAll,
                kind: ButtonKind.ghost,
                onPressed: () => tick(facts, on: !all),
              ),
          ],
        ),
        for (final fact in facts)
          TapishCheck(
            label: [
              factLine(s, f, fact),
              if (fact.name.isNotEmpty &&
                  leadWords.contains(fact.name.toLowerCase()))
                s.matchesLead,
            ].join(' · '),
            value: brief.isTicked(fact),
            onChanged: (on) => tick([fact], on: on),
          ),
      ],
    );
  }
}
