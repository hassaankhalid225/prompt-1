import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/studio/data/studio.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/studio/domain/checklist.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/domain/fill_fields.dart';
import 'package:tapish/features/studio/domain/sample_drafter.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:uuid/uuid.dart';

/// The text field of the studio, with open flags and blanks marked.
class FlaggedText extends TextEditingController {
  List<(int, int)> flags = const [];

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) {
    final c = context.colors;
    final marks = [
      for (final (start, end) in Checklist.blanks(text)) (start, end, false),
      for (final (start, end) in flags) (start, end, true),
    ]..sort((a, b) => a.$1 - b.$1);
    if (marks.isEmpty) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    final parts = <TextSpan>[];
    var at = 0;
    for (final (start, end, flag) in marks) {
      if (start < at || end > text.length) continue;
      parts
        ..add(TextSpan(text: text.substring(at, start)))
        ..add(
          TextSpan(
            text: text.substring(start, end),
            style: flag
                ? TextStyle(
                    backgroundColor: c.crimsonWash,
                    decoration: TextDecoration.underline,
                    decorationColor: c.crimson,
                    decorationStyle: TextDecorationStyle.wavy,
                  )
                : TextStyle(
                    backgroundColor: c.selectedWash,
                    decoration: TextDecoration.underline,
                    decorationStyle: TextDecorationStyle.dashed,
                  ),
          ),
        );
      at = end;
    }
    parts.add(TextSpan(text: text.substring(at)));
    return TextSpan(style: style, children: parts);
  }
}

/// Why the draft cannot be copied now.
enum CopyBlock { empty, unchecked, flags }

/// Something that went wrong or stands in the way, with the reason of the
/// server where it gave one.
@immutable
class StudioProblem {
  const StudioProblem(this.reason, {this.left});

  static const failed = StudioProblem('failed');
  static const lost = StudioProblem('lost');

  final String reason;
  final int? left;
}

/// One visit to the studio of a lead: the text being typed, and what runs.
class StudioSession extends ChangeNotifier {
  StudioSession(this._data, this._actions) {
    _seen = {for (final v in _data.versions) v.id};
    _take();
    text.addListener(_typed);
  }

  StudioData _data;
  StudioActions _actions;
  final FlaggedText text = FlaggedText();
  final focus = FocusNode(debugLabel: 'draft');

  /// The paragraphs of the text in the field.
  List<DraftParagraph> _paragraphs = const [];
  String _last = '';
  bool _unsaved = false;
  bool _gone = false;
  late Set<String> _seen;
  Timer? _saving;
  Timer? _checking;
  Timer? _resting;

  StudioData get data => _data;

  /// What the AI does now. Null when nothing runs.
  AiStage? stage;

  /// The text so far, while a draft is written.
  List<String>? arriving;

  /// Nothing came for a long time.
  bool slow = false;
  StudioProblem? problem;
  bool checking = false;

  /// offline, paused or unavailable.
  String? checkProblem;

  /// A version that was kept because somebody else changed the draft too.
  DraftVersion? keptCopy;

  bool get running => stage != null;

  /// The draft with the text as it is in the field.
  Draft get draft {
    final now = Draft({
      ...?_data.draft?.fields,
      'paragraphs': [for (final p in _paragraphs) p.toJson()],
    });
    if (!simple || now.isEmpty) return now;
    if (_simpleFor != (now.text, _data)) {
      _simpleFor = (now.text, _data);
      _simpleClaims = simpleClaims(
        now,
        _data.facts,
        '${_data.lead.title} ${_data.lead.words} ${_data.lead.clientName ?? ''}',
      );
    }
    return Draft({
      ...now.fields,
      'claims': _simpleClaims,
      'checked_text': now.text,
    });
  }

  /// The server has no AI key, so the app looks for numbers and names itself.
  bool get simple => !_data.demo && (_data.ai?.sample ?? false);
  (String, StudioData)? _simpleFor;
  List<Map<String, Object?>> _simpleClaims = const [];

  Brief get brief {
    final stored = draft.brief;
    final length = stored.length ?? _data.usualLength;
    final tickedResult = _data.facts.any(
      (f) => f.kind == FactKind.result && stored.isTicked(f),
    );
    final angle = switch (stored.angle) {
      Angle.plan when length == DraftLength.short => Angle.problem,
      Angle.similar when !tickedResult => Angle.problem,
      final angle => angle,
    };
    return stored.copyWith({'length': length.name, 'angle': angle.name});
  }

