import 'package:flutter/foundation.dart';

/// What can be found, in the order that decides between equals.
enum FoundKind {
  command,
  lead,
  client,
  proposal,
  contract,
  invoice,
  project,
  note,
  setting,
  article,
}

/// Something that can be found.
@immutable
class Entry {
  const Entry({
    required this.kind,
    required this.title,
    required this.path,
    this.line = '',
    this.names = const [],
    this.short = const [],
    this.long = const [],
    this.over = false,
    this.changedAt,
  });

  final FoundKind kind;
  final String title;

  /// The screen it opens. For a command its name.
  final String path;

  /// One line that says more: the client, the state, the amount.
  final String line;

  /// Other names that count like the title, such as a number.
  final List<String> names;
  final List<String> short;
  final List<String> long;

  /// Dismissed, lost, void or archived: it comes after what is open.
  final bool over;
  final DateTime? changedAt;
}

const _plain = {
  'a': 'àáâãäåāăą', 'c': 'çćĉċč', 'd': 'ďđð', 'e': 'èéêëēĕėęě', //
  'g': 'ĝğġģ', 'h': 'ĥħ', 'i': 'ìíîïĩīĭįı', 'j': 'ĵ', 'k': 'ķ',
  'l': 'ĺļľŀł', 'n': 'ñńņňŉ', 'o': 'òóôõöøōŏő', 'r': 'ŕŗř', 's': 'śŝşšș',
  't': 'ţťŧț', 'u': 'ùúûüũūŭůűų', 'w': 'ŵ', 'y': 'ýÿŷ', 'z': 'źżž',
  'ss': 'ß', 'ae': 'æ', 'oe': 'œ', 'th': 'þ',
};
final Map<String, String> _folds = {
  for (final MapEntry(:key, :value) in _plain.entries)
    for (final letter in value.split('')) letter: key,
};
final _hidden = RegExp(
  '[\u0300-\u036f\u00ad\u200b-\u200f\u202a-\u202e\u2060-\u2064\ufeff]',
);
final _rare = RegExp('[\u00ad-\uffff]');
final _word = RegExp(r'[\p{L}\p{N}\p{M}]+', unicode: true);

/// Lower case, without accents and signs that nobody sees.
String fold(String text) {
  final lower = text.toLowerCase();
  // Most text has nothing to change, and long ones are read often.
  if (!_rare.hasMatch(lower)) return lower;
  return lower
      .replaceAll(_hidden, '')
      .replaceAllMapped(_rare, (m) => _folds[m[0]] ?? m[0]!);
}

List<String> wordsOf(String text) => [
  for (final match in _word.allMatches(fold(text))) match[0]!,
];

/// The start of [word] is [typed] with one letter wrong, missing or too many.
/// The first letter is right.
bool nearly(String word, String typed) {
  if (typed.length < 5 || word.length < typed.length - 1) return false;
  var i = 0;
  while (i < typed.length && i < word.length && typed[i] == word[i]) {
    i++;
  }
  if (i == 0) return false;
  if (i == typed.length) return true;
  String after(String text, int from) =>
      from >= text.length ? '' : text.substring(from);
  return after(word, i + 1).startsWith(after(typed, i + 1)) ||
      after(word, i).startsWith(after(typed, i + 1)) ||
      after(word, i + 1).startsWith(after(typed, i)) ||
      // Two letters that changed places.
      i + 1 < typed.length &&
          i + 1 < word.length &&
          typed[i] == word[i + 1] &&
          typed[i + 1] == word[i] &&
          after(word, i + 2).startsWith(after(typed, i + 2));
}

final _letter = RegExp(r'[\p{L}\p{N}\p{M}]', unicode: true);

/// Whether a word of [text] starts with [typed].
bool _wordStarts(String text, String typed) {
  for (
    var at = text.indexOf(typed);
    at >= 0;
    at = text.indexOf(typed, at + 1)
  ) {
    if (at == 0 || !_letter.hasMatch(text[at - 1])) return true;
  }
  return false;
}

