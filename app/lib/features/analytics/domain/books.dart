import 'package:flutter/foundation.dart';
import 'package:lead_engine/lead_engine.dart' show LeadSource, Relationship;
import 'package:tapish/core/design/components/status.dart' show LeadStage;
import 'package:tapish/core/design/theme.dart' show HeatBand;
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/features/analytics/domain/figure.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/projects/domain/project.dart';

/// What a person spent to find work. Nobody else ever fills it in.
@immutable
class Cost {
  const Cost(this.id, this.fields, {this.waiting = false});

  factory Cost.of(LocalRecord record) =>
      Cost(record.id, record.fields, waiting: record.waiting);

  final String id;
  final Map<String, Object?> fields;
  final bool waiting;

  Money get amount =>
      Money((fields['minor']! as num).toInt(), fields['currency']! as String);
  DateTime get day => DateTime.parse(fields['spent_on']! as String);

  /// Empty for a cost of all origins.
  String get origin => fields['origin'] as String? ?? '';
  String get note => fields['note'] as String? ?? '';
  String? get by => fields['created_by'] as String?;
}

/// A lead with what a report has to know of it.
@immutable
class LeadLine {
  const LeadLine(this.lead, this.score, this.skills);

  final MyLead lead;

  /// With the rules of today.
  final int score;

  /// Those of the profile that it asks for.
  final List<String> skills;

  /// Where the client is from: a marketplace by its name, else how they came.
  /// Empty when nobody said.
  String get origin =>
      lead.marketplace ??
      switch (lead.relationship) {
        null || Relationship.notSure => '',
        final how => how.name,
      };

  /// The score it had when the person decided about it.
  int get decidedScore => lead.decidedScore ?? score;
  HeatBand band({required bool today}) =>
      HeatBand.of(today ? score : decidedScore);
  bool get decided =>
      lead.stage == LeadStage.won || lead.stage == LeadStage.lost;

  Ref ref({DateTime? day, Money? money, Duration? time}) => Ref(
    RefKind.lead,
    lead.id,
    lead.title,
    day: day,
    money: money,
    time: time,
  );
}

/// How the leads of a table are grouped.
enum LeadGroup { source, origin, skill, band }

/// What is chosen in ANA-07. An empty set stands for all.
@immutable
class Filters {
  const Filters({
    this.sources = const {},
    this.origins = const {},
    this.bands = const {},
    this.skills = const {},
    this.clients = const {},
    this.members = const {},
  });

  final Set<String> sources;
  final Set<String> origins;
  final Set<String> bands;
  final Set<String> skills;
  final Set<String> clients;
  final Set<String> members;

  int get count => [
    sources, origins, bands, skills, clients, members, //
  ].where((f) => f.isNotEmpty).length;

  static bool _in(Set<String> chosen, String? value) =>
      chosen.isEmpty || chosen.contains(value ?? '');

  bool lead(LeadLine l) =>
      _in(sources, l.lead.source.name) &&
      _in(origins, l.origin) &&
      _in(bands, l.band(today: false).name) &&
      (skills.isEmpty || l.skills.any(skills.contains)) &&
      _in(clients, l.lead.clientId) &&
      _in(members, l.lead.assignedTo);
}

/// One row of "Results by group".
@immutable
class GroupRow {
  const GroupRow({
    required this.key,
    required this.captured,
    required this.contacted,
    required this.replied,
    required this.won,
    required this.lost,
    required this.winRate,
    required this.response,
    required this.deal,
  });

  final String key;
  final Count captured;
  final Count contacted;
  final Share replied;
  final Count won;
  final Count lost;
  final Share winRate;
  final Typical response;
  final MeanMoney deal;
}

enum FunnelStep { captured, contacted, proposalSent, won }

/// "Is the score helping?"
enum ScoreCheck { tooFew, helps, doesNot }

enum LateBy { week, month, twoMonths, more }

/// What Tapish did by itself, in the groups of ANA-10.
enum DoneGroup {
  sorted({'moved', 'tagged', 'dismissed'}),
  prepared({'taskMade', 'asked', 'documentMade'}),
  sent({'emailSent', 'documentSent'}),
  followUps({'sequenceStarted', 'followUpsStopped', 'followUpsFinished'}),
  told({'notified', 'booked'}),
  failed({'failed'});

  const DoneGroup(this.kinds);

  final Set<String> kinds;
}

