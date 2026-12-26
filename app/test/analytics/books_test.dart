import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/domain/figure.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/analytics/domain/view.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/projects/domain/project.dart';

LocalRecord _record(String id, Map<String, Object?> fields) => LocalRecord(
  id: id,
  waiting: false,
  fields: {'created_at': '2027-03-01T09:00:00', ...fields},
);

LeadLine lead(
  String id, {
  String stage = 'contacted',
  int score = 50,
  List<String> skills = const [],
  Map<String, Object?> more = const {},
}) => LeadLine(
  MyLead.of(
    _record(id, {
      'title': id,
      'source': 'pasted',
      'stage': stage,
      'stage_at': '2027-03-02T09:00:00',
      ...more,
    }),
  ),
  score,
  skills,
);

/// [won] and [lost] leads of a marketplace, closed on 10 March.
List<LeadLine> closed(String market, int won, int lost, {int score = 50}) => [
  for (var i = 0; i < won + lost; i++)
    lead(
      '$market$i',
      stage: i < won ? 'won' : 'lost',
      more: {
        'marketplace': market,
        'closed_at': '2027-03-10T09:00:00',
        'decided_score': score,
        'value_minor': 10000 * (i + 1),
        'value_currency': 'USD',
      },
    ),
];

Map<String, Object?> _content(int price) => {
  'items': [
    {'id': 'a', 'name': 'Work', 'qty': 1000, 'price': price},
  ],
  'taxes': <Object?>[],
};

Paper invoice(
  String id, {
  String status = 'sent',
  String on = '2027-03-05',
  String due = '2027-03-19',
  int price = 100000,
  Map<String, Object?> more = const {},
}) => Paper.of(
  _record(id, {
    'kind': 'invoice',
    'title': id,
    'status': status,
    'currency': 'USD',
    'issued_on': on,
    'ends_on': due,
    'client_id': 'c1',
    'content': _content(price),
    ...more,
  }),
);

Payment payment(String paper, String kind, int minor, String on) => Payment.of(
  _record('$paper$kind$on', {
    'paper_id': paper,
    'kind': kind,
    'minor': minor,
    'paid_on': on,
  }),
);

Books books({
  List<LeadLine> leads = const [],
  List<Paper> papers = const [],
  List<Payment> payments = const [],
  List<Schedule> schedules = const [],
  List<Project> projects = const [],
  List<TimeEntry> times = const [],
  List<Cost> costs = const [],
  List<Done> done = const [],
  List<Approval> approvals = const [],
}) => Books(
  now: DateTime(2027, 3, 31, 12),
  dayOf: (at) => DateTime(at.year, at.month, at.day),
  leads: leads,
  clients: [
    Client.of(_record('c1', {'name': 'Acme'})),
  ],
  papers: papers,
  payments: payments,
  schedules: schedules,
  projects: projects,
  times: times,
  costs: costs,
  done: done,
  approvals: approvals,
);

Cost cost(int minor, {String? origin, String currency = 'USD'}) => Cost.of(
  _record('$origin$minor$currency', {
    'minor': minor,
    'currency': currency,
    'spent_on': '2027-03-04',
    'origin': origin,
    'note': '',
  }),
);

