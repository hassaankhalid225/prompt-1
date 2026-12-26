import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart' show LeadStage;
import 'package:tapish/core/design/theme.dart' show HeatBand;
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/domain/figure.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/analytics/domain/view.dart';
import 'package:tapish/features/analytics/presentation/report_words.dart';
import 'package:tapish/features/assistant/data/desk.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/automation/domain/automation.dart' hide Json;
import 'package:tapish/features/automation/presentation/automation_words.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/mail_words.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/papers/domain/paper.dart' hide Json;
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/scoring/presentation/score_words.dart';

/// Runs the lookups of the assistant (rules/tools.ts) on what the device
/// holds. A record says its kind, id and title; the rest are its facts, in
/// words, so that the AI never works out a number itself.
class LookUp {
  LookUp(this.d);

  final Desk d;

  static const int most = 20;

  Json run(String name, Json args) => switch (name) {
    'find_leads' => _leads(args),
    'find_clients' => _clients(args),
    'find_documents' => _documents(args),
    'find_invoices' => _invoices(args),
    'find_tasks' => _tasks(args),
    'find_projects' => _projects(args),
    'get_record' => record(About(_text(args['kind']), _text(args['id']), '')),
    'get_numbers' => _numbers(args),
    'find_activity' => _activity(args),
    'find_waiting' => _waiting(),
    'find_automations' => _automations(),
    _ => _none('This lookup does not exist.'),
  };

  // The parts of an answer ---------------------------------------------------

  static String _text(Object? value) => value is String ? value : '';
  static Set<String> _set(Object? value) => {
    if (value is List)
      for (final item in value) '$item'
    else
      '${value ?? ''}',
  }..remove('');
  static Json _none(String note) => {
    'records': const <Json>[],
    'total': 0,
    'note': note,
  };

  Json _answer<T>(List<T> all, Json Function(T item) write, {String? note}) => {
    'records': [for (final item in all.take(most)) write(item)],
    'total': all.length,
    'note': ?note,
  };

  static Json _record(String kind, String id, String title, Json facts) => {
    'kind': kind,
    'id': id,
    'title': title,
    ...facts..removeWhere((_, value) => value == null || value == ''),
  };

  /// A day, so that the AI can compare it, and how it is written here.
  String? _day(DateTime? at) => at == null ? null : dayText(at.toLocal());
  String? _moment(DateTime? at) =>
      at == null ? null : '${dayText(at.toLocal())} ${clockText(at.toLocal())}';
  static String clockText(DateTime at) =>
      '${'${at.hour}'.padLeft(2, '0')}:${'${at.minute}'.padLeft(2, '0')}';

  bool _within(DateTime? at, Json args) {
    final from = DateTime.tryParse(_text(args['from']));
    final to = DateTime.tryParse(_text(args['to']));
    if (from == null && to == null) return true;
    if (at == null) return false;
    final day = dayText(at.toLocal());
    return (from == null || day.compareTo(dayText(from)) >= 0) &&
        (to == null || day.compareTo(dayText(to)) <= 0);
  }

