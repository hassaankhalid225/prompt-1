import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';

LocalRecord _record(String id, Map<String, Object?> fields) => LocalRecord(
  id: id,
  waiting: false,
  fields: {'created_at': '2027-01-01T09:00:00Z', ...fields},
);

Task task(String id, [Map<String, Object?> fields = const {}]) =>
    Task.of(_record(id, {'title': id, ...fields}));

MyLead lead(String id, [Map<String, Object?> fields = const {}]) => MyLead.of(
  _record(id, {
    'title': id,
    'stage': 'contacted',
    'stage_at': '2027-01-01T09:00:00Z',
    ...fields,
  }),
);

Deal deal(MyLead lead, {Task? next, DateTime? active, int score = 50}) => Deal(
  lead: lead,
  score: score,
  activeAt: active ?? DateTime(2027),
  nextStep: next,
);

void main() {
  final now = DateTime(2027, 1, 13, 12); // A Wednesday.

  group('a series', () {
    DateTime next(Repeat repeat, DateTime start, DateTime after) =>
        nextInSeries(repeat, start, after: after);

    test('keeps its day', () {
      final start = DateTime(2027, 1, 13);
      for (final (repeat, day) in [
        (Repeat.day, DateTime(2027, 1, 14)),
        (Repeat.weekday, DateTime(2027, 1, 14)),
        (Repeat.week, DateTime(2027, 1, 20)),
        (Repeat.twoWeeks, DateTime(2027, 1, 27)),
        (Repeat.month, DateTime(2027, 2, 13)),
        (Repeat.year, DateTime(2028, 1, 13)),
      ]) {
        expect(next(repeat, start, start), day, reason: '$repeat');
      }
      expect(
        next(Repeat.weekday, start, DateTime(2027, 1, 15)),
        DateTime(2027, 1, 18),
      );
    });

    test(
      'ends on the last day of a short month, and comes back to the 31st',
      () {
        final start = DateTime(2027, 1, 31);
        expect(next(Repeat.month, start, start), DateTime(2027, 2, 28));
        expect(
          next(Repeat.month, start, DateTime(2027, 2, 28)),
          DateTime(2027, 3, 31),
        );
        expect(
          next(Repeat.year, DateTime(2028, 2, 29), DateTime(2028, 2, 29)),
          DateTime(2029, 2, 28),
        );
      },
    );

    test('a late task skips what was missed, and stops at its end', () {
      final late = task('t', {
        'due_on': '2027-01-01',
        'repeats': 'week',
        'series_start': '2027-01-01',
      });
      expect(late.nextDay(now), DateTime(2027, 1, 15));
      final over = task('t', {
        'due_on': '2027-01-13',
        'repeats': 'week',
        'series_start': '2027-01-13',
        'repeat_until': '2027-01-19',
      });
      expect(over.nextDay(now), isNull);
    });
  });

  test('groups and lateness', () {
    TaskGroup group(String? day, [String? time]) =>
        task('t', {'due_on': day, 'due_at': time}).group(now);
    expect(group(null), TaskGroup.noDate);
    expect(group('2027-01-12'), TaskGroup.overdue);
    expect(group('2027-01-13'), TaskGroup.today);
    expect(group('2027-01-13', '11:59'), TaskGroup.overdue);
    expect(group('2027-01-13', '12:30'), TaskGroup.today);
    expect(group('2027-01-14'), TaskGroup.tomorrow);
    expect(group('2027-01-17'), TaskGroup.thisWeek);
    expect(group('2027-01-18'), TaskGroup.later);
  });

  test('the next step is the marked task, or else the soonest', () {
    final a = task('a', {'due_on': '2027-01-20'});
    final b = task('b', {'due_on': '2027-01-14'});
    final c = task('c', {'next_step': true});
    final d = task('d', {'next_step': true, 'done_at': '2027-01-02T09:00:00Z'});
    expect(nextStepOf([a, b])!.id, 'b');
    expect(nextStepOf([a, b, c])!.id, 'c');
    expect(nextStepOf([a, d])!.id, 'a');
    expect(nextStepOf([d]), isNull);
  });

  test('a lead needs a look: no step, a late step, or silence', () {
    bool needs(Deal deal, Attention what) => needsAttention(deal, what, now, 7);
    final quiet = deal(lead('a'), active: DateTime(2027, 1, 5));
    expect(needs(quiet, Attention.noNextStep), isTrue);
    expect(needs(quiet, Attention.quiet), isTrue);
    final planned = deal(
      lead('b'),
      active: DateTime(2027, 1, 5),
      next: task('t', {'due_on': '2027-01-15'}),
    );
    expect(Attention.values.any((what) => needs(planned, what)), isFalse);
    final late = deal(lead('c'), next: task('t', {'due_on': '2027-01-10'}));
    expect(needs(late, Attention.overdue), isTrue);
    for (final fields in [
      {'snoozed_until': '2027-02-01T09:00:00Z'},
      {'stage': 'won'},
    ]) {
      final rests = deal(lead('d', fields), active: DateTime(2027));
      expect(Attention.values.any((what) => needs(rests, what)), isFalse);
    }
  });

  test('currencies are never added together', () {
    expect(
      totals(const [
        Money(100, 'EUR'),
        Money(200, 'USD'),
        null,
        Money(300, 'USD'),
      ]),
      const [Money(500, 'USD'), Money(100, 'EUR')],
    );
    expect(weighted(const Money(101, 'USD'), 50), const Money(51, 'USD'));
  });

  test('won in a month counts the final value', () {
    final leads = [
      lead('a', {
        'stage': 'won',
        'closed_at': '2027-01-10T12:00:00Z',
        'value_minor': 100,
        'value_currency': 'USD',
        'won_minor': 90,
        'won_currency': 'USD',
      }),
      lead('b', {
        'stage': 'won',
        'closed_at': '2026-12-10T12:00:00Z',
        'value_minor': 70,
        'value_currency': 'USD',
      }),
      lead('c', {'value_minor': 5, 'value_currency': 'USD'}),
    ];
    expect(wonIn(leads, now), const [Money(90, 'USD')]);
    expect(wonIn(leads, DateTime(2026, 12)), const [Money(70, 'USD')]);
  });

  test('every order of the cards', () {
    final a = deal(
      lead('a', {'value_minor': 100, 'value_currency': 'USD'}),
      score: 10,
      next: task('t', {'due_on': '2027-01-20'}),
      active: DateTime(2027, 1, 9),
    );
    final b = deal(
      lead('b', {
        'value_minor': 900,
        'value_currency': 'USD',
        'stage_at': '2026-12-01T09:00:00Z',
      }),
      score: 90,
      next: task('t', {'due_on': '2027-01-14'}),
    );
    final c = deal(lead('c', {'stage_at': '2027-01-05T09:00:00Z'}));
    for (final (sort, order) in [
      (PipelineSort.nextStep, 'cba'),
      (PipelineSort.value, 'bac'),
      (PipelineSort.score, 'bca'),
      (PipelineSort.inStage, 'bac'),
    ]) {
      expect(
        sortDeals([a, b, c], sort, now).map((d) => d.lead.id).join(),
        order,
        reason: '$sort',
      );
    }
    expect(sortDeals([a, b, c], PipelineSort.activity, now).first.lead.id, 'a');
  });

  test('clients that may be the same', () {
    final clients = [
      Client.of(_record('1', {'name': 'Harbour & Finch Ltd.'})),
      Client.of(_record('2', {'name': 'Windveld'})),
      Client.of(_record('3', {'name': 'Noor'})),
    ];
    final people = [
      Contact.of(
        _record('p', {
          'client_id': '2',
          'name': 'Sanne',
          'email': 'sanne@windveld.example',
          'phone': '+31 20 123 4567',
        }),
      ),
    ];
    List<(String, SameBy)> same({String? name, String? email, String? phone}) =>
        [
          for (final (client, why) in sameClients(
            clients,
            people,
            name: name,
            email: email,
            phone: phone,
          ))
            (client.id, why),
        ];
    expect(same(name: 'harbour finch'), [('1', SameBy.name)]);
    expect(same(email: ' Sanne@Windveld.example '), [('2', SameBy.email)]);
    expect(same(phone: '0031201234567'), isEmpty);
    expect(same(phone: '+31-20-1234567'), [('2', SameBy.phone)]);
    expect(same(name: 'Ltd'), isEmpty);
    expect(same(name: 'Noor', email: 'sanne@windveld.example'), [
      ('2', SameBy.email),
      ('3', SameBy.name),
    ]);
  });

  test('a won lead gives its client what it knows', () {
    final made = clientFromLead(
      lead('l', {
        'client_name': 'Rosa',
        'client_email': 'Rosa@bakery.example',
        'marketplace': 'Upwork',
        'value_minor': 100,
        'value_currency': 'EUR',
      }),
      workspaceCurrency: 'USD',
    );
    expect(made.client['name'], 'Rosa');
    expect(made.client['kind'], 'individual');
    expect(made.client['currency'], 'EUR');
    expect(made.client['marketplace'], 'Upwork');
    expect(made.contact!['email'], 'rosa@bakery.example');
    final bare = clientFromLead(lead('A site'), workspaceCurrency: 'USD');
    expect(bare.client['name'], 'A site');
    expect(bare.contact, isNull);
  });
}