  List<Claim> get openFlags => draft.openFlags(_data.facts);

  CopyBlock? get copyBlock {
    final now = draft;
    if (now.isEmpty) return CopyBlock.empty;
    if (now.aiUnchecked) return CopyBlock.unchecked;
    return openFlags.isEmpty ? null : CopyBlock.flags;
  }

  bool get canCheck =>
      _data.demo ||
      (_data.online &&
          _data.aiAllowed &&
          _data.ai != null &&
          !_data.ai!.sample &&
          _data.ai!.blocked == null);

  /// Takes over what came from the device's database.
  void update(StudioData data, StudioActions actions) {
    _data = data;
    _actions = actions;
    for (final version in data.versions) {
      if (_seen.add(version.id) && version.made == Made.kept) {
        keptCopy = version;
      }
    }
    if (!_unsaved && !running) _take();
    _mark();
    notifyListeners();
  }

  void _take() {
    _paragraphs = _data.draft?.paragraphs ?? const [];
    _show(joinParagraphs(_paragraphs));
  }

  void _show(String now, {int? cursor}) {
    if (now == text.text) return;
    _last = now;
    final at = cursor ?? text.selection.baseOffset;
    text.value = TextEditingValue(
      text: now,
      selection: at < 0
          ? const TextSelection.collapsed(offset: -1)
          : TextSelection.collapsed(offset: at.clamp(0, now.length)),
    );
    _mark();
  }

  void _mark() => text.flags = [
    for (final claim in openFlags) ?findWords(text.text, claim.words),
  ];

  void _typed() {
    if (text.text == _last) return;
    _last = text.text;
    _changed();
  }

  void _changed() {
    _unsaved = true;
    _paragraphs = splitText(text.text, _paragraphs, newId);
    _mark();
    _saving?.cancel();
    _saving = Timer(const Duration(milliseconds: 800), () => unawaited(save()));
    _checking?.cancel();
    _checking = Timer(
      const Duration(seconds: 2),
      () => unawaited(check(asked: false)),
    );
    _resting?.cancel();
    _resting = Timer(
      const Duration(seconds: 60),
      () => unawaited(keepVersion()),
    );
    notifyListeners();
  }

  static String newId() => const Uuid().v4().substring(0, 8);

  /// Stores what was typed.
  Future<void> save() async {
    _saving?.cancel();
    if (!_unsaved) return;
    _unsaved = false;
    await _actions.save({
      'paragraphs': [for (final p in _paragraphs) p.toJson()],
      'made': Made.person.name,
    });
  }

  /// Keeps the text as a version, unless the newest version is the same.
  Future<void> keepVersion() async {
    _resting?.cancel();
    await save();
    final now = draft;
    if (now.isEmpty || now.text == _data.versions.firstOrNull?.text) return;
    if (!_gone && running) return;
    await _actions.addVersion(Made.person, now.paragraphs, brief);
  }

  Future<void> saveBrief(Brief next) => _actions.save({
    'brief': next.json,
    if (_data.draft == null) 'paragraphs': const <Object?>[],
  });

  /// Checks the claims. It says why it did not when it was [asked] to.
  Future<void> check({bool asked = true}) async {
    _checking?.cancel();
    if (_gone || running || checking || simple) return;
    final now = draft;
    if (now.isEmpty || (!asked && now.isChecked)) return;
    if (!canCheck) {
      checkProblem = _data.online ? 'unavailable' : 'offline';
      return notifyListeners();
    }
    checking = true;
    checkProblem = null;
    notifyListeners();
    try {
      await save();
      checkProblem = switch (await _actions.check()) {
        AiRefused(reason: 'checks_used' || 'too_fast') => 'paused',
        AiRefused() || AiFailed() => 'unavailable',
        _ => null,
      };
    } on NoConnection {
      checkProblem = 'offline';
    } on SyncFailure {
      checkProblem = 'unavailable';
    }
    checking = false;
    if (!_gone) notifyListeners();
  }

  // The AI --------------------------------------------------------------------

  Future<void> write() => _run(() => _actions.write(brief));

