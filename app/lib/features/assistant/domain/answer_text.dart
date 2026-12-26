import 'package:flutter/foundation.dart';
import 'package:tapish/features/assistant/domain/chat.dart';

/// A piece of a line: words, or a record.
@immutable
class Piece {
  const Piece(this.text, {this.bold = false, this.about});

  final String text;
  final bool bold;
  final About? about;
}

@immutable
class AnswerLine {
  const AnswerLine(this.pieces, {this.mark});

  final List<Piece> pieces;

  /// "·" or "1." before a line of a list.
  final String? mark;
}

final _record = RegExp(r'\[\[(\w+):([^|\]]+)\|([^\]]*)\]\]');
final _item = RegExp(r'^\s*(?:[-*•]|(\d{1,2})[.)])\s+');

/// What an answer may look like: paragraphs, lists, bold words and records.
/// Everything else stays as it was typed.
List<AnswerLine> readAnswer(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty) _line(line),
];

AnswerLine _line(String line) {
  final item = _item.firstMatch(line);
  final words = (item == null ? line : line.substring(item.end))
      .replaceFirst(RegExp(r'^#{1,6}\s+'), '')
      .trim();
  return AnswerLine(
    _pieces(words),
    mark: item == null
        ? null
        : item.group(1) == null
        ? '·'
        : '${item.group(1)}.',
  );
}

List<Piece> _pieces(String words) {
  final pieces = <Piece>[];
  var bold = false;
  void add(String text) {
    // An asterisk without its partner is an asterisk.
    final parts = text.split('**');
    for (final (i, part) in parts.indexed) {
      if (i > 0) bold = !bold;
      if (part.isNotEmpty) pieces.add(Piece(part, bold: bold));
    }
  }

  var from = 0;
  for (final match in _record.allMatches(words)) {
    add(words.substring(from, match.start));
    pieces.add(
      Piece(
        match.group(3)!,
        bold: bold,
        about: About(match.group(1)!, match.group(2)!, match.group(3)!),
      ),
    );
    from = match.end;
  }
  add(words.substring(from));
  return pieces;
}

/// The answer as plain text, to be copied.
String plainAnswer(String text) => [
  for (final line in readAnswer(text))
    [
      if (line.mark == '·') '-' else ?line.mark,
      line.pieces.map((p) => p.text).join(),
    ].join(' '),
].join('\n');