/// All records of a workspace, and every number a report shows. The rules are
/// in docs/prd/06_analytics_assistant_admin_platform.md, section 4.1.
@immutable
class Books {
  const Books({
    required this.now,
    required this.dayOf,
    this.leads = const [],
    this.clients = const [],
    this.papers = const [],
    this.payments = const [],
    this.schedules = const [],
    this.projects = const [],
    this.times = const [],
    this.costs = const [],
    this.done = const [],
    this.approvals = const [],
    this.waiting = 0,
    this.filters = const Filters(),
  });

  final DateTime now;

  /// The day of a moment where the workspace is.
  final DateTime Function(DateTime at) dayOf;
  final List<LeadLine> leads;
  final List<Client> clients;
  final List<Paper> papers;
  final List<Payment> payments;
  final List<Schedule> schedules;
  final List<Project> projects;
  final List<TimeEntry> times;
  final List<Cost> costs;
  final List<Done> done;
  final List<Approval> approvals;

  /// Everything that waits for a yes, with emails and contracts.
  final int waiting;
  final Filters filters;

  DateTime get today => dayOf(now);

  Books where(Filters filters) => Books(
    now: now,
    dayOf: dayOf,
    leads: leads,
    clients: clients,
    papers: papers,
    payments: payments,
    schedules: schedules,
    projects: projects,
    times: times,
    costs: costs,
    done: done,
    approvals: approvals,
    waiting: waiting,
    filters: filters,
  );

  /// The day of the first record of any kind.
  DateTime? get firstDay {
    final days = [
      for (final l in leads) dayOf(l.lead.addedAt),
      for (final p in papers) ?p.issuedOn,
      for (final p in payments) p.paidOn,
      for (final t in times) t.day,
      for (final c in costs) c.day,
    ];
    return days.isEmpty ? null : days.reduce((a, b) => a.isBefore(b) ? a : b);
  }

  // Leads --------------------------------------------------------------------

  Iterable<LeadLine> get _leads => leads.where(filters.lead);
  bool _on(Period p, DateTime? at) => at != null && p.has(dayOf(at));

  static int _rank(LeadStage stage) => switch (stage) {
    LeadStage.contacted => 1,
    LeadStage.proposalSent => 2,
    LeadStage.negotiating => 3,
    LeadStage.won => 4,
    _ => 0,
  };

  List<LeadLine> _captured(Period p) => [
    for (final l in _leads)
      if (_on(p, l.lead.addedAt)) l,
  ];
  static List<Ref> _refs(Iterable<LeadLine> all) => [
    for (final l in all) l.ref(day: l.lead.addedAt.toLocal()),
  ];

  Count captured(Period p) => Count(_refs(_captured(p)));

  Map<FunnelStep, Count> funnel(Period p) {
    final all = _captured(p);
    Iterable<LeadLine> from(int rank) =>
        all.where((l) => _rank(l.lead.furthest) >= rank);
    return {
      FunnelStep.captured: Count(_refs(all)),
      FunnelStep.contacted: Count(_refs(from(1))),
      FunnelStep.proposalSent: Count(_refs(from(2))),
      FunnelStep.won: Count(
        _refs(all.where((l) => l.lead.stage == LeadStage.won)),
      ),
    };
  }

  Count stillOpen(Period p) => Count(
    _refs(
      _captured(p)
          .where((l) => !l.decided && l.lead.stage != LeadStage.dismissed),
    ),
  );

  Iterable<LeadLine> _contacted(Period p) =>
      _leads.where((l) => _on(p, l.lead.contactedAt));
  Count contacted(Period p) => Count(_refs(_contacted(p)));

  static Share _share(
    Iterable<LeadLine> all,
    bool Function(LeadLine lead) isPart,
  ) => Share(_refs(all.where(isPart)), _refs(all));

  /// Leads of the last seven days still have time to answer.
  Share replyRate(Period p) {
    final line = plusDays(today, -7);
    return _share(
      _contacted(p).where((l) => !dayOf(l.lead.contactedAt!).isAfter(line)),
      (l) => l.lead.repliedAt != null,
    );
  }

  Iterable<LeadLine> _closed(Period p) =>
      _leads.where((l) => l.decided && _on(p, l.lead.closedAt));
  Iterable<LeadLine> _won(Period p) =>
      _closed(p).where((l) => l.lead.stage == LeadStage.won);
  Count won(Period p) => Count(_refs(_won(p)));
  Count lost(Period p) =>
      Count(_refs(_closed(p).where((l) => l.lead.stage == LeadStage.lost)));
  static Share _rate(Iterable<LeadLine> closed) =>
      _share(closed, (l) => l.lead.stage == LeadStage.won);
  Share winRate(Period p) => _rate(_closed(p));

