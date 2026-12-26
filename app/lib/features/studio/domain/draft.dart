import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

enum DraftLength {
  short(60, 120),
  standard(150, 250),
  detailed(300, 500);

  const DraftLength(this.least, this.most);

  /// In words.
  final int least;
  final int most;
}

/// The main argument a draft leads with.
enum Angle { problem, similar, question, plan }

/// The tones that need no writing sample.
enum Tone { direct, warm, formal }

/// How a text was made. The names are the ones of the database.
enum Made {
  ai,
  aiForYou,
  aiChange,
  person,
  template,
  opening,
  rewritten,
  restored,
  stopped,
  sample,
  kept,
  submitted;

  static Made of(Object? name) => values.asNameMap()[name] ?? Made.person;

  /// The openings for other angles belong to such a text.
  bool get byAi =>
      const {ai, aiForYou, aiChange, rewritten, stopped}.contains(this);
}

@immutable
class DraftParagraph {
  const DraftParagraph({
    required this.id,
    required this.text,
    this.part = 'other',
    this.ai = false,
    this.checked = false,
  });

  factory DraftParagraph.fromJson(Map<String, Object?> json) => DraftParagraph(
    id: json['id']! as String,
    part: json['part'] as String? ?? 'other',
    text: json['text']! as String,
    ai: json['ai'] as bool? ?? false,
    checked: json['checked'] as bool? ?? false,
  );

  final String id;
  final String part;
  final String text;

  /// The AI wrote it.
  final bool ai;

  /// A claims check has run on it since it arrived.
  final bool checked;

  DraftParagraph withText(String text) =>
      DraftParagraph(id: id, part: part, text: text, ai: ai, checked: checked);

  Map<String, Object?> toJson() => {
    'id': id,
    'part': part,
    'text': text,
    'ai': ai,
    'checked': checked,
  };
}

/// The choices that shape the next AI draft (STUDIO-02).
@immutable
class Brief {
  const Brief(this.json);

  /// As it is stored. A choice that was never made is not in it.
  final Map<String, Object?> json;

  static const mostPoints = 6;
  static const longestPoint = 140;

  DraftLength? get length => DraftLength.values.asNameMap()[json['length']];
  int? get limit => json['limit'] as int?;
  Angle get angle => Angle.values.asNameMap()[json['angle']] ?? Angle.problem;

  /// The id of a writing sample or the name of a [Tone].
  String? get tone => json['tone'] as String?;
  List<String> get points => _words('points');

  /// Facts that were ticked or unticked against how they start.
  List<String> get ticked => _words('ticked');
  List<String> get unticked => _words('unticked');

  List<String> _words(String key) =>
      (json[key] as List<Object?>? ?? const []).cast<String>();

  Brief copyWith(Map<String, Object?> changes) =>
      Brief({...json, ...changes}..removeWhere((_, value) => value == null));

  bool isTicked(Fact fact) =>
      ticked.contains(fact.id) ||
      (!unticked.contains(fact.id) && fact.startsTicked);

  Brief tick(Iterable<Fact> facts, {required bool on}) {
    final ids = {for (final fact in facts) fact.id};
    return copyWith({
      'ticked': [
        ...ticked.where((id) => !ids.contains(id)),
        if (on)
          for (final fact in facts)
            if (!fact.startsTicked) fact.id,
      ],
      'unticked': [
        ...unticked.where((id) => !ids.contains(id)),
        if (!on)
          for (final fact in facts)
            if (fact.startsTicked) fact.id,
      ],
    });
  }

  @override
  bool operator ==(Object other) =>
      other is Brief && mapEquals(_flat, other._flat);

  @override
  int get hashCode => Object.hashAll(_flat.entries.map((e) => '$e'));

  Map<String, String> get _flat => {
    for (final MapEntry(:key, :value) in json.entries)
      if (value != null && !(value is List && value.isEmpty)) key: '$value',
  };
}

extension FactInDrafts on Fact {
  /// A result as a sentence can carry it: without its year and its link.
  String get told =>
      [
            '${fields['title'] ?? ''}',
            '${fields['text'] ?? ''}',
            numbers.map((n) => '${n.$1}: ${n.$2}').join('; '),
          ]
          .map(
            (part) => part
                .replaceAll(RegExp(r'\n+'), ' ')
                .replaceAll(RegExp(r'\.+$'), ''),
          )
          .where((part) => part.isNotEmpty)
          .join('. ');

  static const Set<FactKind> _rates = {
    FactKind.hourlyRate,
    FactKind.minimumProject,
  };

  /// Whether a draft may use it at all.
  bool get inDrafts => kind != FactKind.capacity && !isEmptyForDrafts;