/// An entry with its words cut apart once, for many searches.
class _Ready {
  _Ready(this.entry)
    : names = [entry.title, ...entry.names].map(fold).toList(),
      nameWords = [entry.title, ...entry.names].expand(wordsOf).toList(),
      shortWords = entry.short.expand(wordsOf).toList(),
      long = fold(entry.long.join('\n'));

  final Entry entry;
  final List<String> names;
  final List<String> nameWords;
  final List<String> shortWords;
  final String long;

  /// How well it matches, 1 the best. Null when it does not.
  int? level(String text, List<String> words) {
    if (names.contains(text)) return 1;
    if (names.any((name) => name.startsWith(text))) return 2;
    bool all(List<List<String>> places, bool Function(String, String) fits) =>
        words.every((w) => places.any((p) => p.any((held) => fits(held, w))));
    bool starts(String held, String typed) => held.startsWith(typed);
    if (all([nameWords], starts)) return 3;
    if (all([nameWords, shortWords], starts)) return 4;
    if (words.every(
      (w) =>
          _wordStarts(long, w) ||
          nameWords.any((held) => held.startsWith(w)) ||
          shortWords.any((held) => held.startsWith(w)),
    )) {
      return 5;
    }
    return all([
          nameWords,
          shortWords,
        ], (held, typed) => starts(held, typed) || nearly(held, typed))
        ? 6
        : null;
  }
}

/// Everything of a workspace that can be found, on this device.
class SearchIndex {
  SearchIndex(Iterable<Entry> entries)
    : _ready = [for (final entry in entries) _Ready(entry)];

  final List<_Ready> _ready;

  Entry? at(String path) =>
      _ready.where((r) => r.entry.path == path).firstOrNull?.entry;

  /// The groups that match, the best first, each in its own order.
  Map<FoundKind, List<Entry>> find(String typed) {
    final text = fold(typed).trim();
    final words = wordsOf(typed);
    if (text.length < 2 || words.isEmpty) return const {};
    final found = [
      for (final ready in _ready)
        if (ready.level(text, words) case final level?) (level, ready.entry),
    ];
    final old = DateTime(2000);
    found.sort((a, b) {
      final by = a.$1.compareTo(b.$1);
      if (by != 0) return by;
      if (a.$2.over != b.$2.over) return a.$2.over ? 1 : -1;
      return (b.$2.changedAt ?? old).compareTo(a.$2.changedAt ?? old);
    });
    final best = <FoundKind, int>{};
    final groups = <FoundKind, List<Entry>>{};
    for (final (level, entry) in found) {
      best.putIfAbsent(entry.kind, () => level);
      (groups[entry.kind] ??= []).add(entry);
    }
    final kinds = groups.keys.toList()
      ..sort((a, b) {
        if (a == FoundKind.command) return -1;
        if (b == FoundKind.command) return 1;
        final by = best[a]!.compareTo(best[b]!);
        return by != 0 ? by : a.index.compareTo(b.index);
      });
    return {for (final kind in kinds) kind: groups[kind]!};
  }
}

/// [title] in parts, with the starts of words that were typed marked.
List<(String, bool)> marked(String title, String typed) {
  final words = wordsOf(typed);
  final parts = <(String, bool)>[];
  var at = 0;
  for (final match in _word.allMatches(title)) {
    final held = fold(match[0]!);
    var length = 0;
    for (final word in words) {
      if (held.startsWith(word) && word.length > length) length = word.length;
    }
    if (length == 0) continue;
    // A letter that folds into two, like ß, marks one too many at most.
    final end = (match.start + length).clamp(0, match.end);
    if (match.start > at) parts.add((title.substring(at, match.start), false));
    parts.add((title.substring(match.start, end), true));
    at = end;
  }
  if (at < title.length) parts.add((title.substring(at), false));
  return parts;
}