  static Iterable<(Ref, Money)> _values(Iterable<LeadLine> won) => [
    for (final l in won)
      if (l.lead.wonValue ?? l.lead.value case final value?)
        (l.ref(money: value), value),
  ];
  Sums wonValue(Period p) => Sums(_values(_won(p)));
  MeanMoney dealSize(Period p) => MeanMoney(_values(_won(p)));

  static Typical _response(Iterable<LeadLine> contacted) => Typical([
    for (final l in contacted)
      if (l.lead.source != LeadSource.import)
        if (l.lead.contactedAt!.difference(l.lead.addedAt) case final time
            when !time.isNegative)
          (l.ref(time: time), time),
  ]);
  Typical response(Period p) => _response(_contacted(p));
  Count answeredWithin(Period p, Duration most) => Count([
    for (final ref in response(p).refs)
      if (ref.time! <= most) ref,
  ]);

  /// Leads that were imported, which have no time of arrival.
  int importedContacted(Period p) =>
      _contacted(p).where((l) => l.lead.source == LeadSource.import).length;

  static List<String> _keys(
    LeadLine l,
    LeadGroup group, {
    bool today = false,
  }) => switch (group) {
    LeadGroup.source => [l.lead.source.name],
    LeadGroup.origin => [l.origin],
    LeadGroup.skill => l.skills.isEmpty ? const [''] : l.skills,
    LeadGroup.band => [l.band(today: today).name],
  };

  static Map<String, List<LeadLine>> _by(
    Iterable<LeadLine> all,
    LeadGroup group, {
    bool today = false,
  }) {
    final groups = <String, List<LeadLine>>{};
    for (final l in all) {
      for (final key in _keys(l, group, today: today)) {
        (groups[key] ??= []).add(l);
      }
    }
    return groups;
  }

  /// The largest group first; bands from hot to cold.
  List<(String, Count)> capturedBy(Period p, LeadGroup group) => [
    for (final MapEntry(:key, :value) in _by(_captured(p), group).entries)
      (key, Count(_refs(value))),
  ]..sort((a, b) => _order(group, a.$1, a.$2.n, b.$1, b.$2.n));

  static int _order(LeadGroup group, String a, int m, String b, int n) =>
      group == LeadGroup.band
      ? HeatBand.values.byName(b).index - HeatBand.values.byName(a).index
      : m != n
      ? n - m
      : a.compareTo(b);

  List<GroupRow> byGroup(Period p, LeadGroup group) {
    final captured = _by(_captured(p), group);
    final contacted = _by(_contacted(p), group);
    final closed = _by(_closed(p), group);
    final line = plusDays(today, -7);
    return [
      for (final key in {...captured.keys, ...contacted.keys, ...closed.keys})
        GroupRow(
          key: key,
          captured: Count(_refs(captured[key] ?? const [])),
          contacted: Count(_refs(contacted[key] ?? const [])),
          replied: _share(
            (contacted[key] ?? const <LeadLine>[]).where(
              (l) => !dayOf(l.lead.contactedAt!).isAfter(line),
            ),
            (l) => l.lead.repliedAt != null,
          ),
          won: Count(
            _refs(
              (closed[key] ?? const <LeadLine>[]).where(
                (l) => l.lead.stage == LeadStage.won,
              ),
            ),
          ),
          lost: Count(
            _refs(
              (closed[key] ?? const <LeadLine>[]).where(
                (l) => l.lead.stage == LeadStage.lost,
              ),
            ),
          ),
          winRate: _rate(closed[key] ?? const []),
          response: _response(contacted[key] ?? const []),
          deal: MeanMoney(
            _values(
              (closed[key] ?? const <LeadLine>[]).where(
                (l) => l.lead.stage == LeadStage.won,
              ),
            ),
          ),
        ),
    ]..sort((a, b) => _order(group, a.key, a.captured.n, b.key, b.captured.n));
  }

  /// The group that wins most often, and the one that is closest to being
  /// counted when none is.
  ({String? best, Share? rate, String? closest, int most}) best(
    Period p,
    LeadGroup group,
  ) {
    final groups = [
      for (final MapEntry(:key, :value) in _by(_closed(p), group).entries)
        if (key.isNotEmpty) (key, _rate(value)),
    ];
    final usable = groups.where((g) => g.$2.enough).toList()
      ..sort(
        (a, b) => a.$2.value != b.$2.value
            ? b.$2.value.compareTo(a.$2.value)
            : a.$2.part.length != b.$2.part.length
            ? b.$2.part.length - a.$2.part.length
            : a.$1.compareTo(b.$1),
      );
    if (usable.isNotEmpty) {
      final top = usable.first;
      return top.$2.part.isEmpty
          ? (best: null, rate: top.$2, closest: null, most: 0)
          : (best: top.$1, rate: top.$2, closest: null, most: 0);
    }
    groups.sort(
      (a, b) => a.$2.of != b.$2.of ? b.$2.of - a.$2.of : a.$1.compareTo(b.$1),
    );
    return (
      best: null,
      rate: null,
      closest: groups.firstOrNull?.$1,
      most: groups.firstOrNull?.$2.of ?? 0,
    );
  }

