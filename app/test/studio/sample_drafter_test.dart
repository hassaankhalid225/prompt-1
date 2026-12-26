import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/domain/sample_drafter.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

/// The function of a server without an AI key holds itself to the same cases.
void main() {
  final cases = jsonDecode(
    File('../supabase/functions/ai/tests/sample_cases.json').readAsStringSync(),
  ) as List<Object?>;
  for (final one in cases.cast<Map<String, Object?>>()) {
    test('a sample draft: ${one['name']}', () {
      final lead = one['lead']! as Map<String, Object?>;
      final wanted = one['draft']! as Map<String, Object?>;
      final draft = sampleDraft(
        title: lead['title']! as String,
        words: lead['words']! as String,
        clientName: lead['clientName'] as String?,
        facts: [
          for (final fact
              in (one['facts']! as List<Object?>).cast<Map<String, Object?>>())
            Fact(
              fact['id']! as String,
              FactKind.values.byName(fact['kind']! as String),
              fact['fields']! as Map<String, Object?>,
            ),
        ],
        brief: Brief(one['brief']! as Map<String, Object?>),
      );
      expect([
        for (final (part, text) in draft.paragraphs)
          {'part': part, 'text': text},
      ], wanted['paragraphs']);
      expect({
        for (final MapEntry(:key, :value) in draft.openings.entries)
          key.name: value,
      }, wanted['openings']);
    });
  }
}