  static bool _says(Json args, List<String?> texts) {
    final words = _text(args['words'])
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty);
    final all = texts.nonNulls.join(' ').toLowerCase();
    return words.every(all.contains);
  }

  // Leads --------------------------------------------------------------------

  Json _leads(Json args) {
    final (stages, bands) = (_set(args['stage']), _set(args['band']));
    final needs = args['needs'];
    final found = [
      for (final deal in d.deals)
        if (_leadFits(deal, args, stages, bands) && _needs(deal, needs)) deal,
    ];
    if (args['sort'] == 'score') {
      found.sort((a, b) => b.score.compareTo(a.score));
    } else if (needs == 'follow_up_due') {
      found.sort((a, b) => a.nextStep!.day!.compareTo(b.nextStep!.day!));
    } else {
      found.sort((a, b) => b.lead.addedAt.compareTo(a.lead.addedAt));
    }
    return _answer(found, leadLine);
  }

  bool _leadFits(Deal deal, Json args, Set<String> stages, Set<String> bands) {
    final lead = deal.lead;
    final over = const {
      LeadStage.won,
      LeadStage.lost,
      LeadStage.dismissed,
    }.contains(lead.stage);
    return (stages.isEmpty || stages.contains(lead.stage.name)) &&
        (args['open'] is! bool || args['open'] == !over) &&
        (bands.isEmpty || bands.contains(HeatBand.of(deal.score).name)) &&
        _within(lead.addedAt, args) &&
        _says(args, [lead.title, lead.clientName, lead.company]);
  }

  bool _needs(Deal deal, Object? needs) => switch (needs) {
    'follow_up_due' =>
      deal.nextStep?.day != null &&
          !deal.nextStep!.day!.isAfter(d.today) &&
          !deal.isSnoozed(d.now),
    'no_next_step' => needsAttention(
      deal,
      Attention.noNextStep,
      d.now,
      d.quietDays,
    ),
    'quiet' => needsAttention(deal, Attention.quiet, d.now, d.quietDays),
    _ => true,
  };

  Json leadLine(Deal deal) {
    final lead = deal.lead;
    // The AI learns of a closed lead only that it is there.
    if (closedToAi(lead)) {
      return _record('lead', lead.id, lead.title, {
        'stage': lead.stage.word(d.s),
      });
    }
    final score = d.scores[lead.id];
    final step = deal.nextStep;
    return _record('lead', lead.id, lead.title, {
      'client': lead.clientName ?? lead.company,
      'stage': lead.stage.word(d.s),
      'score': deal.score,
      'band': HeatBand.of(deal.score).word(d.s),
      if (score != null)
        'reasons': [
          ScoreWords(d.s, d.f, lead.facts, score, d.rules).top.$1,
          ...ScoreWords(
            d.s,
            d.f,
            lead.facts,
            score,
            d.rules,
          ).holdingBack.take(2),
        ],
      'value': lead.budget == null ? null : budgetWords(d.s, d.f, lead.budget!),
      'source': sourceWord(d.s, lead.source),
      'origin': lead.marketplace ?? lead.relationship?.name,
      'from_a_marketplace': lead.marketplace == null ? null : true,
      'added': _day(lead.addedAt),
      'last_activity': _day(deal.activeAt),
      'next_step': step == null
          ? null
          : [step.title, ?_day(step.day)].join(', '),
      'hidden_until': deal.isSnoozed(d.now) ? _day(lead.snoozedUntil) : null,
      'looked_after_by': d.people[lead.assignedTo],
    });
  }

  // Clients ------------------------------------------------------------------

  Json _clients(Json args) => _answer(
    [
      for (final client in d.books.clients)
        if (_says(args, [client.name, client.company])) client,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
    (client) {
      final papers = d.books.papers.where((p) => p.clientId == client.id);
      final invoices = [
        for (final p in papers)
          if (p.kind == PaperKind.invoice &&
              !p.isDraft &&
              p.status != PaperStatus.cancelled)
            p,
      ];
      final leads = d.deals.where((x) => x.lead.clientId == client.id).toList();
      final last = [
        client.addedAt,
        for (final x in leads) x.activeAt,
        for (final p in papers) p.sentAt ?? p.addedAt,
      ].reduce((a, b) => a.isAfter(b) ? a : b);
      return _record('client', client.id, client.name, {
        'company': client.company,
        'country': client.country,
        'open_leads': leads.where((x) => x.lead.stage.isOpen).length,
        'open_invoices': invoices.where((p) => p.isOut).length,
        'invoiced': _sum(invoices.map((p) => p.amount)),
        'paid': _sum(invoices.map((p) => p.paid)),
        'owes': _sum(invoices.where((p) => p.isOut).map((p) => p.balance)),
        'last_activity': _day(last),
        'do_not_contact': client.doNotContactAt == null ? null : true,
        'archived': client.archivedAt == null ? null : true,
      });
    },
  );

  String _sum(Iterable<Money> all) {
    final sums = [
      for (final m in totals(all))
        if (m.minor != 0) d.f.money(m),
    ];
    return sums.isEmpty ? d.s.numberNone : sums.join(' + ');
  }

  // Papers -------------------------------------------------------------------

  static const Map<String, Set<PaperStatus>> _paperStatus = {
    'draft': {PaperStatus.draft},
    'sent': {PaperStatus.sent},
    'viewed': {PaperStatus.viewed},
    'accepted': {PaperStatus.accepted},
    'declined': {PaperStatus.declined},
    'expired': {PaperStatus.expired},
    'signed': {PaperStatus.signed},
    'complete': {PaperStatus.complete},
    'partial': {PaperStatus.partial},
    'paid': {PaperStatus.paid},
    'void': {PaperStatus.cancelled},
  };

  bool _paperFits(Paper p, Json args) {
    final wanted = _set(args['status']);
    return (wanted.isEmpty ||
            (wanted.contains('overdue') && _late(p)) ||
            wanted.any((w) => _paperStatus[w]?.contains(p.status) ?? false)) &&
        _within(p.issuedOn ?? p.sentAt ?? p.addedAt, args) &&
        _says(args, [p.number, p.title, d.client(p.clientId)?.name, p.toName]);
  }

  bool _late(Paper p) => p.status == PaperStatus.overdue || p.isLate(d.today);

  Json _documents(Json args) => _answer(
    [
      for (final p in d.books.papers)
        if (p.kind != PaperKind.invoice &&
            (args['kind'] is! String || args['kind'] == p.kind.name) &&
            _paperFits(p, args))
          p,
    ]..sort((a, b) => b.addedAt.compareTo(a.addedAt)),
    paperLine,
  );

  Json _invoices(Json args) {
    final unpaid = args['unpaid'] == true;
    final found = [
      for (final p in d.books.papers)
        if (p.kind == PaperKind.invoice &&
            (!unpaid || (p.isOut && p.balance.minor > 0)) &&
            _paperFits(p, args))
          p,
    ]..sort(unpaid ? _oldestDue : (a, b) => b.addedAt.compareTo(a.addedAt));
    return _answer(found, paperLine);
  }

  static int _oldestDue(Paper a, Paper b) =>
      (a.endsOn ?? DateTime(9999)).compareTo(b.endsOn ?? DateTime(9999));

  Json paperLine(Paper p) {
    final invoice = p.kind == PaperKind.invoice;
    final late = invoice && _late(p);
    return _record('paper', p.id, paperName(d.s, p), {
      'lead_id': p.leadId,
      'what': p.kind.word(d.s),
      'subject': p.title,
      'client': d.client(p.clientId)?.name ?? p.toName,
      'status': late ? d.s.overdue : p.status.word(d.s),
      'total': d.f.money(p.amount),
      if (invoice && !p.isDraft) ...{
        'paid': d.f.money(p.paid),
        'outstanding': p.isOut ? d.f.money(p.balance) : null,
      },
      'issued': _day(p.issuedOn),
      'sent': _day(p.sentAt),
      'first_opened': _day(p.viewedAt),
      invoice ? 'due' : 'valid_until': _day(p.endsOn),
      'answered': _day(p.answeredAt),
      'paid_on': _day(p.paidOn),
      if (late) 'days_late': daysBetween(p.endsOn!, d.today),
    });
  }

  // Tasks and projects -------------------------------------------------------

  Json _tasks(Json args) {
    final done = args['done'] == true;
    bool due(Task t) {
      final day = t.day;
      final left = day == null ? null : daysBetween(d.today, day);
      return switch (args['due']) {
        'overdue' => t.isOverdue(d.now),
        'today' => left == 0,
        'today_or_earlier' => left != null && left <= 0,
        'next_7_days' => left != null && left >= 0 && left <= 7,
        _ => true,
      };
    }

    final found = [
      for (final t in d.tasks)
        if (!t.cancelled && t.open != done && due(t) && _says(args, [t.title]))
          t,
    ]..sort(done ? (a, b) => b.doneAt!.compareTo(a.doneAt!) : Task.byDue);
    return _answer(found, taskLine);
  }

  Json taskLine(Task t) {
    final lead = d.deal(t.leadId)?.lead;
    return _record('task', t.id, t.title, {
      'lead_id': t.leadId,
      'due': _day(t.day),
      'time': t.minutes == null ? null : clockText(t.due!),
      'overdue': t.isOverdue(d.now) ? true : null,
      'done': _day(t.doneAt),
      'belongs_to':
          lead?.title ??
          d.client(t.clientId)?.name ??
          d.project(t.projectId)?.name,
      'given_to': d.people[t.assignedTo],
    });
  }

  Json _projects(Json args) => _answer(
    [
      for (final p in d.books.projects)
        if ((args['status'] is! String || args['status'] == p.status.name) &&
            _says(args, [p.name, d.client(p.clientId)?.name]))
          p,
    ]..sort((a, b) => b.addedAt.compareTo(a.addedAt)),
    projectLine,
  );

  Json projectLine(Project p) {
    final next = p.milestones.where((m) => m.doneAt == null).firstOrNull;
    final hours = d.books.times
        .where((t) => t.projectId == p.id)
        .fold(Duration.zero, (sum, t) => sum + t.length(d.now));
    return _record('project', p.id, p.name, {
      'client': d.client(p.clientId)?.name,
      'status': p.status.name,
      'late': p.isLate(d.now) ? true : null,
      'starts': _day(p.startsOn),
      'ends': _day(p.endsOn),
      'budget': p.budget == null ? null : d.f.money(p.budget!),
      'hours_tracked': hoursWords(d.s, d.f, hours),
      'next_milestone': next == null
          ? null
          : [next.name, ?_day(next.dueOn)].join(', '),
      'percent_done': p.progress(d.tasks),
    });
  }

  // One record ---------------------------------------------------------------

  Json record(About about) {
    final (Json? line, String text) = switch (about.kind) {
      'lead' => switch (d.deal(about.id)) {
        final deal? => (
          {...leadLine(deal), ..._ofLead(deal.lead)},
          closedToAi(deal.lead)
              ? ''
              : [
                  deal.lead.description,
                  if (deal.lead.captured != deal.lead.description)
                    deal.lead.captured,
                  ..._theirs(leadId: deal.lead.id),
                ].nonNulls.join('\n\n'),
        ),
        _ => (null, ''),
      },
      'client' => switch (d.client(about.id)) {
        final client? => (
          {
            ...(_clients({'words': client.name})['records']! as List)
                .cast<Json>()
                .firstWhere(
                  (r) => r['id'] == client.id,
                  orElse: () => _record('client', client.id, client.name, {}),
                ),
            'people': [
              for (final p in d.contacts)
                if (p.clientId == client.id) [p.name, ?p.role].join(', '),
            ],
            ..._around(clientId: client.id),
          },
          _theirs(clientId: client.id).join('\n\n'),
        ),
        _ => (null, ''),
      },
      'paper' => switch (d.paper(about.id)) {
        final p? => (paperLine(p), _wordsOf(p.content)),
        _ => (null, ''),
      },
      'project' => switch (d.project(about.id)) {
        final p? => (
          {
            ...projectLine(p),
            'notes': p.notes,
            'milestones': [
              for (final m in p.milestones)
                '${m.name}${m.doneAt == null ? '' : ' (done)'}',
            ],
          },
          '',
        ),
        _ => (null, ''),
      },
      'task' => switch (d.tasks.where((t) => t.id == about.id).firstOrNull) {
        final t? => ({...taskLine(t), 'notes': t.notes}, ''),
        _ => (null, ''),
      },
      'automation' => switch (d.automations
          .where((a) => a.id == about.id)
          .firstOrNull) {
        final a? => (automationLine(a), ''),
        _ => (null, ''),
      },
      'sequence' => switch (d.sequences
          .where((q) => q.id == about.id)
          .firstOrNull) {
        final q? => (sequenceLine(q), ''),
        _ => (null, ''),
      },
      'activity' => switch (d.books.done
          .where((x) => x.id == about.id)
          .firstOrNull) {
        final x? => (activityLine(x), ''),
        _ => (null, ''),
      },
      'approval' => switch (d.approvals
          .where((x) => x.id == about.id)
          .firstOrNull) {
        final x? => (approvalLine(x), ''),
        _ => (null, ''),
      },
      'message' => switch (d.messages
          .where((m) => m.id == about.id)
          .firstOrNull) {
        final m? => (
          messageLine(m),
          m.isTheirs && !_closed(m.leadId) ? m.body : '',
        ),
        _ => (null, ''),
      },
      _ => (null, ''),
    };
    if (line == null) return _none('This record is not here any more.');
    return {
      'records': [line],
      'total': 1,
      'text': ?(text.trim().isEmpty ? null : text),
    };
  }

  bool _closed(String? leadId) => switch (d.deal(leadId)) {
    final deal? => closedToAi(deal.lead),
    _ => false,
  };

  Json _ofLead(MyLead lead) => closedToAi(lead)
      ? const {}
      : {
          if (lead.deadline != null) 'deadline': _day(lead.deadline),
          if (lead.skills.isNotEmpty) 'skills': lead.skills,
          if (lead.country != null) 'country': lead.country,
          if (lead.lostReason case final reason?)
            'lost_because': lostReasonWords(d.s, reason),
          ..._around(leadId: lead.id),
        };

  /// Own notes, own messages, papers and what is planned.
  Json _around({String? leadId, String? clientId}) {
    bool here(String? lead, String? client) =>
        leadId != null ? lead == leadId : client == clientId;
    final notes = [
      for (final n in d.notes)
        if (here(n.leadId, n.clientId)) n,
    ]..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    final messages = [
      for (final m in d.messages)
        if (here(m.leadId, m.clientId) && !_closed(m.leadId)) m,
    ]..sort((a, b) => b.at.compareTo(a.at));
    final papers = [
      for (final p in d.books.papers)
        if (here(p.leadId, p.clientId)) p,
    ];
    final tasks = [
      for (final t in d.tasks)
        if (here(t.leadId, t.clientId) && t.open && !t.cancelled) t,
    ]..sort(Task.byDue);
    return {
      if (notes.isNotEmpty)
        'notes': [
          for (final n in notes.take(8)) '${_day(n.addedAt)}: ${n.body}',
        ],
      if (messages.isNotEmpty)
        'messages': [
          for (final m in messages.take(12))
            [
              _day(m.at),
              if (m.isTheirs) 'from them' else 'to them',
              if (m.subject.isNotEmpty) m.subject,
              ?statusWords(d.s, d.f, m, d.now),
            ].join(', '),
        ],
      if (papers.isNotEmpty)
        'documents': [
          for (final p in papers)
            [
              paperName(d.s, p),
              p.status.word(d.s),
              d.f.money(p.amount),
            ].join(', '),
        ],
      if (tasks.isNotEmpty)
        'open_tasks': [
          for (final t in tasks.take(8)) [t.title, ?_day(t.day)].join(', '),
        ],
      if (d.enrolments.where((e) => here(e.leadId, e.clientId) && e.isGoing)
          case final going when going.isNotEmpty)
        'follow_ups_running': [
          for (final e in going) [e.name, ?_day(e.nextAt)].join(', next on '),
        ],
    };
  }

  /// The words other people wrote.
  Iterable<String> _theirs({String? leadId, String? clientId}) => [
    for (final m in d.messages)
      if (m.isTheirs &&
          !_closed(m.leadId) &&
          (leadId != null ? m.leadId == leadId : m.clientId == clientId))
        m,
  ].reversed.take(6).map((m) => '${_day(m.at)} ${m.who}: ${m.body}');

  static String _wordsOf(Object? value) => switch (value) {
    final String text => text,
    final List<Object?> list =>
      list.map(_wordsOf).where((t) => t.isNotEmpty).join('\n'),
    final Map<Object?, Object?> map => [
      for (final MapEntry(:key, :value) in map.entries)
        if (!'$key'.endsWith('id') && key != 'kind') _wordsOf(value),
    ].where((t) => t.isNotEmpty).join('\n'),
    _ => '',
  };

  // Numbers ------------------------------------------------------------------

  static const Map<String, Report> _reports = {
    'overview': Report.overview,
    'leads': Report.leads,
    'sources': Report.leads,
    'origins': Report.leads,
    'money': Report.money,
    'owed': Report.money,
    'forecast': Report.forecast,
    'time': Report.time,
    'done': Report.done,
  };

  Json _numbers(Json args) {
    final about = _text(args['about']);
    final kind =
        RangeKind.values.asNameMap()[args['period']] ??
        (about == 'done' ? RangeKind.last7 : RangeKind.last90);
    final report = _reports[about];
    if (report == null) return _none('This report does not exist.');
    final b = d.books;
    final p = periodOf(kind, d.today, first: b.firstDay);
    final view = ReportView(
      report: report,
      kind: kind,
      group: about == 'origins' ? LeadGroup.origin : LeadGroup.source,
    );
    Json numbers(List<(Measure, Figure)> all) => {
      for (final (measure, figure) in all) measure.words(d.s).$1: said(figure),
    };
    final facts = switch (about) {
      'overview' => numbers([
        (Measure.leads, b.captured(p)),
        (Measure.won, b.won(p)),
        (Measure.lost, b.lost(p)),
        (Measure.winRate, b.winRate(p)),
        (Measure.response, b.response(p)),
        (Measure.deal, b.dealSize(p)),
        (Measure.invoiced, b.invoiced(p)),
        (Measure.paid, b.paid(p)),
        (Measure.done, b.automatic(p)),
      ]),
      'leads' => numbers([
        (Measure.leads, b.captured(p)),
        (Measure.contacted, b.contacted(p)),
        (Measure.replyRate, b.replyRate(p)),
        (Measure.response, b.response(p)),
        (Measure.won, b.won(p)),
        (Measure.lost, b.lost(p)),
        (Measure.winRate, b.winRate(p)),
        (Measure.deal, b.dealSize(p)),
        (Measure.costPerWin, b.costPerWin(p)),
      ]),
      'money' => numbers([
        (Measure.invoiced, b.invoiced(p)),
        (Measure.paid, b.paid(p)),
        (Measure.outstanding, b.outstanding()),
        (Measure.overdue, b.outstanding(late: true)),
        (Measure.daysToPay, b.daysToPay(p)),
        (Measure.paidLate, b.paidLate(p)),
      ]),
      'time' => {
        ...numbers([
          (Measure.hours, b.hours(p)),
          (Measure.billable, b.hours(p, billable: true)),
        ]),
        if (b.hourlyRates(p) case final rates when rates.isNotEmpty)
          Measure.hourly.words(d.s).$1: rates.map(d.f.money).join(' + '),
      },
      'done' => {
        ...numbers([(Measure.done, b.automatic(p))]),
        for (final MapEntry(:key, :value) in b.doneByGroup(p).entries)
          if (value.n > 0) doneGroupWord(d.s, key): d.f.integer(value.n),
      },
      _ => const <String, Object?>{},
    };
    final rows = switch (about) {
      'sources' || 'origins' => [
        for (final row in b.byGroup(p, view.group))
          {
            'group': groupKeyWord(d.s, view.group, row.key),
            ...numbers([
              (Measure.leads, row.captured),
              (Measure.won, row.won),
              (Measure.lost, row.lost),
              (Measure.winRate, row.winRate),
            ]),
          },
      ],
      'owed' => [for (final row in owed()) row],
      'forecast' => [
        for (final days in const [30, 60, 90])
          for (final e in b.forecast(days))
            {
              'next_days': days,
              'expected': d.f.money(e.total),
              'of_it_late': d.f.money(e.sum(e.late)),
              'invoices_due': d.f.money(e.sum(e.due)),
              'recurring': d.f.money(e.sum(e.recurring)),
              'milestones': d.f.money(e.sum(e.milestones)),
            },
      ],
      _ => null,
    };
    final now = about == 'owed' || about == 'forecast';
    return {
      'records': [
        _record(
          'report',
          view.path,
          now
              ? reportWord(d.s, report)
              : '${reportWord(d.s, report)}, ${rangeWord(d.s, kind)}',
          {
            if (!now) 'from': dayText(p.from),
            if (!now) 'to': dayText(p.to),
            'numbers': facts.isEmpty ? null : facts,
            'rows': rows,
          },
        ),
      ],
      'total': 1,
    };
  }

  /// A figure in one line. It says itself when there is too little data.
  String said(Figure figure) {
    final (value, line) = figureWords(d.s, d.f, figure);
    return [
      value.replaceAll('\n', ' + '),
      if (line.isNotEmpty) '($line)',
    ].join(' ');
  }

  /// Who owes how much, the most first within a currency.
  List<Json> owed() {
    final open = [
      for (final p in d.books.papers)
        if (p.kind == PaperKind.invoice && p.isOut && p.balance.minor > 0) p,
    ];
    final groups = <(String?, String), List<Paper>>{};
    for (final p in open) {
      groups.putIfAbsent((p.clientId, p.currency), () => []).add(p);
    }
    int sum(List<Paper> all) => all.fold(0, (sum, p) => sum + p.balance.minor);
    final sorted = groups.entries.toList()
      ..sort((a, b) => sum(b.value).compareTo(sum(a.value)));
    return [
      for (final MapEntry(key: (id, currency), value: all) in sorted)
        {
          'client': d.client(id)?.name ?? all.first.toName,
          'owes': d.f.money(Money(sum(all), currency)),
          'of_it_late': d.f.money(
            Money(sum(all.where(_late).toList()), currency),
          ),
          'invoices': [for (final p in all) paperName(d.s, p)],
        },
    ];
  }

  // What the app does --------------------------------------------------------

  Json _activity(Json args) {
    final found = [
      for (final x in d.books.done)
        if (_within(x.at, args) &&
            _says(args, [doneWords(d.s, x), x.by, d.client(x.clientId)?.name]))
          x,
    ]..sort((a, b) => b.at.compareTo(a.at));
    return _answer(found, activityLine);
  }

  Json activityLine(Done x) => _record('activity', x.id, doneWords(d.s, x), {
    'lead_id': x.leadId,
    'at': _moment(x.at),
    'done_by': x.by,
    'reason': whyDone(x),
    'undone': x.undone ? true : null,
    'can_be_undone': x.canUndo ? true : null,
  });

  /// The rule or sequence behind something that was done.
  String? whyDone(Done x) {
    final rule = d.automations
        .where(
          (a) =>
              a.id == x.fields['automation_id'] ||
              builtInWords(d.s, a).$1 == x.by ||
              a.name == x.by,
        )
        .firstOrNull;
    if (rule == null) return null;
    return 'The automation "${builtInWords(d.s, rule).$1}" ran. '
        'It starts when: ${rule.start?.word(d.s) ?? ''}.';
  }

  Json _waiting() {
    final mails = [
      for (final m in d.messages)
        if (m.status == MailStatus.review ||
            m.status == MailStatus.queued ||
            m.held != null && m.isOpen)
          m,
    ]..sort((a, b) => a.at.compareTo(b.at));
    final papers = [
      for (final p in d.books.papers)
        if (p.status == PaperStatus.signed) p,
    ];
    final all = [
      for (final m in mails) messageLine(m),
      for (final a in d.approvals) approvalLine(a),
      for (final p in papers)
        {...paperLine(p), 'waits_for': "the person's signature"},
    ];
    return _answer(all, (line) => line);
  }

  Json messageLine(Message m) =>
      _record('message', m.id, m.subject.isEmpty ? m.who : m.subject, {
        'lead_id': m.leadId,
        if (m.isTheirs) 'from': m.who else 'to': m.who,
        'at': _moment(m.at),
        'status': statusWords(d.s, d.f, m, d.now),
        'waits_for': m.status == MailStatus.review ? "the person's yes" : null,
        'reason': heldWords(d.s, m.held) ?? _asks(m),
        'sends_at': m.status == MailStatus.queued ? _moment(m.sendAt) : null,
        'sequence': m.sequenceName,
      });

  String? _asks(Message m) =>
      m.status == MailStatus.review ? asksWords(d.s, m.asks) : null;

  Json approvalLine(Approval a) => _record('approval', a.id, a.title, {
    'lead_id': a.leadId,
    'what': a.kind,
    'made_by': a.madeBy,
    'since': _moment(a.askedAt),
    'waits_for': "the person's yes",
  });

  Json _automations() {
    final setup = d.autopilot;
    final all = [
      for (final a in d.automations) automationLine(a),
      for (final q in d.sequences) sequenceLine(q),
    ];
    return {
      ..._answer(all, (line) => line),
      if (setup != null)
        'note': [
          'Autopilot is ${setup.paused ? 'paused' : 'on'}.',
          'Its level is "${setup.autopilot['level'] ?? 'assisted'}".',
          'It sends between ${setup.opens} and ${setup.closes}.',
          'Minutes to stop an approved email: ${setup.cancelMinutes}.',
        ].join(' '),
    };
  }

  Json automationLine(Automation a) {
    final (name, words) = builtInWords(d.s, a);
    return _record('automation', a.id, name, {
      'on': a.isOn,
      'does': words,
      'starts_when': a.start?.word(d.s),
      'steps': a.builtIn != null
          ? null
          : [
              for (final step in a.steps)
                [
                  ActionKind.values.asNameMap()[step['kind']]?.word(d.s) ?? '',
                  ?(step['title'] ?? step['text'] ?? step['tag']),
                ].join(' '),
            ],
      'last_run': _moment(a.lastRunAt),
      'stopped_because_it_failed': a.failing ? true : null,
    });
  }

  Json sequenceLine(Sequence q) => _record('sequence', q.id, q.name, {
    'on': q.isOn,
    'for': q.forLeads ? 'leads' : 'clients',
    'steps': [
      for (final step in q.steps)
        switch (step.kind) {
          StepKind.wait => 'wait ${step.days} days',
          StepKind.email => 'email "${step.subject}"',
          StepKind.task => 'task "${step.title}"',
        },
    ],
    'running_now': d.enrolments
        .where((e) => e.sequenceId == q.id && e.isGoing)
        .length,
  });
}