  /// The win rate of each band, from hot to cold.
  Map<HeatBand, Share> winsByBand(Period p, {bool today = false}) {
    final groups = _by(_closed(p), LeadGroup.band, today: today);
    return {
      for (final band in HeatBand.values.reversed)
        band: _rate(groups[band.name] ?? const []),
    };
  }

  static ScoreCheck scoreCheck(Map<HeatBand, Share> bands) {
    final usable = [
      for (final band in HeatBand.values)
        if (bands[band] case final share? when share.enough) share.value,
    ];
    if (usable.length < 2) return ScoreCheck.tooFew;
    var higher = false;
    for (var i = 1; i < usable.length; i++) {
      if (usable[i] < usable[i - 1]) return ScoreCheck.doesNot;
      if (usable[i] > usable[i - 1]) higher = true;
    }
    return higher ? ScoreCheck.helps : ScoreCheck.doesNot;
  }

  // Costs --------------------------------------------------------------------

  Iterable<Cost> _costs(Period p) => costs.where(
    (c) =>
        p.has(c.day) &&
        (filters.origins.isEmpty || filters.origins.contains(c.origin)) &&
        (filters.members.isEmpty || filters.members.contains(c.by)),
  );
  static Sums _spent(Iterable<Cost> costs) => Sums([
    for (final c in costs)
      (
        Ref(
          RefKind.cost,
          c.id,
          c.note.isEmpty ? c.origin : c.note,
          day: c.day,
          money: c.amount,
        ),
        c.amount,
      ),
  ]);
  Sums spent(Period p) => _spent(_costs(p));

  static PerOne _perWin(Sums spent, Count wins) => PerOne(
    [...spent.refs, ...wins.refs],
    why: spent.refs.isEmpty
        ? NoRate.noCosts
        : spent.money.length > 1
        ? NoRate.currencies
        : wins.n < averageNeeds
        ? NoRate.few
        : null,
    value: spent.money.length == 1 && wins.n >= averageNeeds
        ? Money(
            (spent.money.single.minor / wins.n).round(),
            spent.money.single.currency,
          )
        : null,
  );
  PerOne costPerWin(Period p) => _perWin(spent(p), won(p));

  /// Each origin that cost or brought something; the costs of all last.
  List<({String origin, Sums spent, Count captured, Count won, PerOne cost})>
  costsByOrigin(Period p) {
    final spent = <String, List<Cost>>{};
    for (final c in _costs(p)) {
      (spent[c.origin] ??= []).add(c);
    }
    final captured = _by(_captured(p), LeadGroup.origin);
    final won = _by(_won(p), LeadGroup.origin);
    final names = {...spent.keys, ...captured.keys, ...won.keys}..remove('');
    final rows =
        [
          for (final name in names)
            () {
              final sum = _spent(spent[name] ?? const []);
              final wins = Count(_refs(won[name] ?? const []));
              return (
                origin: name,
                spent: sum,
                captured: Count(_refs(captured[name] ?? const [])),
                won: wins,
                cost: _perWin(sum, wins),
              );
            }(),
        ]..sort(
          (a, b) => a.captured.n != b.captured.n
              ? b.captured.n - a.captured.n
              : a.origin.compareTo(b.origin),
        );
    final general = spent[''];
    return [
      ...rows,
      if (general != null)
        (
          origin: '',
          spent: _spent(general),
          captured: const Count([]),
          won: const Count([]),
          cost: const PerOne([], why: NoRate.few),
        ),
    ];
  }

  // Proposals ----------------------------------------------------------------

  bool _paper(Paper p) =>
      (filters.clients.isEmpty || filters.clients.contains(p.clientId)) &&
      (filters.members.isEmpty ||
          filters.members.contains(p.fields['created_by']));
  static Ref _paperRef(Paper p, {DateTime? day, Money? money}) => Ref(
    RefKind.paper,
    p.id,
    [?p.number, if (p.title.isNotEmpty) p.title].join(' · '),
    day: day,
    money: money,
  );

