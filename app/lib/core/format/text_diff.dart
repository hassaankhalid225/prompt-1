/// A piece of a text, and whether the other text lacks it.
typedef TextPart = ({String text, bool changed});

/// Compares two texts word by word. Returns the parts of each.
(List<TextPart>, List<TextPart>) compareTexts(String before, String after) {
  final a = _words(before);
  final b = _words(after);
  // The work grows with both lengths. Beyond this, the middle counts as
  // changed as a whole.
  const most = 4000000;
  var start = 0;
  while (start < a.length && start < b.length && a[start] == b[start]) {
    start++;
  }
  var end = 0;
  while (end < a.length - start &&
      end < b.length - start &&
      a[a.length - 1 - end] == b[b.length - 1 - end]) {
    end++;
  }
  final n = a.length - start - end;
  final m = b.length - start - end;
  final keptA = List.filled(a.length, true)..fillRange(start, start + n, false);
  final keptB = List.filled(b.length, true)..fillRange(start, start + m, false);
  if (n * m <= most) {
    // The longest run of words that both have, in order.
    final best = List.generate(n + 1, (_) => List.filled(m + 1, 0));
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        best[i][j] = a[start + i] == b[start + j]
            ? best[i + 1][j + 1] + 1
            : best[i + 1][j] > best[i][j + 1]
            ? best[i + 1][j]
            : best[i][j + 1];
      }
    }
    var i = 0;
    var j = 0;
    while (i < n && j < m) {
      if (a[start + i] == b[start + j]) {
        keptA[start + i++] = true;
        keptB[start + j++] = true;
      } else if (best[i + 1][j] >= best[i][j + 1]) {
        i++;
      } else {
        j++;
      }
    }
  }
  return (_parts(a, keptA), _parts(b, keptB));
}

/// Words, each with the space after it.
List<String> _words(String text) => [
  for (final match in RegExp(r'\S+\s*|^\s+').allMatches(text)) match[0]!,
];

List<TextPart> _parts(List<String> words, List<bool> kept) {
  final parts = <TextPart>[];
  for (var i = 0; i < words.length; i++) {
    final changed = !kept[i];
    if (parts.isNotEmpty && parts.last.changed == changed) {
      parts.last = (text: parts.last.text + words[i], changed: changed);
    } else {
      parts.add((text: words[i], changed: changed));
    }
  }
  return parts;
}
