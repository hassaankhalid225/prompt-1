import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/components/word_list.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/scoring/presentation/score_words.dart';
import 'package:tapish/features/settings/presentation/region_screen.dart'
    show regionOptions;
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SCORE-02: the rules that score leads.
class RulesScreen extends ConsumerWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final workspace = ref.watch(myWorkspaceProvider).value;
    return SettingsPage(
      title: s.scoringRules,
      text: s.rulesText,
      children: [
        if (workspace == null)
          ListSkeleton(label: s.startLoading)
        else
          _RulesForm(key: ValueKey(workspace.id), workspace: workspace),
      ],
    );
  }
}

class _RulesForm extends ConsumerStatefulWidget {
  const _RulesForm({required this.workspace, super.key});

  final MyWorkspace workspace;

  @override
  ConsumerState<_RulesForm> createState() => _RulesFormState();
}

class _RulesFormState extends ConsumerState<_RulesForm> {
  late ScoringRules _rules = _saved;
  final Set<int> _locked = {};
  final _fixed = TextEditingController();
  final _hourly = TextEditingController();
  final _notice = TextEditingController();
  final GlobalKey<WordListState> _preferred = GlobalKey();
  final GlobalKey<WordListState> _blocked = GlobalKey();
  late final Unsaved _unsaved = ref.read(unsavedProvider.notifier);
  bool _ready = false;
  bool _saving = false;
  bool _failed = false;
  bool _taken = false;
  bool _stuck = false;
  Future<List<Map<String, Object?>>>? _history;