  Iterable<Paper> _proposals(Period p) => papers.where(
    (x) =>
        x.kind == PaperKind.proposal &&
        _paper(x) &&
        _on(p, x.firstSentAt ?? x.sentAt),
  );
  Count proposals(Period p, {Set<PaperStatus>? only, bool viewed = false}) =>
      Count([
        for (final x in _proposals(p))
          if (only == null || only.contains(x.status))
            if (!viewed || x.viewedAt != null)
              _paperRef(x, day: (x.firstSentAt ?? x.sentAt)!.toLocal()),
      ]);
  Share viewRate(Period p) =>
      Share(proposals(p, viewed: true).refs, proposals(p).refs);
  Share acceptRate(Period p) => Share(
    proposals(p, only: const {PaperStatus.accepted}).refs,
    proposals(p).refs,
  );
  Typical timeToView(Period p) => _until(_proposals(p), (x) => x.viewedAt);
  Typical timeToAccept(Period p) => _until(
    _proposals(p).where((x) => x.status == PaperStatus.accepted),
    (x) => x.answeredAt,
  );
  static Typical _until(
    Iterable<Paper> all,
    DateTime? Function(Paper paper) end,
  ) => Typical([
    for (final x in all)
      if (end(x) case final at?)
        if (at.difference((x.firstSentAt ?? x.sentAt)!) case final time
            when !time.isNegative)
          (Ref(RefKind.paper, x.id, _paperRef(x).title, time: time), time),
  ]);

  // Money --------------------------------------------------------------------

  static bool issued(Paper p) =>
      p.kind == PaperKind.invoice &&
      p.status != PaperStatus.draft &&
      p.status != PaperStatus.cancelled;
  Iterable<Paper> get _issued => papers.where((p) => issued(p) && _paper(p));
  Iterable<Paper> _issuedIn(Period p) =>
      _issued.where((x) => x.issuedOn != null && p.has(x.issuedOn!));
  static Sums _totals(Iterable<Paper> all, {bool balance = false}) => Sums([
    for (final p in all)
      if (balance ? p.balance : p.amount case final money)
        (
          _paperRef(p, day: balance ? p.endsOn : p.issuedOn, money: money),
          money,
        ),
  ]);
  Sums invoiced(Period p) => _totals(_issuedIn(p));

  Iterable<(Ref, Money, Paper)> _received(Period p) sync* {
    final byId = {for (final x in _issued) x.id: x};
    for (final x in payments) {
      final paper = byId[x.paperId];
      if (paper == null || x.kind == PaymentKind.writeOff) continue;
      if (!p.has(x.paidOn)) continue;
      final money = Money(
        x.kind == PaymentKind.refund ? -x.minor : x.minor,
        paper.currency,
      );
      yield (_paperRef(paper, day: x.paidOn, money: money), money, paper);
    }
  }

  Sums paid(Period p) =>
      Sums([for (final (ref, money, _) in _received(p)) (ref, money)]);

  Iterable<Paper> get _open => _issued.where((p) => p.isOut);
  Sums outstanding({bool? late}) => _totals(
    _open.where((p) => late == null || p.isLate(today) == late),
    balance: true,
  );
  Map<LateBy, Sums> lateByAge() {
    final groups = <LateBy, List<Paper>>{for (final l in LateBy.values) l: []};
    for (final p in _open.where((p) => p.isLate(today))) {
      final days = dayNumber(today) - dayNumber(p.endsOn!);
      groups[switch (days) {
            <= 7 => LateBy.week,
            <= 30 => LateBy.month,
            <= 60 => LateBy.twoMonths,
            _ => LateBy.more,
          }]!
          .add(p);
    }
    return groups.map((key, all) => MapEntry(key, _totals(all, balance: true)));
  }

  Iterable<Paper> _settled(Period p) {
    final withMoney = {
      for (final x in payments)
        if (x.kind == PaymentKind.payment) x.paperId,
    };
    return _issued.where(
      (x) =>
          x.status == PaperStatus.paid &&
          x.paidOn != null &&
          x.issuedOn != null &&
          p.has(x.paidOn!) &&
          withMoney.contains(x.id),
    );
  }

  static MeanDays _daysToPay(Iterable<Paper> all) => MeanDays([
    for (final p in all)
      (
        _paperRef(p, day: p.paidOn),
        dayNumber(p.paidOn!) - dayNumber(p.issuedOn!),
      ),
  ]);
  MeanDays daysToPay(Period p, {String? currency}) => _daysToPay(
    _settled(p).where((x) => currency == null || x.currency == currency),
  );
  Share paidLate(Period p, {String? currency}) {
    final all = _settled(p)
        .where((x) => currency == null || x.currency == currency);
    return Share(
      [
        for (final x in all)
          if (x.endsOn != null && x.paidOn!.isAfter(x.endsOn!)) _paperRef(x),
      ],
      [for (final x in all) _paperRef(x)],
    );
  }

