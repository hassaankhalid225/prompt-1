import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/support/domain/article.dart';
import 'package:tapish/features/support/domain/articles.g.dart';

import '../helpers.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  test('every article that the requirements name exists, and no other', () {
    final section = _read('../docs/prd/01_start_account_settings.md')
        .split('**The articles that must exist**')[1]
        .split('An article is listed only when')[0];
    final wanted = {
      for (final m in RegExp('"([^"]+)"').allMatches(section)) m[1]!,
    };
    expect(helpArticles.map((a) => a.title).toSet(), wanted);
  });

  test('articles are written with the known signs only', () {
    for (final article in helpArticles) {
      for (final part in article.parts) {
        if (part.kind == ArticlePartKind.code) continue;
        final pieces = articlePieces(part.text);
        expect(
          pieces.where((p) => !p.code).map((p) => p.text).join(),
          isNot(anyOf(contains('**'), contains('[['), contains('](http'))),
          reason: '${article.id}: ${part.text}',
        );
        expect('`'.allMatches(part.text).length.isEven, isTrue);
      }
      expect(article.related, isNot(contains(article.id)));
    }
  });

  test('the API article says what the server does', () {
    final article = helpArticles.firstWhere(
      (a) => a.id == 'how-to-use-the-api',
    );
    final sql = [
      for (final file in Directory(
        '../supabase/migrations',
      ).listSync().whereType<File>())
        file.readAsStringSync(),
    ].join('\n');
    final fields = sql
        .split('function private.api_fields')
        .last
        .split(r'end $$')
        .first;
    for (final m in RegExp(
      "'({[^']+})'::jsonb|'({[^']+})'",
    ).allMatches(fields)) {
      final of = jsonDecode(m[1] ?? m[2]!) as Map<String, Object?>;
      for (final MapEntry(:key, :value) in of.entries) {
        expect(article.text, contains('`$key`'));
        if (value case ['one', ...final options]) {
          for (final option in options) {
            expect(article.text, contains('`$option`'));
          }
        }
      }
    }
    final events = sql.split('function private.event_names()').last;
    for (final m in RegExp(
      "'([a-z_.]+)'",
    ).allMatches(events.split(']').first)) {
      expect(article.text, contains('`${m[1]}`'));
    }
    final codes = {
      for (final m in RegExp(
        r"private\.api_no\((\d+), '(\w+)'",
      ).allMatches(sql))
        (m[1]!, m[2]!),
      ('413', 'too_large'),
      ('500', 'server_error'),
    };
    for (final (number, code) in codes) {
      final line = article.text
          .split('\n')
          .where((l) => l.startsWith('- $number') && l.contains('`$code`'));
      expect(line, isNotEmpty, reason: '$number $code');
    }
  });

  test('the search finds words of the text, without accents and case', () {
    expect(
      findArticles(helpArticles, 'ZÁPIER').first.id,
      'connect-other-tools',
    );
    expect(
      findArticles(helpArticles, 'overdue').first.id,
      'reminders-and-recurring',
    );
    expect(findArticles(helpArticles, 'a'), isEmpty);
    expect(findArticles(helpArticles, 'xylophone'), isEmpty);
  });

  testWidgets('every button in an article opens its screen', (tester) async {
    final app = await openApp(tester, '/today', demo: readDemo());
    for (final article in helpArticles) {
      app.read(routerProvider).go(Routes.article(article.id));
      await tester.pumpAndSettle();
      expect(find.text(article.title), findsWidgets);
      final shown = article.opens
          .where((l) => find.text(l.label).evaluate().isNotEmpty)
          .toList();
      for (final link in shown) {
        app.read(routerProvider).go(link.path);
        await tester.pumpAndSettle();
        expect(pathOf(app), link.path, reason: article.id);
      }
    }
  });

  testWidgets('search, read, and an article that is gone', (tester) async {
    final app = await openApp(tester, '/today', demo: readDemo());
    app.read(routerProvider).go(Routes.help);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'reverse charge');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Tax lines').first);
    await tester.pumpAndSettle();
    expect(pathOf(app), Routes.article('tax-lines'));
    await tester.ensureVisible(find.text('Yes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(find.text('Good to hear.'), findsOneWidget);
    // Nobody can be written to from the demo.
    expect(find.text('No, message a person'), findsNothing);
    app.read(routerProvider).go(Routes.article('nothing'));
    await tester.pumpAndSettle();
    expect(find.text('We could not find this article.'), findsOneWidget);
  });
}
