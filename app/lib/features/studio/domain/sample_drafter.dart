import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

/// The drafter of the demo. It fills fixed sentences with the lead's title and
/// ticked facts; it is no AI, and the app says so. A server without an AI key
/// does the same (supabase/functions/ai/sample.ts); both are held to one list
/// of cases.
({List<(String, String)> paragraphs, Map<Angle, String> openings}) sampleDraft({
  required String title,
  required String words,
  required String? clientName,
  required List<Fact> facts,
  required Brief brief,
}) {
  final ticked = [
    for (final fact in facts)
      if (fact.inDrafts && brief.isTicked(fact)) fact,
  ];
  final text = '$title $words'.toLowerCase();
  final all = [
    for (final kind in [FactKind.skill, FactKind.service])
      for (final fact in ticked)
        if (fact.kind == kind && fact.name.isNotEmpty) fact.name,
  ];
  final matching = [
    for (final name in all)
      if (text.contains(name.toLowerCase())) name,
  ];
  final skills = (matching.isEmpty ? all : matching).take(2).toList();
  final result = ticked.where((f) => f.kind == FactKind.result).firstOrNull;
  final resultText = result?.told;
  final length = brief.length;
  final long = length == DraftLength.standard || length == DraftLength.detailed;
  final need =
      'You need this: ${title.trim().replaceAll(RegExp(r'[.!?]+$'), '')}.';
  final openings = {
    Angle.problem:
        '$need I would begin with the part that matters most to you and agree on what "done" means before anything else.',
    Angle.similar:
        '$need It is close to work I have done before, so I know where jobs like this get stuck.',
    Angle.question:
        '$need One question decides how I would do it: what has to work on the first day?',
    Angle.plan:
        '$need I would do it in three steps, and you see something working after each one.',
  };
  final angle = brief.angle;
  final first = clientName?.trim().split(RegExp(r'\s+')).first ?? '';
  final greeting = first.isEmpty ? '' : 'Hi $first,\n';
  final point = brief.points.firstOrNull?.trim() ?? '';
  final proof = [
    if (skills.isNotEmpty) 'I work with ${skills.join(' and ')}.',
    if (resultText != null && (long || angle == Angle.similar))
      'A result from before: $resultText.',
  ].join(' ');
  return (
    paragraphs: [
      ('problem', '$greeting${openings[angle]}'),
      (
        'approach',
        long
            ? 'This is how I would do it:\n'
                  '1. We write down what must work first. You get a short plan with the order of the work.\n'
                  '2. I build that part and show it to you. You try it and say what to change.\n'
                  '3. I finish the rest, hand everything over and explain how to use it.'
            : 'I would first write a short plan with you, then build the most important part and show it to you early.',
      ),
      if (long)
        (
          'approach',
          'Before the first step I would like to see what you have already: texts, designs, access and anything that was tried before. That way we use what works and only build what is missing.',
        ),
      if (length == DraftLength.detailed)
        (
          'approach',
          'Along the way you hear from me at every step: what is finished, what comes next and what I need from you. When something in the plan has to change, we talk about it first, so that neither the time nor the result is a surprise at the end.',
        ),
      if (point.isNotEmpty)
        ('approach', RegExp(r'[.!?]$').hasMatch(point) ? point : '$point.'),
      if (proof.isNotEmpty) ('proof', proof),
      (
        'next',
        angle == Angle.question
            ? 'So, what has to work on the first day?'
            : 'What should be ready first?',
      ),
    ],
    openings: {
      for (final other in Angle.values)
        if (other != angle &&
            (other != Angle.similar || result != null) &&
            (other != Angle.plan || long))
          other: '$greeting${openings[other]}',
    },
  );
}

/// Finds numbers and names in edited text that neither a fact nor the
/// lead has. For the demo and for a server without an AI key. Otherwise the
/// server checks.
List<Claim> sampleCheck(String text, List<Fact> facts, String lead) {
  // A name in the greeting is no claim. A long first line is no greeting.
  final first = text.split('\n').first;
  final greeting = first.length <= 40 ? first : '';
  final known =
      ' ${[for (final fact in facts) fact.words, lead, greeting].join(' ').toLowerCase()} ';
  bool has(String word) => RegExp(
    '(?<![\\p{L}\\p{N}])${RegExp.escape(word.toLowerCase())}(?![\\p{L}\\p{N}])',
    unicode: true,
  ).hasMatch(known);
  final found = <Claim>[];
  void flag(String words, ClaimKind kind) {
    if (found.every((claim) => claim.words != words)) {
      found.add(
        Claim(
          id: 'demo ${words.toLowerCase()}',
          words: words,
          kind: kind,
          state: ClaimState.notInProfile,
        ),
      );
    }
  }

  for (final match in RegExp(
    r'(?<![\p{L}\p{N}.])\d[\d,.]*\d%?|(?<![\p{L}\p{N}.])\d%?',
    unicode: true,
  ).allMatches(text)) {
    final end = match.end < text.length ? text[match.end] : '';
    final starts = match.start == 0 || text[match.start - 1] == '\n';
    // "1." at the start of a line numbers a step.
    if (starts && end == '.') continue;
    if (!has(match[0]!)) flag(match[0]!, ClaimKind.number);
  }
  for (final match in RegExp(
    r'(?<=[\p{L}\p{N},;:] )\p{Lu}[\p{L}\p{N}]{2,}',
    unicode: true,
  ).allMatches(text)) {
    if (!has(match[0]!)) flag(match[0]!, ClaimKind.client);
  }
  return found;
}

/// The claims of a draft as the simple rules see them: the facts it names, and
/// what [sampleCheck] finds. In the form that a draft stores.
List<Map<String, Object?>> simpleClaims(
  Draft draft,
  List<Fact> facts,
  String lead,
) {
  final text = draft.text;
  final low = text.toLowerCase();
  return [
    for (final fact in facts)
      if (switch (fact.kind) {
            FactKind.skill || FactKind.service => fact.name,
            FactKind.result => fact.told,
            _ => '',
          }
          case final words
          when words.isNotEmpty && low.contains(words.toLowerCase()))
        {
          'id': 'demo ${fact.id}',
          'words': words,
          'kind': fact.kind == FactKind.result ? 'result' : 'skill',
          'state': draft.brief.isTicked(fact) ? 'traced' : 'notTicked',
          'fact': fact.id,
        },
    for (final claim in sampleCheck(text, facts, lead))
      {
        'id': claim.id,
        'words': claim.words,
        'kind': claim.kind.name,
        'state': claim.state.name,
      },
  ];
}