  ScoringRules get _saved => widget.workspace.scoringRules;
  bool get _changed =>
      jsonEncode(_rules.toJson()) != jsonEncode(_saved.toJson());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _fill();
  }

  @override
  void didUpdateWidget(_RulesForm old) {
    super.didUpdateWidget(old);
    // Rules or rates that arrived from the server replace what is shown,
    // unless the person has begun to change something.
    final before = jsonEncode(old.workspace.scoringRules.toJson());
    if (jsonEncode(_rules.toJson()) == before) {
      _rules = _saved;
      _fill();
    } else {
      // The minimums belong to the profile, not to this form.
      _rules = _rules.copyWith(
        minimumFixed: () => _saved.minimumFixed,
        minimumHourly: () => _saved.minimumHourly,
      );
    }
  }

  @override
  void dispose() {
    _fixed.dispose();
    _hourly.dispose();
    _notice.dispose();
    super.dispose();
  }

  void _fill() {
    final f = Formats.of(context);
    String amount(int? minor) =>
        minor == null ? '' : f.editable(Money(minor, _rules.currency));
    _fixed.text = amount(_rules.targetFixed);
    _hourly.text = amount(_rules.targetHourly);
    _notice.text = '${_rules.shortestNotice}';
  }

  void _set(ScoringRules rules) {
    setState(() {
      _rules = rules;
      _failed = _stuck = false;
    });
    _unsaved.set(unsaved: _changed);
  }

  void _load(ScoringRules rules) {
    _rules = rules.copyWith(
      minimumFixed: () => _saved.minimumFixed,
      minimumHourly: () => _saved.minimumHourly,
    );
    _fill();
    _set(_rules);
  }

  String? _targetError(TextEditingController text, int? minimum) {
    final typed = text.text.trim();
    if (typed.isEmpty) return null;
    final wrong = amountError(
      Strings.of(context),
      Formats.of(context),
      typed,
      _rules.currency,
    );
    if (wrong != null) return wrong;
    final target = Formats.of(context).parseMoney(typed, _rules.currency);
    return minimum != null && target.minor <= minimum
        ? Strings.of(context).targetTooLow
        : null;
  }

  int? _amount(TextEditingController text) {
    try {
      return Formats.of(context)
          .parseMoney(text.text.trim(), _rules.currency)
          .minor;
    } on AmountProblem {
      return null;
    }
  }

  int? get _days {
    final days = int.tryParse(_notice.text.trim());
    return days != null && days >= 0 && days <= 60 ? days : null;
  }

  bool get _valid =>
      _targetError(_fixed, _rules.minimumFixed) == null &&
      _targetError(_hourly, _rules.minimumHourly) == null &&
      _days != null;

  Future<void> _save() async {
    if (_saving ||
        !(_preferred.currentState?.commit() ?? true) ||
        !(_blocked.currentState?.commit() ?? true) ||
        !_valid) {
      return;
    }
    final s = Strings.of(context);
    final change = ref.read(myWorkspaceProvider.notifier);
    setState(() {
      _saving = true;
      _failed = _taken = false;
    });
    try {
      await change.setRules(_rules);
      _unsaved.set(unsaved: false);
      if (!mounted) return;
      setState(() => _history = null);
      showTapishSnack(
        context,
        s.rulesSaved(ref.read(myLeadsProvider).value?.length ?? 0),
      );
    } on ValueRefused {
      // Someone saved this version first. Their rules become the saved ones,
      // and what is on the screen stays as it is.
      try {
        await change.takeRules();
        if (mounted) setState(() => _taken = true);
      } on SyncFailure {
        if (mounted) setState(() => _failed = true);
      }
    } on SyncFailure {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _move(ScorePart part, int value) {
    final weights = ScoringRules.move(
      _rules.weights,
      part.index,
      value,
      locked: _locked,
    );
    if (weights == null) return setState(() => _stuck = true);
    _set(_rules.copyWith(weights: weights));
  }

  Set<T> _with<T>(Set<T> all, T one, {required bool held}) => {
    for (final other in all)
      if (other != one) other,
    if (held) one,
  };

  Widget _weight(ScorePart part) {
    final s = Strings.of(context);
    final c = context.colors;
    final name = part.word(s);
    final value = _rules.weights[part.index];
    final locked = _locked.contains(part.index);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: TapishType.label.copyWith(color: c.ink),
                      ),
                    ),
                    Text(
                      '$value',
                      style: TapishType.numeralTable.copyWith(color: c.ink),
                    ),
                  ],
                ),
              ),
              SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: c.ink,
                  inactiveTrackColor: c.rule,
                  disabledActiveTrackColor: c.ink3,
                  disabledInactiveTrackColor: c.rule,
                  thumbColor: c.ink,
                  disabledThumbColor: c.ink3,
                  overlayColor: c.ink.withValues(alpha: .12),
                  activeTickMarkColor: Colors.transparent,
                  inactiveTickMarkColor: Colors.transparent,
                  disabledActiveTickMarkColor: Colors.transparent,
                  disabledInactiveTickMarkColor: Colors.transparent,
                  trackHeight: TapishStroke.ledger,
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 20,
                  ),
                ),
                child: Slider(
                  value: value.toDouble(),
                  max: 100,
                  divisions: 100,
                  semanticFormatterCallback: (value) =>
                      s.weightSpoken(name, value.round()),
                  onChanged: locked
                      ? null
                      : (value) => _move(part, value.round()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: TapishSpace.s2),
        PickChip(
          text: s.keepWord,
          selected: locked,
          spoken: locked ? s.unlockWeight(name) : s.lockWeight(name),
          onPressed: () => setState(() {
            _stuck = false;
            if (!_locked.remove(part.index)) _locked.add(part.index);
          }),
        ),
      ],
    );
  }

  Widget _numbers(Strings s, Formats f) {
    String? words(int? minor) =>
        minor == null ? null : f.money(Money(minor, _rules.currency));
    String help({required bool hourly}) {
      final usual = _rules
          .copyWith(targetFixed: () => null, targetHourly: () => null)
          .target(hourly: hourly);
      return usual == null ? s.targetNoMinimum : s.targetHelp(words(usual)!);
    }

    Widget target(
      String label,
      TextEditingController text, {
      required bool hourly,
    }) => TapishField(
      label: label,
      controller: text,
      keyboard: const TextInputType.numberWithOptions(decimal: true),
      help: help(hourly: hourly),
      error: _targetError(text, _rules.minimum(hourly: hourly)),
      trailing: Padding(
        padding: const EdgeInsetsDirectional.only(end: TapishSpace.s3),
        child: Text(_rules.currency),
      ),
      inputFormatters: [LengthLimitingTextInputFormatter(20)],
      onChanged: (_) => _set(
        hourly
            ? _rules.copyWith(targetHourly: () => _amount(text))
            : _rules.copyWith(targetFixed: () => _amount(text)),
      ),
    );
    return SettingsSection(
      title: s.numbersTitle,
      text: s.numbersText(
        words(_rules.minimumFixed) ?? s.notSet,
        words(_rules.minimumHourly) ?? s.notSet,
      ),
      children: [
        _to(s.changeRates, Routes.profilePart('rates')),
        target(s.targetFixedField, _fixed, hourly: false),
        target(s.targetHourlyField, _hourly, hourly: true),
        TapishField(
          label: s.noticeField,
          controller: _notice,
          keyboard: TextInputType.number,
          error: _days == null ? s.noticeWrong : null,
          inputFormatters: [LengthLimitingTextInputFormatter(3)],
          onChanged: (_) => _set(_rules.copyWith(shortestNotice: _days ?? 3)),
        ),
      ],
    );
  }

  Widget _to(String label, String path) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TapishButton(
      label: label,
      kind: ButtonKind.secondary,
      onPressed: () => context.go(path),
    ),
  );

  Future<void> _addCountry() async {
    final s = Strings.of(context);
    final code = await showTapishDialog<String>(
      context,
      (_) => ChoiceDialog<String>(
        title: s.addCountry,
        options: regionOptions(),
        searchLabel: s.searchRegions,
        nothing: s.noRegion,
      ),
    );
    if (code == null || !mounted || _rules.countries.contains(code)) return;
    _set(
      _rules.copyWith(
        countries: [..._rules.countries, code],
        dealBreakers: {..._rules.dealBreakers, DealBreaker.country},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final online = ref.watch(onlineProvider).value ?? true;
    final skills = ref.watch(scoreBasisProvider).skills;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: s.weightsTitle,
          text: s.weightsText,
          children: [
            for (final part in ScorePart.values) _weight(part),
            if (_stuck)
              Semantics(
                liveRegion: true,
                child: Text(
                  s.allLocked,
                  style: TapishType.bodySm.copyWith(color: c.crimson),
                ),
              ),
          ],
        ),
        _numbers(s, f),
        SettingsSection(
          title: s.partSkills,
          text: s.yourSkillsAre(skills.isEmpty ? s.noneYet : skills.join(', ')),
          children: [_to(s.changeSkills, Routes.profilePart('about'))],
        ),
        SettingsSection(
          title: s.keywordsTitle,
          children: [
            WordList(
              key: _preferred,
              title: s.preferredTitle,
              addLabel: s.addKeyword,
              words: _rules.preferred,
              onChanged: (words) => _set(_rules.copyWith(preferred: words)),
            ),
            WordList(
              key: _blocked,
              title: s.blockedTitle,
              addLabel: s.addKeyword,
              words: _rules.blocked,
              onChanged: (words) => _set(_rules.copyWith(blocked: words)),
            ),
          ],
        ),
        SettingsSection(
          title: s.flagsTitle,
          text: s.flagsText,
          children: [
            for (final flag in RedFlag.values)
              TapishCheck(
                label: s.flagChoice(flag.word(s), flag.points),
                value: !_rules.flagsOff.contains(flag),
                kind: CheckKind.toggle,
                onChanged: (on) => _set(
                  _rules.copyWith(
                    flagsOff: _with(_rules.flagsOff, flag, held: !on),
                  ),
                ),
              ),
          ],
        ),
        SettingsSection(
          title: s.breakersTitle,
          text: s.breakersText,
          children: [
            for (final breaker in DealBreaker.values)
              TapishCheck(
                label: breaker.word(s),
                value: _rules.dealBreakers.contains(breaker),
                kind: CheckKind.toggle,
                onChanged: (on) => _set(
                  _rules.copyWith(
                    dealBreakers: _with(_rules.dealBreakers, breaker, held: on),
                  ),
                ),
              ),
            Text(
              s.countriesTitle,
              style: TapishType.label.copyWith(color: c.ink),
            ),
            if (_rules.countries.isNotEmpty)
              Wrap(
                spacing: TapishSpace.s2,
                children: [
                  for (final code in _rules.countries)
                    PickChip(
                      text: regions[code]?.$1 ?? code,
                      removes: true,
                      spoken: s.removeItem(regions[code]?.$1 ?? code),
                      onPressed: () => _set(
                        _rules.copyWith(
                          countries: [
                            for (final other in _rules.countries)
                              if (other != code) other,
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.addCountry,
                icon: TapishIcons.plus,
                kind: ButtonKind.secondary,
                onPressed: _addCountry,
              ),
            ),
          ],
        ),
        _Preview(before: _saved, after: _rules, skills: skills),
        if (!online)
          Padding(
            padding: const EdgeInsets.only(bottom: TapishSpace.s4),
            child: TapishBanner(
              kind: BannerKind.offline,
              title: s.offlineNow,
              text: s.rulesOffline,
            ),
          ),
        if (_taken || _failed)
          Padding(
            padding: const EdgeInsets.only(bottom: TapishSpace.s4),
            child: TapishBanner(
              kind: _taken ? BannerKind.warning : BannerKind.error,
              title: _taken ? s.rulesTaken : s.notSaved,
            ),
          ),
        if (_changed)
          Padding(
            padding: const EdgeInsets.only(bottom: TapishSpace.s2),
            child: Text(
              s.unsavedChanges,
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
          ),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            TapishButton(
              label: s.saveRules,
              large: true,
              loading: _saving,
              loadingLabel: s.working,
              onPressed: online && _valid ? _save : null,
            ),
            if (_changed)
              TapishButton(
                label: s.discard,
                kind: ButtonKind.secondary,
                large: true,
                onPressed: () => _load(_saved),
              ),
            TapishButton(
              label: s.resetRules,
              kind: ButtonKind.ghost,
              large: true,
              onPressed: () => _load(
                _rules.copyWith(
                  weights: ScoringRules.usualWeights,
                  flagsOff: const {},
                  dealBreakers: ScoringRules.usualDealBreakers,
                ),
              ),
            ),
          ],
        ),
        if (widget.workspace.rulesVersion > 0 && online) ...[
          const SizedBox(height: TapishSpace.s6),
          if (_history == null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.showVersions,
                kind: ButtonKind.ghost,
                onPressed: () {
                  final history = ref
                      .read(myWorkspaceProvider.notifier)
                      .rulesHistory();
                  setState(() {
                    _history = history;
                  });
                },
              ),
            )
          else
            _versions(s, f),
        ],
      ],
    );
  }

  Widget _versions(Strings s, Formats f) => FutureBuilder(
    future: _history,
    builder: (context, found) => SettingsSection(
      title: s.rulesHistory,
      children: [
        if (found.hasError)
          Text(s.couldNotLoad, style: TapishType.body)
        else if (!found.hasData)
          ListSkeleton(label: s.startLoading)
        else
          for (final row in found.requireData)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  s.rulesVersion(row['version']! as int, switch (DateTime.parse(
                    row['created_at']! as String,
                  ).toLocal()) {
                    final at => '${f.day(at)}, ${f.time(at)}',
                  }),
                  style: TapishType.body.copyWith(color: context.colors.ink),
                ),
                TapishButton(
                  label: s.useVersion,
                  kind: ButtonKind.secondary,
                  onPressed: () => _load(
                    ScoringRules.fromJson({
                      ...row['rules']! as Map<String, Object?>,
                      'currency': _rules.currency,
                    }),
                  ),
                ),
              ],
            ),
      ],
    ),
  );
}