  /// The currencies of the invoices: the workspace's own first when it has
  /// one, then the one with the most invoices.
  List<String> currencies(Period p, String own) {
    final counts = <String, int>{};
    for (final x in _issued) {
      counts[x.currency] = (counts[x.currency] ?? 0) + (_isIn(x, p) ? 1000 : 1);
    }
    return counts.keys.toList()..sort(
      (a, b) => a == own
          ? -1
          : b == own
          ? 1
          : counts[a] != counts[b]
          ? counts[b]! - counts[a]!
          : a.compareTo(b),
    );
  }

  static bool _isIn(Paper x, Period p) =>
      x.issuedOn != null && p.has(x.issuedOn!);

  /// The months of [p], each cut to it.
  static List<Period> months(Period p) => [
    for (
      var first = DateTime(p.from.year, p.from.month);
      !first.isAfter(p.to);
      first = DateTime(first.year, first.month + 1)
    )
      Period(
        first.isBefore(p.from) ? p.from : first,
        DateTime(first.year, first.month + 1, 0).isAfter(p.to)
            ? p.to
            : DateTime(first.year, first.month + 1, 0),
      ),
  ];

  Sums stillUnpaid(Period p) =>
      _totals(_issuedIn(p).where((x) => x.isOut), balance: true);

  List<({String client, Sums invoiced, Sums paid, Sums open, MeanDays days})>
  moneyByClient(Period p, String currency) {
    final received = _received(p).toList();
    final ids = {
      for (final x in _issuedIn(p)) x.clientId,
      for (final (_, _, x) in received) x.clientId,
      for (final x in _open) x.clientId,
    };
    final names = {for (final c in clients) c.id: c.name};
    final rows = [
      for (final id in ids)
        () {
          bool mine(Paper x) => x.clientId == id && x.currency == currency;
          return (
            client: names[id] ?? '',
            invoiced: _totals(_issuedIn(p).where(mine)),
            paid: Sums([
              for (final (ref, money, x) in received)
                if (mine(x)) (ref, money),
            ]),
            open: _totals(_open.where(mine), balance: true),
            days: _daysToPay(_settled(p).where(mine)),
          );
        }(),
    ];
    return rows
        .where(
          (r) =>
              r.invoiced.refs.isNotEmpty ||
              r.paid.refs.isNotEmpty ||
              r.open.refs.isNotEmpty,
        )
        .toList()
      ..sort((a, b) => b.invoiced.of(currency) - a.invoiced.of(currency));
  }

  /// The tax lines of the invoices, as the person wrote them.
  List<({String label, int rate, bool withheld, Sums sum})> taxes(
    Period p,
    String currency,
  ) {
    final groups = <(String, int, bool), List<(Ref, Money)>>{};
    for (final x in _issuedIn(p).where((x) => x.currency == currency)) {
      for (final tax in x.amounts.taxes) {
        final money = Money(tax.minor, currency);
        (groups[(tax.label, tax.rate, tax.withheld)] ??= []).add((
          _paperRef(x, day: x.issuedOn, money: money),
          money,
        ));
      }
    }
    return [
      for (final MapEntry(key: (label, rate, withheld), :value)
          in groups.entries)
        (label: label, rate: rate, withheld: withheld, sum: Sums(value)),
    ]..sort((a, b) => a.label.compareTo(b.label));
  }

  // Time ---------------------------------------------------------------------

  bool _ofClient(Project? p) =>
      filters.clients.isEmpty || filters.clients.contains(p?.clientId);

  Iterable<TimeEntry> get _times {
    final byId = {for (final p in projects) p.id: p};
    return times.where(
      (t) =>
          _ofClient(byId[t.projectId]) &&
          (filters.members.isEmpty ||
              filters.members.contains(t.fields['account_id'])),
    );
  }

  Hours _hours(Iterable<TimeEntry> all) {
    final names = {for (final p in projects) p.id: p.name};
    return Hours([
      for (final t in all)
        if (t.length(now) case final time)
          (
            Ref(
              RefKind.time,
              t.id,
              t.note.isEmpty ? names[t.projectId] ?? '' : t.note,
              day: t.day,
              time: time,
              target: t.projectId,
            ),
            time,
          ),
    ]);
  }

  Hours hours(Period p, {bool? billable}) => _hours(
    _times.where(
      (t) => p.has(t.day) && (billable == null || t.billable == billable),
    ),
  );