  Future<void> change(AiChange change, {bool useDraft = false}) =>
      _run(() => _actions.change(change, useDraft: useDraft));

  Future<void> _run(Stream<AiEvent> Function() call) async {
    if (running) return;
    problem = null;
    arriving = null;
    slow = false;
    stage = _data.sample ? AiStage.sample : AiStage.reading;
    notifyListeners();
    final patience = Timer(const Duration(seconds: 20), () {
      slow = true;
      if (!_gone) notifyListeners();
    });
    try {
      await save();
      await for (final event in call()) {
        switch (event) {
          case AiProgress(:final stage):
            this.stage = stage;
          case AiText(:final paragraphs):
            patience.cancel();
            slow = false;
            arriving = paragraphs;
          case AiRefused(:final reason, :final left):
            problem = StudioProblem(reason, left: left);
          case AiFailed(:final reason):
            problem = StudioProblem(
              reason == 'refused' ? 'provider_refused' : 'failed',
            );
          case AiDone():
        }
        if (_gone) return;
        notifyListeners();
      }
    } on NoConnection {
      problem = arriving == null
          ? const StudioProblem('no_connection')
          : StudioProblem.lost;
    } on SyncFailure {
      problem = StudioProblem.failed;
    } finally {
      patience.cancel();
      stage = null;
      arriving = null;
      slow = false;
      if (!_gone) {
        if (!_unsaved) _take();
        _mark();
        notifyListeners();
      }
    }
  }

  Future<void> stop() async {
    try {
      await _actions.stop();
    } on SyncFailure {
      // The draft goes on; it ends by itself.
    }
  }

  void keepWaiting() {
    slow = false;
    notifyListeners();
  }

  void closeProblem() {
    problem = null;
    notifyListeners();
  }

  void showProblem(String reason) {
    problem = StudioProblem(reason);
    notifyListeners();
  }

  void closeKeptCopy() {
    keptCopy = null;
    notifyListeners();
  }

  // Changes by hand -----------------------------------------------------------

  /// Puts a whole new text in the place of the one there is, which stays as a
  /// version.
  Future<void> _replace(
    Made made,
    List<DraftParagraph> next, {
    Brief? brief,
    int? fromNumber,
  }) async {
    await keepVersion();
    _paragraphs = next;
    _show(joinParagraphs(next), cursor: 0);
    _unsaved = false;
    await _actions.save({
      'paragraphs': [for (final p in next) p.toJson()],
      'made': made.name,
      'brief': ?brief?.json,
    });
    await _actions.addVersion(
      made,
      next,
      brief ?? this.brief,
      fromNumber: fromNumber,
    );
    notifyListeners();
    _checking?.cancel();
    unawaited(check(asked: false));
  }

  Future<void> useTemplate(ReusableText template) => _replace(
    Made.template,
    splitText(Fields.fill(template.body, _data.fields), const [], newId),
    brief: brief.copyWith({'length': template.length.name}),
  );

  Future<void> useOpening(Angle angle, String opening) =>
      _replace(Made.opening, [
        DraftParagraph(id: newId(), text: opening, part: 'problem'),
        ..._paragraphs.skip(1),
      ], brief: brief.copyWith({'angle': angle.name}));

  Future<void> restore(DraftVersion version) => _replace(
    Made.restored,
    version.paragraphs,
    brief: version.brief.json.isEmpty ? null : version.brief,
    fromNumber: version.number,
  );

  /// Puts text at the cursor. False when it does not fit.
  bool insert(String body) {
    final piece = Fields.fill(body, _data.fields);
    final now = text.text;
    if (now.length + piece.length > Draft.longest) return false;
    final held = text.selection;
    final (start, end) = held.isValid
        ? (held.start, held.end)
        : (now.length, now.length);
    final before = now.substring(0, start);
    final glue = before.isEmpty || before.endsWith('\n')
        ? ''
        : held.isValid
        ? (before.endsWith(' ') ? '' : ' ')
        : '\n\n';
    _type(start, end, '$glue$piece');
    return true;
  }