  bool get isEmptyForDrafts =>
      kind == FactKind.client && fields['permission'] == 'none';

  bool get startsTicked => !_rates.contains(kind);
}

enum ClaimKind {
  skill,
  experience,
  client,
  result,
  number,
  qualification,
  rate;

  static ClaimKind of(Object? name) =>
      values.asNameMap()[name] ?? ClaimKind.skill;
}

enum ClaimState { traced, notInProfile, notTicked, instruction }

/// Something the draft says about its writer.
@immutable
class Claim {
  const Claim({
    required this.id,
    required this.words,
    required this.kind,
    required this.state,
    this.fact,
  });

  factory Claim.fromJson(Map<String, Object?> json) => Claim(
    id: json['id']! as String,
    words: json['words']! as String,
    kind: ClaimKind.of(json['kind']),
    state:
        ClaimState.values.asNameMap()[json['state']] ?? ClaimState.notInProfile,
    fact: json['fact'] as String?,
  );

  final String id;
  final String words;
  final ClaimKind kind;
  final ClaimState state;

  /// The id of the fact that supports it.
  final String? fact;
}

/// What a person decided about a flag.
@immutable
class Decision {
  const Decision(this.state, this.name);

  final String state;
  final String? name;
}

@immutable
class Draft {
  const Draft(this.fields, {this.waiting = false});

  factory Draft.of(LocalRecord record) =>
      Draft(record.fields, waiting: record.waiting);

  final Map<String, Object?> fields;
  final bool waiting;

  static const longest = 10000;

  List<DraftParagraph> get paragraphs => paragraphsOf(fields['paragraphs']);
  String get text => joinParagraphs(paragraphs);
  bool get isEmpty => text.trim().isEmpty;
  Brief get brief =>
      Brief(fields['brief'] as Map<String, Object?>? ?? const {});

  /// The brief that the last AI draft was written from.
  Brief? get briefUsed => switch (fields['brief_used']) {
    final Map<String, Object?> json => Brief(json),
    _ => null,
  };
  Made get made => Made.of(fields['made']);
  Map<Angle, String> get openings => {
    for (final MapEntry(:key, :value)
        in (fields['openings'] as Map<String, Object?>? ?? const {}).entries)
      ?Angle.values.asNameMap()[key]: value! as String,
  };
  List<Claim> get claims => [
    for (final claim in fields['claims'] as List<Object?>? ?? const [])
      Claim.fromJson(claim! as Map<String, Object?>),
  ];
  Map<String, Decision> get decisions => {
    for (final MapEntry(:key, :value)
        in (fields['decisions'] as Map<String, Object?>? ?? const {}).entries)
      if (value case {'state': final String state})
        key: Decision(state, value['name'] as String?),
  };

  String? get checkedText => fields['checked_text'] as String?;
  String? get checkFailed => fields['check_failed'] as String?;
  List<String> get instructions =>
      (fields['instructions'] as List<Object?>? ?? const []).cast<String>();
  bool get leadWasCut => fields['lead_was_cut'] as bool? ?? false;
  int get changesLeft => fields['changes_left'] as int? ?? 0;
  bool get submitted => fields['submitted_at'] != null;

  /// The server is writing for this lead now. A sign that is older than the
  /// longest a draft can take was left behind.
  bool isWriting(DateTime now) => switch (fields['writing_since']) {
    final String since when fields['writing'] != null =>
      now.difference(DateTime.parse(since)) < const Duration(minutes: 3),
    _ => false,
  };

  /// Whether the claims belong to the text as it is.
  bool get isChecked => checkedText != null && checkedText == text;

  /// Text of the AI that has never been through the check cannot be used.
  bool get aiUnchecked => paragraphs.any((p) => p.ai && !p.checked);

  /// The claims that are still in the text.
  List<Claim> get presentClaims {
    final now = _plain(text);
    return [
      for (final claim in claims)
        if (now.contains(_plain(claim.words))) claim,
    ];
  }

  ClaimState stateOf(Claim claim, List<Fact> facts) {
    if (claim.state != ClaimState.notTicked) return claim.state;
    final fact = facts.where((f) => f.id == claim.fact).firstOrNull;
    return fact != null && brief.isTicked(fact)
        ? ClaimState.traced
        : ClaimState.notTicked;
  }

  /// The claims that need a decision before the text can be used.
  List<Claim> openFlags(List<Fact> facts) => [
    for (final claim in presentClaims)
      if (stateOf(claim, facts) != ClaimState.traced &&
          !decisions.containsKey(claim.id))
        claim,
  ];
}

String _plain(String text) =>
    text.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();