  /// What an hour of a project brought, over its whole life.
  PerOne _rateOf(Project project) {
    final hours = _hours(_times.where((t) => t.projectId == project.id));
    final invoices = _issued.where((p) => p.projectId == project.id);
    final sums = _beforeTax(invoices);
    final refs = [...sums.refs, ...hours.refs];
    if (sums.refs.isEmpty) return PerOne(refs, why: NoRate.noInvoice);
    if (hours.value < const Duration(hours: 1)) {
      return PerOne(refs, why: NoRate.noHours);
    }
    if (sums.money.length > 1) return PerOne(refs, why: NoRate.currencies);
    return PerOne(refs, value: _perHour(sums.money.single, hours.value));
  }

  static Sums _beforeTax(Iterable<Paper> invoices) => Sums([
    for (final p in invoices)
      if (Money(
            p.amounts.subtotal - p.amounts.discount - p.amounts.deducted,
            p.currency,
          )
          case final money)
        (_paperRef(p, day: p.issuedOn, money: money), money),
  ]);
  static Money _perHour(Money sum, Duration time) =>
      Money((sum.minor * 3600 / time.inSeconds).round(), sum.currency);

  List<
    ({
      Project project,
      String client,
      Hours now,
      Hours all,
      Sums sum,
      PerOne rate,
    })
  >
  timeByProject(Period p) {
    final names = {for (final c in clients) c.id: c.name};
    final worked = {
      for (final t in _times)
        if (p.has(t.day)) t.projectId,
    };
    return [
      for (final project in projects)
        if (worked.contains(project.id))
          (
            project: project,
            client: names[project.clientId] ?? '',
            now: _hours(
              _times.where((t) => t.projectId == project.id && p.has(t.day)),
            ),
            all: _hours(_times.where((t) => t.projectId == project.id)),
            sum: _beforeTax(_issued.where((x) => x.projectId == project.id)),
            rate: _rateOf(project),
          ),
    ]..sort((a, b) => b.now.value.compareTo(a.now.value));
  }

  /// The same over all projects that have a rate, for each currency.
  List<Money> hourlyRates(Period p, {String? client}) {
    final sums = <String, (int, Duration)>{};
    for (final row in timeByProject(p)) {
      if (row.rate.value == null) continue;
      if (client != null && row.client != client) continue;
      final money = row.sum.money.single;
      final (sum, time) = sums[money.currency] ?? (0, Duration.zero);
      sums[money.currency] = (sum + money.minor, time + row.all.value);
    }
    return [
      for (final MapEntry(key: currency, value: (sum, time)) in sums.entries)
        _perHour(Money(sum, currency), time),
    ];
  }

  // Forecast -----------------------------------------------------------------

  /// What is expected in the next [days] days, for each currency.
  List<Expected> forecast(int days) {
    final last = plusDays(today, days);
    final found = <String, Expected>{};
    Expected at(String currency) =>
        found[currency] ??= Expected(currency, today, last);
    for (final p in _open) {
      final due = p.endsOn ?? today;
      final ref = _paperRef(p, day: due, money: p.balance);
      final e = at(p.currency);
      if (p.isLate(today)) {
        e.late.add((ref, p.balance));
      } else if (due.isAfter(last)) {
        e.later.add((ref, p.balance));
      } else {
        e.due.add((ref, p.balance));
      }
    }
    for (final q in schedules.where((q) => q.isOn)) {
      if (filters.clients.isNotEmpty && !filters.clients.contains(q.clientId)) {
        continue;
      }
      if (filters.members.isNotEmpty) continue;
      for (
        var day = q.nextOn;
        !day.isAfter(last) && !(q.endsOn?.isBefore(day) ?? false);
        day = q.every.after(q.firstOn, day)
      ) {
        at(q.currency).recurring.add((
          Ref(RefKind.schedule, q.id, q.name, day: day, money: q.amount),
          q.amount,
        ));
      }
    }
    final issuedIds = {for (final p in papers.where(issued)) p.id};
    for (final p in projects) {
      if (p.status.isOver || p.currency == null || !_ofClient(p)) continue;
      if (filters.members.isNotEmpty) continue;
      for (final m in p.milestones) {
        final minor = m.minor;
        if (minor == null || minor <= 0 || issuedIds.contains(m.paperId)) {
          continue;
        }
        final due = m.dueOn;
        final money = Money(minor, p.currency!);
        final ref = Ref(
          RefKind.project,
          p.id,
          '${p.name} · ${m.name}',
          day: due != null && due.isBefore(today) ? today : due,
          money: money,
        );
        if (due == null) {
          at(p.currency!).noDate.add((ref, money));
        } else if (!due.isAfter(last)) {
          at(p.currency!).milestones.add((ref, money));
        }
      }
    }
    return found.values.toList()
      ..sort((a, b) => b.total.minor.compareTo(a.total.minor));
  }

