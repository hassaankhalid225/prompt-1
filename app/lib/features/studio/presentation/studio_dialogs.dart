import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/web_address.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/studio/domain/checklist.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/presentation/studio_session.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// STUDIO-07. Returns what to change.
class AskForChanges extends StatefulWidget {
  const AskForChanges({super.key});

  @override
  State<AskForChanges> createState() => _AskForChangesState();
}

class _AskForChangesState extends State<AskForChanges> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final typed = _text.text.trim();
    return TapishDialog(
      title: s.askChanges,
      text: s.changesAll,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.changeIt,
          onPressed: typed.isEmpty ? null : () => Navigator.pop(context, typed),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          TapishField(
            label: s.whatToChange,
            hint: s.sayWhatToChange,
            controller: _text,
            lines: 3,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
            onChanged: (_) => setState(() {}),
          ),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              for (final word in [
                s.askShorter,
                s.askWarmer,
                s.askFormal,
                s.askSimpler,
                s.askFirstLine,
              ])
                PickChip(
                  text: word,
                  onPressed: () => setState(() => _text.text = word),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// STUDIO-08.
class AddToProfile extends StatefulWidget {
  const AddToProfile({
    required this.session,
    required this.claim,
    required this.currency,
    super.key,
  });

  final StudioSession session;
  final Claim claim;
  final String currency;

  @override
  State<AddToProfile> createState() => _AddToProfileState();
}

class _AddToProfileState extends State<AddToProfile> {
  late FactKind _kind = switch (widget.claim.kind) {
    ClaimKind.skill || ClaimKind.qualification => FactKind.skill,
    ClaimKind.rate => FactKind.hourlyRate,
    _ => FactKind.result,
  };
  late final _text = TextEditingController(text: _start);
  final _link = TextEditingController();
  bool _true = false;
  bool _busy = false;
  String? _error;

  String get _sentence {
    final all = widget.session.text.text;
    final place = findWords(all, widget.claim.words);
    if (place == null) return widget.claim.words;
    final (start, end) = sentenceAt(all, place.$1);
    return all.substring(start, end).trim();
  }

  String get _start => switch (_kind) {
    FactKind.result => _sentence,
    _ => widget.claim.words,
  };

  int get _longest => _kind == FactKind.result ? 300 : _kind.longest;

  @override
  void dispose() {
    _text.dispose();
    _link.dispose();
    super.dispose();
  }

  Map<String, Object?>? _fields(Strings s, Formats f) {
    final text = _text.text.trim();
    final link = _link.text.trim();
    switch (_kind) {
      case FactKind.hourlyRate:
        try {
          final amount = f.parseMoney(text, widget.currency);
          return {'minor': amount.minor, 'currency': amount.currency};
        } on AmountProblem {
          _error = s.rateAsNumber;
          return null;
        }
      case FactKind.result:
        return {
          'title': _cut(text),
          'text': text,
          if (link.isNotEmpty) 'url': link,
        };
      case FactKind.sampleWork:
        return {'title': _cut(text), 'url': link};
      // ignore: no_default_cases, every other kind has one name
      default:
        return {'name': text};
    }
  }

  /// The first 80 characters, cut at a word.
  static String _cut(String text) {
    if (text.length <= 80) return text;
    final start = text.substring(0, 80);
    final space = start.lastIndexOf(' ');
    return space > 20 ? start.substring(0, space) : start;
  }

  Future<void> _add() async {
    final s = Strings.of(context);
    final link = _link.text.trim();
    if (link.isNotEmpty && !WebAddress.isValid(link)) {
      return setState(() => _error = s.linkInvalid);
    }
    final fields = _fields(s, Formats.of(context));
    if (fields == null) return setState(() {});
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.session.addFact(_kind, fields, widget.claim);
      if (mounted) Navigator.pop(context, true);
    } on SyncFailure {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = s.factNotSaved;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final needsLink = _kind == FactKind.sampleWork;
    final ready =
        _true &&
        _text.text.trim().isNotEmpty &&
        (!needsLink || _link.text.trim().isNotEmpty);
    return TapishDialog(
      title: s.addToProfile,
      text: s.addToProfileText,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.addToProfileDo,
          loading: _busy,
          loadingLabel: s.savingWord,
          onPressed: ready && !_busy ? _add : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          ChoiceField<FactKind>(
            label: s.addAs,
            value: _kind,
            options: {
              FactKind.skill: s.claimSkill,
              FactKind.service: s.groupService,
              FactKind.result: s.groupResult,
              FactKind.sampleWork: s.groupSampleWork,
              FactKind.hourlyRate: s.claimRate,
            },
            onPicked: (kind) => setState(() {
              _kind = kind;
              _text.text = _start.characters.take(_longest).toString();
            }),
          ),
          TapishField(
            label: s.whatIsTrue,
            controller: _text,
            lines: _kind == FactKind.result ? 3 : 1,
            error: _error,
            inputFormatters: [LengthLimitingTextInputFormatter(_longest)],
            onChanged: (_) => setState(() => _error = null),
          ),
          if (_kind == FactKind.result || needsLink)
            TapishField(
              label: needsLink ? s.linkField : s.linkOptional,
              controller: _link,
              keyboard: TextInputType.url,
              onChanged: (_) => setState(() => _error = null),
            ),
          TapishCheck(
            label: s.thisIsTrue,
            value: _true,
            onChanged: (on) => setState(() => _true = on),
          ),
        ],
      ),
    );
  }
}