  void _type(int start, int end, String piece) {
    final next = text.text.replaceRange(start, end, piece);
    text.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: start + piece.length),
    );
  }

  /// Takes the sentence of a claim out, and returns what puts it back.
  VoidCallback? removeSentence(Claim claim) {
    final place = findWords(text.text, claim.words);
    if (place == null) return null;
    final before = text.text;
    final (start, end) = sentenceAt(before, place.$1);
    final paragraphs = _paragraphs;
    final next = before
        .replaceRange(start, end, '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .replaceAll(RegExp(r' +(?=\n|$)'), '')
        .trim();
    text.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: start.clamp(0, next.length)),
    );
    return () {
      if (_gone) return;
      _paragraphs = paragraphs;
      _show(before, cursor: start);
      _changed();
    };
  }

  /// Puts the cursor on the words of a claim.
  void goTo(String words) {
    final place = findWords(text.text, words);
    if (place == null) return;
    select(place);
  }

  void select((int, int) place) {
    focus.requestFocus();
    text.selection = TextSelection(
      baseOffset: place.$1,
      extentOffset: place.$2,
    );
  }

  /// Goes to the next open flag, or to the one before, and returns it.
  Claim? nextFlag({bool back = false}) {
    final places = [
      for (final claim in openFlags)
        if (findWords(text.text, claim.words) case final place?) (place, claim),
    ]..sort((a, b) => a.$1.$1 - b.$1.$1);
    if (places.isEmpty) return null;
    final at = text.selection.isValid ? text.selection.start : -1;
    final next = back
        ? places.lastWhere((p) => p.$1.$1 < at, orElse: () => places.last)
        : places.firstWhere((p) => p.$1.$1 > at, orElse: () => places.first);
    select(next.$1);
    return next.$2;
  }

  /// The paragraph with the cursor in it.
  DraftParagraph? get paragraphAtCursor {
    if (!text.selection.isValid) return null;
    var end = -2;
    for (final paragraph in _paragraphs) {
      end += paragraph.text.length + 2;
      if (text.selection.start <= end) return paragraph;
    }
    return null;
  }

  DraftParagraph? paragraphOf(Claim claim) => _paragraphs
      .where((p) => findWords(p.text, claim.words) != null)
      .firstOrNull;

  Future<void> allow(Claim claim) async {
    final fact = _data.facts.where((f) => f.id == claim.fact).firstOrNull;
    if (fact != null) await saveBrief(brief.tick([fact], on: true));
  }

  /// Records what the person decided about a flag, or takes that back.
  Future<void> decide(Claim claim, String? decision, {String? name}) {
    final all = {...?_data.draft?.fields['decisions'] as Map<String, Object?>?}
      ..remove(claim.id);
    if (decision != null) {
      all[claim.id] = {
        'state': decision,
        'by': _data.accountId,
        'name': name,
        'at': DateTime.now().toUtc().toIso8601String(),
      };
    }
    return _actions.save({'decisions': all});
  }

  Future<void> addFact(
    FactKind kind,
    Map<String, Object?> fields,
    Claim claim,
  ) async {
    await _actions.addFact(kind, fields);
    await decide(claim, 'added', name: _data.fields['my.name']);
  }

  Future<void> setNoAi({required bool on}) => _actions.setNoAi(on: on);
  Future<void> pin(DraftVersion version, {required bool on}) =>
      _actions.pin(version.id, on: on);

  Future<void> markCopied() async {
    await keepVersion();
    await _actions.save({
      'copied_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// Records the submitting, and returns what takes it back.
  Future<Future<void> Function()> markSubmitted() async {
    final before = _data.lead.stage;
    await keepVersion();
    await _actions.addVersion(Made.submitted, draft.paragraphs, brief);
    final next = before.index < LeadStage.proposalSent.index
        ? LeadStage.proposalSent
        : before;
    await _actions.setSubmitted(stage: next, on: true);
    return () => _actions.setSubmitted(stage: before, on: false);
  }

  Future<void> report({
    required String reason,
    required String note,
    required bool withTexts,
  }) => _actions.report(
    reason: reason,
    note: note,
    version: _data.versions.firstOrNull?.number,
    texts: withTexts
        ? {
            'draft': text.text,
            'lead': '${_data.lead.title}\n${_data.lead.words}',
          }
        : null,
  );

  @override
  void dispose() {
    _gone = true;
    _saving?.cancel();
    _checking?.cancel();
    _resting?.cancel();
    // Not while the tree is being taken down.
    scheduleMicrotask(() => unawaited(keepVersion()));
    text.dispose();
    focus.dispose();
    super.dispose();
  }
}