List<DraftParagraph> paragraphsOf(Object? json) => [
  for (final p in json as List<Object?>? ?? const [])
    DraftParagraph.fromJson(p! as Map<String, Object?>),
];

String joinParagraphs(Iterable<DraftParagraph> paragraphs) =>
    paragraphs.map((p) => p.text).join('\n\n');

int countWords(String text) => RegExp(r'\S+').allMatches(text).length;

/// Turns the text of the editor back into paragraphs. A paragraph that was
/// not touched, or only edited, keeps its id and so what is known about it.
List<DraftParagraph> splitText(
  String text,
  List<DraftParagraph> before,
  String Function() newId,
) {
  if (text.trim().isEmpty) return const [];
  final texts = text.split('\n\n');
  var start = 0;
  while (start < texts.length &&
      start < before.length &&
      texts[start] == before[start].text) {
    start++;
  }
  var end = 0;
  while (end < texts.length - start &&
      end < before.length - start &&
      texts[texts.length - 1 - end] == before[before.length - 1 - end].text) {
    end++;
  }
  final changed = before.sublist(start, before.length - end);
  final middle = texts.sublist(start, texts.length - end);
  final used = <int>{};
  final result = [...before.take(start)];
  for (final piece in middle) {
    // The one whose words it shares the most.
    final words = _plain(piece).split(' ').toSet();
    int? best;
    var most = 0.0;
    for (final (i, old) in changed.indexed) {
      if (used.contains(i)) continue;
      final held = _plain(old.text).split(' ').toSet();
      final shared =
          words.intersection(held).length /
          (words.length < held.length ? words.length : held.length);
      if (shared > most) (best, most) = (i, shared);
    }
    if (best != null && most >= 0.4) {
      used.add(best);
      result.add(changed[best].withText(piece));
      continue;
    }
    result.add(DraftParagraph(id: newId(), text: piece));
  }
  return [...result, ...before.skip(before.length - end)];
}

/// The sentence around a place in the text, with the space after it.
(int, int) sentenceAt(String text, int at) {
  final ends = RegExp(r'[.!?]+(?=\s|$)\s?|\n+');
  var start = 0;
  for (final match in ends.allMatches(text)) {
    if (match.end > at) {
      return text[match.start] == '\n'
          ? (start, match.start)
          : (start, match.end);
    }
    start = match.end;
  }
  return (start, text.length);
}

/// Where the words of a claim are, whatever the spacing.
(int, int)? findWords(String text, String words) {
  final parts = words.trim().split(RegExp(r'\s+')).map(RegExp.escape);
  final match = RegExp(
    parts.join(r'\s+'),
    caseSensitive: false,
  ).firstMatch(text);
  return match == null ? null : (match.start, match.end);
}

/// One kept state of the draft (STUDIO-05).
@immutable
class DraftVersion {
  const DraftVersion(this.id, this.fields);

  factory DraftVersion.of(LocalRecord record) =>
      DraftVersion(record.id, record.fields);

  final String id;
  final Map<String, Object?> fields;

  String get draftId => fields['draft_id']! as String;

  /// Null until the server has it.
  int? get number => fields['number'] as int?;
  Made get made => Made.of(fields['made']);
  int? get fromNumber => fields['from_number'] as int?;
  List<DraftParagraph> get paragraphs => paragraphsOf(fields['paragraphs']);
  String get text => joinParagraphs(paragraphs);
  Brief get brief =>
      Brief(fields['brief'] as Map<String, Object?>? ?? const {});
  bool get pinned => fields['pinned'] as bool? ?? false;
  DateTime get madeAt =>
      DateTime.parse((fields['made_at'] ?? fields['created_at'])! as String);
  String? get madeBy => fields['created_by'] as String?;
}

/// A reply template or a snippet.
@immutable
class ReusableText {
  const ReusableText(this.id, this.fields);

  factory ReusableText.of(LocalRecord record) =>
      ReusableText(record.id, record.fields);

  final String id;
  final Map<String, Object?> fields;

  bool get isSnippet => fields['kind'] == 'snippet';
  bool get isEmail => fields['kind'] == 'email';

  /// Of an email.
  String get subject => fields['subject'] as String? ?? '';
  String get name => fields['name'] as String? ?? '';
  String get body => fields['body'] as String? ?? '';
  DraftLength get length =>
      DraftLength.values.asNameMap()[fields['length']] ?? DraftLength.short;
  List<String> get tags =>
      (fields['tags'] as List<Object?>? ?? const []).cast<String>();

  /// From the starter set and not edited since.
  bool get isStarter =>
      fields['starter'] != null && (fields['version'] as int? ?? 1) == 1;
}