void main() {
  final march = Period(DateTime(2027, 3), DateTime(2027, 3, 31));

  group('a period', () {
    final today = DateTime(2027, 3, 31);
    Period of(RangeKind kind) => periodOf(kind, today);

    test('is counted with both its days', () {
      expect(of(RangeKind.last7).days, 7);
      expect(of(RangeKind.last30).days, 30);
      expect(of(RangeKind.last90).days, 90);
      expect(of(RangeKind.thisMonth), march);
      expect(
        of(RangeKind.lastMonth),
        Period(DateTime(2027, 2), DateTime(2027, 2, 28)),
      );
      expect(of(RangeKind.thisQuarter).from, DateTime(2027));
      expect(of(RangeKind.thisYear).from, DateTime(2027));
      expect(of(RangeKind.last12Months).from, DateTime(2026, 4));
      expect(of(RangeKind.allTime), Period(today, today));
      expect(of(RangeKind.custom), of(RangeKind.last30));
      expect(
        periodOf(RangeKind.allTime, today, first: DateTime(2025, 5, 6)).from,
        DateTime(2025, 5, 6),
      );
    });

    test('is compared with the same length before it, or a year ago', () {
      Period? before(RangeKind kind, [CompareWith? with_]) =>
          comparedWith(of(kind), kind, with_ ?? CompareWith.previous);
      expect(
        before(RangeKind.last7),
        Period(DateTime(2027, 3, 18), DateTime(2027, 3, 24)),
      );
      // March has 31 days and February 28: it never runs into March.
      expect(
        before(RangeKind.thisMonth),
        Period(DateTime(2027, 2), DateTime(2027, 2, 28)),
      );
      expect(
        before(RangeKind.lastMonth),
        Period(DateTime(2027), DateTime(2027, 1, 31)),
      );
      expect(before(RangeKind.allTime), isNull);
      expect(before(RangeKind.last7, CompareWith.none), isNull);
      expect(
        before(RangeKind.thisMonth, CompareWith.lastYear),
        Period(DateTime(2026, 3), DateTime(2026, 3, 31)),
      );
      expect(plusYears(DateTime(2028, 2, 29), -1), DateTime(2027, 2, 28));
    });
  });

  test('a view is its address, and back', () {
    const views = [
      ReportView(),
      ReportView(report: Report.leads, group: LeadGroup.skill),
      ReportView(
        report: Report.forecast,
        days: 90,
        filters: Filters(clients: {'a', 'b'}),
      ),
      ReportView(
        kind: RangeKind.thisYear,
        compare: CompareWith.lastYear,
        rulesOfToday: true,
        currency: 'EUR',
        filters: Filters(origins: {'Up & work', ''}, members: {''}),
      ),
    ];
    for (final view in [
      ...views,
      ReportView(kind: RangeKind.custom, chosen: march),
      ReportView(report: Report.week, week: DateTime(2027, 3, 8)),
    ]) {
      final uri = Uri.parse(view.path);
      final report = uri.pathSegments.length > 1 ? uri.pathSegments[1] : null;
      expect(ReportView.of(report, uri).path, view.path);
    }
    // Words that nobody could choose fall back to the usual.
    final odd = ReportView.of(
      'nothing',
      Uri.parse('/analytics/nothing?period=custom&with=x&days=7'),
    );
    expect(odd.path, '/analytics');
    // The two days in either order.
    expect(
      ReportView.of(
        null,
        Uri.parse('/analytics?period=custom&from=2027-03-31&to=2027-03-01'),
      ).chosen,
      march,
    );
  });

  group('leads', () {
    test('the funnel counts how far each lead came', () {
      final b = books(
        leads: [
          lead('new', stage: 'fresh'),
          lead('talking'),
          lead('sent', stage: 'proposalSent'),
          lead('gone', stage: 'dismissed'),
          lead(
            'lost',
            stage: 'lost',
            more: {
              'furthest': 'proposalSent',
              'closed_at': '2027-03-09T09:00:00',
            },
          ),
          lead('won', stage: 'won', more: {'closed_at': '2027-03-10T09:00:00'}),
          lead('old', more: {'created_at': '2027-02-27T09:00:00'}),
        ],
      );
      final funnel = b.funnel(march).values.map((c) => c.n);
      expect(funnel, [6, 4, 3, 1]);
      expect(b.stillOpen(march).n, 3);
      expect(b.captured(march).n, 6);
      expect(b.firstDay, DateTime(2027, 2, 27));
    });

    test('a rate needs ten and an average three', () {
      final nine = books(leads: closed('Upwork', 3, 6));
      expect(nine.winRate(march).enough, isFalse);
      final ten = books(leads: closed('Upwork', 3, 7));
      expect(ten.winRate(march).enough, isTrue);
      expect(ten.winRate(march).percent, 30);
      expect(ten.dealSize(march).value.single.$2, const Money(20000, 'USD'));
      expect(books(leads: closed('A', 2, 0)).dealSize(march).enough, isFalse);
      expect(ten.wonValue(march).of('USD'), 60000);
    });

    test('the best origin, and the closest where none has enough', () {
      final b = books(
        leads: [
          ...closed('A', 2, 8),
          ...closed('B', 5, 5),
          ...closed('C', 3, 0),
        ],
      );
      final best = b.best(march, LeadGroup.origin);
      expect((best.best, best.rate!.percent), ('B', 50));
      final few = books(leads: [...closed('A', 1, 1), ...closed('C', 3, 0)])
          .best(march, LeadGroup.origin);
      expect((few.best, few.closest, few.most), (null, 'C', 3));
      final none = books(leads: closed('A', 0, 10))
          .best(march, LeadGroup.origin);
      expect((none.best, none.rate!.percent), (null, 0));
      expect(books().best(march, LeadGroup.origin).closest, isNull);
    });

    test('leads of the last seven days may still answer', () {
      LeadLine at(String id, String day, {bool answered = false}) => lead(
        id,
        more: {
          'contacted_at': '${day}T10:00:00',
          if (answered) 'replied_at': '${day}T18:00:00',
        },
      );
      final share = books(
        leads: [
          at('a', '2027-03-10', answered: true),
          at('b', '2027-03-24'),
          at('c', '2027-03-25'),
        ],
      ).replyRate(march);
      expect((share.part.length, share.of), (1, 2));
    });

    test('time to first contact is the middle value, without imports', () {
      LeadLine after(String id, int minutes, [String source = 'email']) => lead(
        id,
        more: {
          'source': source,
          'contacted_at': DateTime(2027, 3, 1, 9, minutes).toIso8601String(),
        },
      );
      final b = books(
        leads: [
          after('a', 10), after('b', 50), after('c', 3000), //
          after('d', 1, 'import'),
        ],
      );
      expect(b.response(march).value, const Duration(minutes: 50));
      expect(b.answeredWithin(march, const Duration(hours: 1)).n, 2);
      expect(b.importedContacted(march), 1);
    });

    test('the score helps when higher bands win more often', () {
      ScoreCheck check(List<LeadLine> leads) =>
          Books.scoreCheck(books(leads: leads).winsByBand(march));
      expect(check(closed('A', 5, 5, score: 90)), ScoreCheck.tooFew);
      expect(
        check([
          ...closed('A', 5, 5, score: 90),
          ...closed('B', 1, 9, score: 45),
        ]),
        ScoreCheck.helps,
      );
      expect(
        check([
          ...closed('A', 1, 9, score: 90),
          ...closed('B', 5, 5, score: 45),
        ]),
        ScoreCheck.doesNot,
      );
    });

    test('groups and filters', () {
      final b = books(
        leads: [
          lead('a', skills: ['Dart', 'Go'], more: {'relationship': 'referral'}),
          lead('b', skills: ['Dart'], score: 90),
          lead('c', more: {'marketplace': 'Upwork', 'assigned_to': 'ben'}),
        ],
      );
      expect(
        [
          for (final (key, n) in b.capturedBy(march, LeadGroup.skill))
            (key, n.n),
        ],
        [('Dart', 2), ('', 1), ('Go', 1)],
      );
      expect(
        [for (final g in b.byGroup(march, LeadGroup.band)) g.key],
        ['hot', 'mild'],
      );
      for (final (filters, left) in const [
        (Filters(origins: {'referral'}), 1),
        (Filters(origins: {''}), 1),
        (Filters(skills: {'Dart'}), 2),
        (Filters(bands: {'hot'}), 1),
        (Filters(sources: {'email'}), 0),
        (Filters(members: {'ben'}), 1),
        (Filters(members: {''}), 2),
      ]) {
        expect(b.where(filters).captured(march).n, left);
      }
    });
  });

  group('costs', () {
    test('per win, when it can be told', () {
      final won = closed('Upwork', 3, 0);
      PerOne per(List<Cost> costs, [List<LeadLine>? leads]) =>
          books(leads: leads ?? won, costs: costs).costPerWin(march);
      expect(per([cost(3000), cost(1500)]).value, const Money(1500, 'USD'));
      expect(per([]).why, NoRate.noCosts);
      expect(per([cost(1), cost(1, currency: 'EUR')]).why, NoRate.currencies);
      expect(per([cost(1)], closed('A', 2, 0)).why, NoRate.few);
    });

    test('by origin, with the costs of all at the end', () {
      final rows = books(
        leads: closed('Upwork', 3, 1),
        costs: [
          cost(500),
          cost(900, origin: 'Upwork'),
        ],
      ).costsByOrigin(march);
      expect(rows.map((r) => r.origin), ['Upwork', '']);
      expect(rows.first.cost.value, const Money(300, 'USD'));
      expect(rows.first.captured.n, 4);
    });
  });

  group('money', () {
    test('refunds count against, write-offs not at all', () {
      final b = books(
        papers: [
          invoice('a', status: 'paid', more: {'paid_on': '2027-03-15'}),
          invoice('b', more: {'paid_minor': 40000}),
          invoice('draft', status: 'draft'),
          invoice('void', status: 'cancelled'),
        ],
        payments: [
          payment('a', 'payment', 100000, '2027-03-15'),
          payment('b', 'payment', 40000, '2027-03-16'),
          payment('b', 'refund', 10000, '2027-03-17'),
          payment('b', 'writeOff', 5000, '2027-03-17'),
          payment('b', 'payment', 1, '2027-04-02'),
        ],
      );
      expect(b.invoiced(march).of('USD'), 200000);
      expect(b.paid(march).of('USD'), 130000);
      expect(b.outstanding().of('USD'), 60000);
      expect(b.outstanding(late: true).of('USD'), 60000);
      expect(b.outstanding(late: false).refs, isEmpty);
      expect(b.stillUnpaid(march).of('USD'), 60000);
      final client = b.moneyByClient(march, 'USD').single;
      expect((client.client, client.paid.of('USD')), ('Acme', 130000));
      expect(b.currencies(march, 'EUR'), ['USD']);
    });

    test('age of what is late', () {
      final ages = books(
        papers: [
          for (final (id, due) in [
            ('a', '2027-03-30'),
            ('b', '2027-03-24'),
            ('c', '2027-03-23'),
            ('d', '2027-02-28'),
            ('e', '2027-01-01'),
          ])
            invoice(id, due: due),
        ],
      ).lateByAge();
      expect(ages.values.map((s) => s.refs.length), [2, 1, 1, 1]);
    });

    test('days to payment and paid late', () {
      final b = books(
        papers: [
          for (final (i, on) in [
            '2027-03-10', '2027-03-15', '2027-03-25', //
          ].indexed)
            invoice('p$i', status: 'paid', more: {'paid_on': on}),
        ],
        payments: [
          for (var i = 0; i < 3; i++)
            payment('p$i', 'payment', 100000, '2027-03-10'),
        ],
      );
      expect(b.daysToPay(march).value, closeTo(35 / 3, 0.01));
      expect(b.paidLate(march).part.length, 1);
    });

    test('months are cut to the period', () {
      final months = Books.months(
        Period(DateTime(2027, 1, 20), DateTime(2027, 3, 5)),
      );
      expect(months.map((m) => m.days), [12, 28, 5]);
    });
  });

  test('an hour is worth the invoices of the project over all its hours', () {
    TimeEntry entry(String id, String day, int hours, {bool billable = true}) =>
        TimeEntry.of(
          _record(id, {
            'project_id': 'p',
            'day': day,
            'started_at': '${day}T09:00:00',
            'ended_at': '${day}T${9 + hours}:00:00',
            'billable': billable,
            'note': '',
          }),
        );
    final project = Project.of(
      _record('p', {
        'name': 'Site',
        'client_id': 'c1',
        'status': 'active',
        'currency': 'USD',
      }),
    );
    final b = books(
      projects: [project],
      papers: [
        invoice('a', more: {'project_id': 'p'}),
      ],
      times: [
        entry('1', '2027-02-10', 6),
        entry('2', '2027-03-10', 3),
        entry('3', '2027-03-11', 1, billable: false),
      ],
    );
    expect(b.hours(march).value, const Duration(hours: 4));
    expect(b.hours(march, billable: true).value, const Duration(hours: 3));
    final row = b.timeByProject(march).single;
    expect(row.rate.value, const Money(10000, 'USD'));
    expect(b.hourlyRates(march), [const Money(10000, 'USD')]);
    expect(b.hourlyRates(march, client: 'Nobody'), isEmpty);
    expect(
      books(
        projects: [project],
        times: [entry('1', '2027-03-10', 3)],
      ).timeByProject(march).single.rate.why,
      NoRate.noInvoice,
    );
  });

  test('the forecast adds up records and nothing else', () {
    final b = books(
      papers: [
        invoice('late'),
        invoice('due', due: '2027-04-10', price: 20000),
        invoice('later', due: '2027-06-30', price: 5000),
      ],
      schedules: [
        Schedule.of(
          _record('s', {
            'client_id': 'c1',
            'name': 'Care',
            'currency': 'USD',
            'content': _content(3000),
            'every': 'month',
            'first_on': '2027-03-02',
            'next_on': '2027-04-02',
            'is_on': true,
          }),
        ),
      ],
      projects: [
        Project.of(
          _record('p', {
            'name': 'Site',
            'client_id': 'c1',
            'status': 'active',
            'currency': 'USD',
            'milestones': [
              {'id': 'a', 'name': 'One', 'minor': 700, 'due_on': '2027-03-20'},
              {'id': 'b', 'name': 'Two', 'minor': 800},
              {
                'id': 'c',
                'name': 'Billed',
                'minor': 900,
                'due_on': '2027-04-01',
                'paper_id': 'due',
              },
            ],
          }),
        ),
      ],
    );
    final month = b.forecast(30).single;
    expect(month.total.minor, 100000 + 20000 + 3000 + 700);
    expect(month.sum(month.later).minor, 5000);
    expect(month.sum(month.noDate).minor, 800);
    expect(
      month.steps.fold(0, (sum, s) => sum + s.$2.minor + s.$3.minor),
      month.total.minor,
    );
    expect(b.forecast(90).single.recurring, hasLength(3));
    expect(b.forecast(90).single.steps, hasLength(3));
    expect(b.where(const Filters(clients: {'other'})).forecast(30), isEmpty);
  });

  test('what the app did by itself', () {
    Done done(String id, String what, {String by = '', String? undone}) =>
        Done.of(
          _record(id, {
            'what': what,
            'facts': <String, Object?>{'title': id},
            'by_name': by,
            'undone_at': undone,
          }),
        );
    Approval asked(String id, String state, String? at) => Approval.of(
      _record(id, {
        'title': id,
        'state': state,
        'answered_at': at,
        'done_at': at,
      }),
    );
    final b = books(
      done: [
        done('a', 'emailSent', by: 'After a proposal'),
        done('b', 'emailSent', by: 'After a proposal'),
        done('c', 'dismissed', undone: '2027-03-05T09:00:00'),
      ],
      approvals: [asked('w', 'waiting', null)],
    );
    expect(b.automatic(march).n, 3);
    expect(b.undone(march).n, 1);
    expect(b.sentBy(march).single.sent.n, 2);
    expect(b.doneByGroup(march)[DoneGroup.sorted]!.n, 1);
    expect(b.prepared(march).n, 1);
    expect(b.answered(march, 'done').n, 0);
    expect(b.oldestWait, isNotNull);
  });
}
