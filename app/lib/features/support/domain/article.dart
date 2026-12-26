import 'package:flutter/foundation.dart';
import 'package:tapish/features/search/domain/search.dart';

enum ArticleGroup {
  start,
  leads,
  proposals,
  followups,
  autopilot,
  money,
  account,
}

/// A button in an article that opens the screen it talks about.
@immutable
class ArticleLink {
  const ArticleLink(this.path, this.label, {this.managers = false});

  final String path;
  final String label;

  /// Only for an owner or admin.
  final bool managers;
}

/// Written in help/, brought here by tool/generate_help.dart.
@immutable
class HelpArticle {
  const HelpArticle({
    required this.id,
    required this.title,
    required this.group,
    required this.updated,
    required this.text,
    this.opens = const [],
    this.related = const [],
  });

  final String id;
  final String title;
  final ArticleGroup group;
  final String updated;
  final String text;
  final List<ArticleLink> opens;
  final List<String> related;

  DateTime get day => DateTime.parse(updated);
  List<ArticlePart> get parts => articleParts(text);
}

enum ArticlePartKind { heading, words, step, point, code }

@immutable
class ArticlePart {
  const ArticlePart(this.kind, this.text, {this.number});

  final ArticlePartKind kind;
  final String text;
  final int? number;
}

final _step = RegExp(r'^(\d+)\. (.*)$');

/// The few signs that the articles use: headings, steps, points and code.
List<ArticlePart> articleParts(String text) {
  final parts = <ArticlePart>[];
  List<String>? code;
  for (final line in text.split('\n')) {
    if (line.startsWith('```')) {
      if (code != null) {
        parts.add(ArticlePart(ArticlePartKind.code, code.join('\n')));
      }
      code = code == null ? [] : null;
    } else if (code != null) {
      code.add(line);
    } else if (line.startsWith('## ')) {
      parts.add(ArticlePart(ArticlePartKind.heading, line.substring(3)));
    } else if (_step.firstMatch(line) case final step?) {
      parts.add(
        ArticlePart(
          ArticlePartKind.step,
          step[2]!,
          number: int.parse(step[1]!),
        ),
      );
    } else if (line.startsWith('- ')) {
      parts.add(ArticlePart(ArticlePartKind.point, line.substring(2)));
    } else if (line.isNotEmpty) {
      parts.add(ArticlePart(ArticlePartKind.words, line));
    }
  }
  return parts;
}

/// Pieces of a line with their look: `**strong**` and `` `code` ``.
List<({String text, bool strong, bool code})> articlePieces(String line) => [
  for (final (i, outer) in line.split('`').indexed)
    if (i.isOdd)
      (text: outer, strong: false, code: true)
    else
      for (final (j, inner) in outer.split('**').indexed)
        if (inner.isNotEmpty) (text: inner, strong: j.isOdd, code: false),
];

/// The articles that hold every word, those with it in the title first.
List<HelpArticle> findArticles(List<HelpArticle> all, String typed) {
  final words = wordsOf(typed);
  if (typed.trim().length < 2 || words.isEmpty) return const [];
  int? level(HelpArticle article) {
    bool all(String text) {
      final held = wordsOf(text);
      return words.every((w) => held.any((h) => h.startsWith(w)));
    }

    if (all(article.title)) return 0;
    return all('${article.title} ${article.text}') ? 1 : null;
  }

  return [
    for (final wanted in [0, 1]) ...all.where((a) => level(a) == wanted),
  ];
}
