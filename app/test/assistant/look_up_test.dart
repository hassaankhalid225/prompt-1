import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/features/assistant/data/desk.dart';
import 'package:tapish/features/assistant/data/look_up.dart';
import 'package:tapish/features/assistant/domain/answer_text.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/assistant/presentation/assistant_words.dart';

import '../helpers.dart';

Future<Desk> _desk(WidgetTester tester) async {
  final app = await openApp(tester, '/assistant', demo: readDemo());
  app.listen(deskProvider, (_, _) {});
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
  final desk = app.read(deskProvider);
  return desk!;
}

List<Json> _records(Json found) => (found['records']! as List).cast();

void main() {
  testWidgets('every lookup answers, and what it names can be opened', (
    tester,
  ) async {
    final desk = await _desk(tester);
    final look = LookUp(desk);
    const periods = [
      'last7', 'last30', 'last90', 'thisMonth', 'lastMonth', 'thisYear', //
      'allTime',
    ];
    final asked = <(String, Json)>[
      ('find_leads', {}),
      for (final sort in ['score', 'newest']) ('find_leads', {'sort': sort}),
      (
        'find_leads',
        {
          'band': ['hot'],
        },
      ),
      ('find_leads', {'words': 'clinic'}),
      for (final needs in ['follow_up_due', 'no_next_step', 'quiet'])
        ('find_leads', {'needs': needs, 'open': true}),
      (
        'find_leads',
        {
          'stage': ['won'],
          'from': '2020-01-01',
        },
      ),
      ('find_clients', {}),
      ('find_clients', {'words': 'harbour'}),
      for (final kind in ['proposal', 'contract'])
        ('find_documents', {'kind': kind}),
      ('find_invoices', {'unpaid': true}),
      for (final due in ['today', 'overdue', 'today_or_earlier', 'next_7_days'])
        ('find_tasks', {'due': due}),
      ('find_tasks', {'done': true}),
      ('find_projects', {}),
      for (final about in [
        'overview', 'leads', 'sources', 'origins', 'money', 'owed', //
        'forecast', 'time', 'done',
      ])
        for (final period in periods)
          ('get_numbers', {'about': about, 'period': period}),
      ('find_activity', {}),
      ('find_waiting', {}),
      ('find_automations', {}),
    ];
    for (final (name, args) in asked) {
      final found = look.run(name, args);
      final why = '$name $args';
      // It goes to the server as it is.
      expect(() => jsonEncode(found), returnsNormally, reason: why);
      expect(found['total'], isA<int>(), reason: why);
      expect(_records(found).length, lessThanOrEqualTo(LookUp.most));
      for (final record in _records(found)) {
        final about = About.of(record);
        expect(about, isNotNull, reason: '$why $record');
        expect(placeOf(about!, desk), isNotNull, reason: '$why $record');
      }
    }
    expect(look.run('find_leads', {})['total'], greaterThan(5));
    expect(look.run('find_invoices', {'unpaid': true})['total'], 2);
    expect(look.run('nothing', {})['total'], 0);
  });

  testWidgets('each kind of record can be read alone', (tester) async {
    final desk = await _desk(tester);
    final look = LookUp(desk);
    for (final about in [
      About('lead', desk.deals.first.lead.id, ''),
      About('client', desk.books.clients.first.id, ''),
      About('paper', desk.books.papers.first.id, ''),
      About('project', desk.books.projects.first.id, ''),
      About('task', desk.tasks.first.id, ''),
      About('activity', desk.books.done.first.id, ''),
      About('automation', desk.automations.first.id, ''),
    ]) {
      final found = _records(look.record(about));
      expect(found, hasLength(1), reason: about.kind);
      expect(found.single['title'], isNotEmpty);
      expect(aboutFrom(about.kind, about.id, desk)?.id, about.id);
    }
    expect(_records(look.record(const About('lead', 'gone', ''))), isEmpty);
    expect(aboutFrom('lead', 'gone', desk), isNull);
    expect(aboutFrom(null, null, desk), isNull);
  });

  test('an answer is read as text and records, never as links', () {
    final lines = readAnswer(
      'Look at **this**: [[lead:a|My lead]].\n- one\n2. two\n'
      '[a link](https://bad.example)',
    );
    expect(lines.first.pieces.any((p) => p.bold && p.text == 'this'), isTrue);
    final about = lines.first.pieces.map((p) => p.about).nonNulls.single;
    expect((about.kind, about.id, about.title), ('lead', 'a', 'My lead'));
    expect(lines[1].mark, isNotNull);
    expect(lines[2].mark, '2.');
    expect(lines[3].pieces.map((p) => p.about).nonNulls, isEmpty);
    expect(plainAnswer('**Yes**, [[lead:a|My lead]]'), 'Yes, My lead');
    expect(linksIn('See https://a.example/x and b.'), ['https://a.example/x']);
  });
}