/// What the edited rules would do to the newest leads.
class _Preview extends ConsumerWidget {
  const _Preview({
    required this.before,
    required this.after,
    required this.skills,
  });

  final ScoringRules before;
  final ScoringRules after;
  final List<String> skills;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final leads = (ref.watch(myLeadsProvider).value ?? const <MyLead>[]).take(
      20,
    );
    if (leads.isEmpty) {
      return SettingsSection(
        title: s.previewTitle,
        text: s.previewEmpty,
        children: const [],
      );
    }
    final now = DateTime.now();
    final rows = [
      for (final lead in leads)
        (
          lead.title,
          ScoreBasis(before, skills).score(lead, now: now).score,
          ScoreBasis(after, skills).score(lead, now: now).score,
        ),
    ];
    int bands((String, int, int) row) =>
        HeatBand.of(row.$3).index - HeatBand.of(row.$2).index;
    final up = rows.where((row) => bands(row) > 0).length;
    final down = rows.where((row) => bands(row) < 0).length;
    return SettingsSection(
      title: s.previewTitle,
      text: s.previewText(rows.length, up, down, rows.length - up - down),
      children: [
        for (final (title, was, will) in rows)
          Container(
            padding: const EdgeInsets.only(bottom: TapishSpace.s2),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.rule)),
            ),
            child: MergeSemantics(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: TapishSpace.s4,
                children: [
                  Text(title, style: TapishType.body.copyWith(color: c.ink)),
                  Semantics(
                    label: s.previewRow(was, will),
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: TapishSpace.s2,
                      children: [
                        ScoreMark(was, size: ScoreSize.table),
                        TapishIcon(TapishIcons.arrowEnd, color: c.ink3),
                        ScoreMark(will, size: ScoreSize.table),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
