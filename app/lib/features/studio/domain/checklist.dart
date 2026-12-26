import 'package:tapish/features/studio/domain/draft.dart';

/// The checks of STUDIO-04 that run on the device (section 4.6 of the
/// proposals module).
abstract final class Checklist {
  static final _introduction = RegExp(
    "^(?:i am|i[’']m|my name is|i have|we are|we have|this is|dear sir|dear madam|dear hiring|to whom)"
    r'\b',
    caseSensitive: false,
  );
  static final List<RegExp> _blanks = [
    for (final pattern in [
      r'\[\[.*?\]\]',
      r'\{\{.*?\}\}',
      r'\[[^\]\n]{1,40}\]',
      '<[a-z][^>\n]{0,40}>',
      r'\bx{3,}\b',
      r'lorem\s+ipsum',
      r'\bto-?do\b',
      r'\btb[dc]\b',
      r'\b(?:your|client|company) name\b',
    ])
      RegExp(pattern, caseSensitive: false, dotAll: true),
  ];
  static final _word = RegExp(r'[\p{L}\p{N}+#.]+', unicode: true);
  static const _common = {
    'with',
    'from',
    'that',
    'this',
    'have',
    'need',
    'needs',
    'needed',
    'want', //
    'wanted', 'your', 'looking', 'about', 'into', 'some', 'more', 'each',
    'will', 'would', 'help', 'someone', 'somebody', 'work', 'project', 'small',
    'great', 'good', 'best', 'after', 'then', 'them', 'they', 'other',
  };

  static bool lengthIsRight(String text, DraftLength length, int? limit) {
    final words = countWords(text);
    return words >= length.least &&
        words <= length.most &&
        (limit == null || text.length <= limit);
  }

  static OpeningProblem? opening(
    String text, {
    required String title,
    required List<String> skills,
  }) {
    var start = text.trimLeft();
    final line = start.split('\n').first.trim();
    if (line.length <= 40 && (line.endsWith(',') || line.endsWith('!'))) {
      start = start.substring(start.indexOf(line) + line.length).trimLeft();
    }
    start = start.length > 220 ? start.substring(0, 220) : start;
    if (_introduction.hasMatch(start)) return OpeningProblem.aboutYou;
    final low = start.toLowerCase();
    final terms = [
      for (final match in _word.allMatches(title.toLowerCase()))
        if (match[0]!.length >= 4 && !_common.contains(match[0])) match[0]!,
      ...skills.map((skill) => skill.toLowerCase()),
    ];
    return terms.any(low.contains) ? null : OpeningProblem.notAboutJob;
  }

  static bool asks(String text) => text.contains('?') || text.contains('？');

  /// The places that still wait for words, in the order of the text.
  static List<(int, int)> blanks(String text) {
    final all = [
      for (final pattern in _blanks)
        for (final match in pattern.allMatches(text)) (match.start, match.end),
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : b.$2 - a.$2);
    final result = <(int, int)>[];
    for (final place in all) {
      if (result.isEmpty || place.$1 >= result.last.$2) result.add(place);
    }
    return result;
  }

  static final _contact = RegExp(
    r'[\w.+-]+@[\w-]+\.[a-z]{2,}|https?://|\bwww\.|(?<![\w.,])\+?\(?\d(?:[\s().-]?\d){8,}(?![\w])',
    caseSensitive: false,
  );

  static bool hasContact(String text) => _contact.hasMatch(text);
}

enum OpeningProblem { aboutYou, notAboutJob }
