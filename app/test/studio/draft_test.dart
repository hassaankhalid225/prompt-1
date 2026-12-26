import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/sync/domain/starter_texts.dart';
import 'package:tapish/features/studio/domain/checklist.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/domain/fill_fields.dart';
import 'package:tapish/features/studio/domain/sample_drafter.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

void main() {
  var next = 0;
  String newId() => 'n${next++}';

  group('the text of a draft', () {
    const before = [
      DraftParagraph(id: 'a', text: 'Hello there.', ai: true, checked: true),
      DraftParagraph(id: 'b', text: 'I can help.', ai: true, checked: true),
    ];

    test('a paragraph nobody touched stays what it was', () {
      final after = splitText('Hello there.\n\nI can help you.', before, newId);
      expect(after.first.id, 'a');
      expect(after.first.checked, isTrue);
      expect(after, hasLength(2));
      expect(after.last.text, 'I can help you.');
      expect(after.last.ai, isTrue);
    });

    test('joins to the text it was split from', () {
      const text = 'One.\n\nTwo\nlines.\n\nThree?';
      expect(joinParagraphs(splitText(text, const [], newId)), text);
    });

    test('finds the sentence around a place', () {
      const text = 'First one. I cut it by 73% in May. Last one.';
      final (start, end) = sentenceAt(text, text.indexOf('73%'));
      expect(text.substring(start, end).trim(), 'I cut it by 73% in May.');
    });

    test('counts words', () {
      expect(countWords(''), 0);
      expect(countWords(' one  two\nthree '), 3);
    });
  });

  group('the checklist', () {
    test('sees who the opening is about', () {
      OpeningProblem? opening(String text) => Checklist.opening(
        text,
        title: 'Booking app for a clinic',
        skills: const ['Flutter'],
      );
      expect(opening('I am a developer with many skills.'), isNotNull);
      expect(opening('Your clinic needs a booking app that works.'), isNull);
    });

    test('finds blanks, questions and contact details', () {
      expect(Checklist.blanks('Hi [name], and [their goal].'), hasLength(2));
      expect(Checklist.blanks('Nothing to fill.'), isEmpty);
      expect(Checklist.asks('What comes first?'), isTrue);
      expect(Checklist.asks('This comes first.'), isFalse);
      expect(Checklist.hasContact('Write to me@studio.example'), isTrue);
      expect(Checklist.hasContact('We start on Monday.'), isFalse);
    });
  });

  test('a field without a value becomes a blank', () {
    final text = Fields.fill('Hi {{client.first_name}}, {{my.name}}', {
      'my.name': 'Mia',
    });
    expect(text, endsWith(', Mia'));
    expect(text, isNot(contains('{{')));
    expect(Checklist.blanks(text), hasLength(1));
  });

  test('the starter texts are the ones of the database', () {
    final sql = File('../supabase/migrations/20261229000006_ai_and_drafts.sql')
        .readAsStringSync()
        .replaceAll("''", "'")
        .replaceAll(r'\n', '\n');
    expect(starterTexts, isNotEmpty);
    for (final text in starterTexts) {
      expect(sql, contains(text.starter));
      expect(sql, contains(text.name));
      expect(sql, contains(text.body), reason: text.starter);
    }
  });

  test('no sample draft of the demo claims what the profile lacks', () {
    final file = jsonDecode(
      File('assets/demo/workspace.json').readAsStringSync(),
    ) as Map<String, Object?>;
    List<Map<String, Object?>> rows(String name) =>
        (file[name]! as List).cast<Map<String, Object?>>();
    final profile = [
      for (final (i, fact) in rows('profile').indexed)
        Fact('$i', FactKind.values.byName(fact['kind']! as String), fact),
    ];
    for (final lead in [
      for (final row in rows('leads'))
        (
          title: row['title']! as String,
          text: row['captured_text']! as String,
          contact: row['client_name'] as String?,
        ),
    ]) {
      for (final length in DraftLength.values) {
        for (final angle in Angle.values) {
          final draft = sampleDraft(
            title: lead.title,
            words: lead.text,
            clientName: lead.contact,
            facts: profile,
            brief: Brief({'length': length.name, 'angle': angle.name}),
          );
          for (final text in [
            draft.paragraphs.map((p) => p.$2).join('\n\n'),
            ...draft.openings.values,
          ]) {
            expect(
              sampleCheck(
                text,
                profile,
                '${lead.title} ${lead.text} ${lead.contact ?? ''}',
              ).map((claim) => claim.words),
              isEmpty,
              reason: '${lead.title}, $length, $angle',
            );
          }
        }
      }
    }
  });

  test('the check of the demo finds a number and a name', () {
    const facts = [
      Fact('f', FactKind.skill, {'name': 'Flutter'}),
    ];
    final found = sampleCheck(
      'Hello.\nI use Flutter. It was 73% faster for Contoso.',
      facts,
      'A Flutter app',
    );
    expect(found.map((claim) => claim.words), ['73%', 'Contoso']);
  });
}