/// STUDIO-09: what to look at before the text leaves the app. Returns true to
/// copy it anyway, false to be shown the first blank.
class BeforeCopy extends StatelessWidget {
  const BeforeCopy({
    required this.session,
    required this.warnings,
    required this.blanks,
    super.key,
  });

  final StudioSession session;
  final List<String> warnings;
  final bool blanks;

  /// The warnings for the text as it is now.
  static List<String> of(Strings s, Formats f, StudioSession session) {
    final draft = session.draft;
    final text = draft.text;
    final blanks = Checklist.blanks(text);
    final limit = session.brief.limit;
    return [
      if (!draft.isChecked && !session.data.demo && !session.data.sample)
        s.notCheckedOwn,
      if (blanks.isNotEmpty)
        s.blanksLeft(
          blanks.length,
          text.substring(blanks.first.$1, blanks.first.$2),
        ),
      if (limit != null && text.length > limit)
        s.overLimit(f.integer(text.length), f.integer(limit)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final market = session.data.lead.marketplace;
    return TapishDialog(
      title: s.beforeCopy,
      actions: [
        if (blanks)
          TapishButton(
            label: s.showMe,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
        TapishButton(
          label: s.goBack,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.copyAnyway,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          for (final warning in warnings)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TapishSpace.s2,
              children: [
                TapishIcon(TapishIcons.warning, color: c.ink2),
                Expanded(
                  child: Text(
                    warning,
                    style: TapishType.body.copyWith(color: c.ink),
                  ),
                ),
              ],
            ),
          if (market != null)
            Text(
              '${s.neverSubmits(market)} ${s.checkAiAllowed}',
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
        ],
      ),
    );
  }
}

enum SubmitAnswer { yes, notYet, again }

/// LEAD-10.
class DidYouSubmit extends StatelessWidget {
  const DidYouSubmit({
    required this.title,
    required this.marketplace,
    super.key,
  });

  final String title;
  final String marketplace;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    void answer(SubmitAnswer answer) => Navigator.pop(context, answer);
    return TapishDialog(
      title: s.didYouSubmit(marketplace),
      text: '$title\n${s.onlyCopied}',
      actions: [
        TapishButton(
          label: s.copyAgain,
          kind: ButtonKind.ghost,
          onPressed: () => answer(SubmitAnswer.again),
        ),
        TapishButton(
          label: s.notYet,
          kind: ButtonKind.secondary,
          onPressed: () => answer(SubmitAnswer.notYet),
        ),
        TapishButton(
          label: s.yesSubmitted,
          onPressed: () => answer(SubmitAnswer.yes),
        ),
      ],
    );
  }
}

/// STUDIO-11.
class ReportDraft extends StatefulWidget {
  const ReportDraft({required this.session, super.key});

  final StudioSession session;

  @override
  State<ReportDraft> createState() => _ReportDraftState();
}

class _ReportDraftState extends State<ReportDraft> {
  final _note = TextEditingController();
  String _reason = 'untrue';
  bool _texts = false;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.session.report(
        reason: _reason,
        note: _note.text.trim(),
        withTexts: _texts,
      );
      if (mounted) Navigator.pop(context, true);
    } on SyncFailure {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.reportDraft,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.sendReport,
          loading: _busy,
          loadingLabel: s.sendingWord,
          onPressed: _busy ? null : _send,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          for (final (reason, words) in [
            ('untrue', s.reportUntrue),
            ('unsafe', s.reportUnsafe),
            ('followedLead', s.reportFollowed),
            ('other', s.reportOther),
          ])
            TapishCheck(
              kind: CheckKind.radio,
              label: words,
              value: _reason == reason,
              onChanged: (_) => setState(() => _reason = reason),
            ),
          TapishField(
            label: s.reportNote,
            controller: _note,
            lines: 3,
            error: _failed ? s.notSaved : null,
            inputFormatters: [LengthLimitingTextInputFormatter(1000)],
          ),
          TapishCheck(
            label: s.reportTexts,
            value: _texts,
            onChanged: (on) => setState(() => _texts = on),
          ),
        ],
      ),
    );
  }
}