  // Autopilot ----------------------------------------------------------------

  Iterable<Done> _done(Period p) {
    final byId = {for (final l in leads) l.lead.id: l};
    return done.where(
      (d) =>
          _on(p, d.at) &&
          (filters.clients.isEmpty || filters.clients.contains(d.clientId)) &&
          (filters.sources.isEmpty && filters.origins.isEmpty ||
              switch (byId[d.leadId]) {
                final lead? => filters.lead(lead),
                null => false,
              }),
    );
  }

  static Count _doneRefs(Iterable<Done> all) => Count([
    for (final d in all)
      Ref(RefKind.done, d.id, d.fact('title'), day: d.at, target: d.what),
  ]);
  Count automatic(Period p) => _doneRefs(_done(p));
  Map<DoneGroup, Count> doneByGroup(Period p) => {
    for (final group in DoneGroup.values)
      group: _doneRefs(_done(p).where((d) => group.kinds.contains(d.what))),
  };
  Count undone(Period p) =>
      _doneRefs(done.where((d) => d.undone && _on(p, d.undoneAt)));

  /// What each automation and sequence sent.
  List<({String name, Count sent})> sentBy(Period p) {
    final groups = <String, List<Done>>{};
    for (final d in _done(p)) {
      if (DoneGroup.sent.kinds.contains(d.what)) (groups[d.by] ??= []).add(d);
    }
    return [
      for (final MapEntry(:key, :value) in groups.entries)
        (name: key, sent: _doneRefs(value)),
    ]..sort((a, b) => b.sent.n - a.sent.n);
  }

  static Ref _asked(Approval a, {Duration? time}) => Ref(
    RefKind.approval,
    a.id,
    a.title,
    day: a.askedAt.toLocal(),
    time: time,
  );
  Count prepared(Period p) => Count([
    for (final a in approvals)
      if (_on(p, a.askedAt)) _asked(a),
  ]);
  Count answered(Period p, String state) => Count([
    for (final a in approvals)
      if (a.state == state && _on(p, a.answeredAt)) _asked(a),
  ]);
  Typical approvalWait(Period p) => Typical([
    for (final a in approvals)
      if ((a.state == 'done' || a.state == 'skipped') && _on(p, a.answeredAt))
        if (a.answeredAt!.difference(a.askedAt) case final time
            when !time.isNegative)
          (_asked(a, time: time), time),
  ]);

  /// How long the oldest one waits.
  Duration? get oldestWait {
    final waits = [
      for (final a in approvals)
        if (a.waits) now.difference(a.askedAt),
    ];
    return waits.isEmpty ? null : waits.reduce((a, b) => a > b ? a : b);
  }
}

/// The money that is expected in one currency. A sum of the person's own
/// records and nothing more.
class Expected {
  Expected(this.currency, this.today, this.last);

  final String currency;
  final DateTime today;
  final DateTime last;
  final List<(Ref, Money)> late = [];
  final List<(Ref, Money)> due = [];
  final List<(Ref, Money)> later = [];
  final List<(Ref, Money)> recurring = [];
  final List<(Ref, Money)> milestones = [];
  final List<(Ref, Money)> noDate = [];

  Money sum(List<(Ref, Money)> all) =>
      Money(all.fold(0, (sum, a) => sum + a.$2.minor), currency);
  List<(Ref, Money)> get _counted => [
    ...late, ...due, ...recurring, ...milestones, //
  ];
  Money get total => sum(_counted);
  Sums get figure => Sums(_counted);

  /// Weeks, or months of 30 days over a long time. What is late is in the
  /// first.
  List<(Period, Money invoiced, Money agreed)> get steps {
    final all = dayNumber(last) - dayNumber(today);
    final size = all > 60 ? 30 : 7;
    Money within(Period p, List<(Ref, Money)> from) => sum([
      for (final a in from)
        if (p.has(a.$1.day!)) a,
    ]);
    final periods = <Period>[];
    for (var n = 0; n <= all;) {
      // A rest of a day or two joins the step before it.
      final end = all - (n + size - 1) < 3 ? all : n + size - 1;
      periods.add(Period(plusDays(today, n), plusDays(today, end)));
      n = end + 1;
    }
    return [
      for (final (i, p) in periods.indexed)
        (
          p,
          Money(
            within(p, due).minor + (i == 0 ? sum(late).minor : 0),
            currency,
          ),
          within(p, [...recurring, ...milestones]),
        ),
    ];
  }
}
