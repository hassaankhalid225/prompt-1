// Writes the help articles into the app from help/*.md, and a list of them for the staff's
// suggested answers. [[key]] in an article becomes the words of that button in the English
// file, so the two cannot drift apart.
//
// Run from /app: dart run tool/generate_help.dart
import 'dart:convert';
import 'dart:io';

const groups = [
  'start',
  'leads',
  'proposals',
  'followups',
  'autopilot',
  'money',
  'account', //
];

void main() {
  final words = jsonDecode(
    File('lib/l10n/app_en.arb').readAsStringSync(),
  ) as Map<String, dynamic>;
  final order = File('help/order.txt').readAsLinesSync();
  final files = {
    for (final file in Directory('help').listSync().whereType<File>())
      if (file.path.endsWith('.md'))
        file.uri.pathSegments.last.replaceFirst('.md', ''): file,
  };
  if (files.length != order.length || !order.every(files.containsKey)) {
    throw StateError('help/order.txt and the files in help/ differ.');
  }
  final out = StringBuffer('''
// Made by tool/generate_help.dart from help/*.md. Do not edit.
import 'package:tapish/features/support/domain/article.dart';

const helpArticles = [
''');
  final plain = <Map<String, String>>[];
  for (final id in order) {
    final text = files[id]!.readAsStringSync().replaceAllMapped(
      RegExp(r'\[\[(\w+)\]\]'),
      (m) {
        final word = words[m[1]] as String?;
        if (word == null || word.contains('{')) {
          throw StateError('$id: there is no plain word "${m[1]}".');
        }
        return '**$word**';
      },
    );
    final at = text.indexOf('\n\n');
    final head = text.substring(0, at).split('\n');
    final body = text.substring(at).trim();
    final title = head.first.replaceFirst('# ', '');
    String? group;
    var updated = '2026-12-26';
    final opens = <String>[];
    var related = <String>[];
    for (final line in head.skip(1)) {
      final cut = line.indexOf(': ');
      final value = line.substring(cut + 2);
      switch (line.substring(0, cut)) {
        case 'group':
          group = value;
        case 'updated':
          updated = value;
        case 'related':
          related = value.split(', ');
        case 'open':
          final parts = value.split(' | ');
          opens.add(
            'ArticleLink(${_q(parts[0])}, ${_q(parts[1])}'
            '${parts.length > 2 ? ', managers: true' : ''})',
          );
        default:
          throw StateError('$id: unknown line "$line".');
      }
    }
    if (!groups.contains(group) || !related.every(files.containsKey)) {
      throw StateError('$id: a wrong group or related article.');
    }
    out.writeln('''
  HelpArticle(
    id: ${_q(id)},
    title: ${_q(title)},
    group: ArticleGroup.$group,
    updated: ${_q(updated)},
    opens: [${opens.join(', ')}],
    related: [${related.map(_q).join(', ')}],
    text: ${body.split('\n').map((l) => _q('$l\n')).join('\n')},
  ),''');
    plain.add({'id': id, 'title': title, 'text': body});
  }
  out.writeln('];');
  const path = 'lib/features/support/domain/articles.g.dart';
  File(path).writeAsStringSync('$out');
  final done = Process.runSync('dart', ['format', path]);
  if (done.exitCode != 0) throw StateError('${done.stderr}');
  File(
    '../supabase/functions/ai/articles.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(plain)}\n');
}

String _q(String text) =>
    "'${text.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$').replaceAll('\n', r'\n')}'";
