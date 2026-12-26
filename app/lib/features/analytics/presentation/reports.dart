import 'package:go_router/go_router.dart';
import 'package:lead_engine/lead_engine.dart' show LeadSource;
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/domain/figure.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/analytics/domain/view.dart';
import 'package:tapish/features/analytics/presentation/report_parts.dart';
import 'package:tapish/features/analytics/presentation/report_words.dart';
import 'package:tapish/features/papers/domain/paper.dart' show PaperStatus;
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// One report: what is on the screen and what goes into a file.
class ReportPage {
  final List<Widget> parts = [];
  final List<ReportTable> tables = [];

  /// The records behind the report, one row for each.
  Figure? records;
  Measure recordsOf = Measure.leads;
}

/// Puts a report together. It holds what every part needs.
class ReportMaker {
  ReportMaker({
    required this.context,
    required this.view,
    required this.books,
    required this.period,
    required this.before,
    required this.currency,
    required this.go,
    required this.manages,
    required this.showTeamLine,
    required this.people,
    required this.me,
  });

  final BuildContext context;
  final ReportView view;

  /// Already limited to the filters.
  final Books books;
  final Period period;
  final Period? before;

  /// Of the workspace.
  final String currency;
  final void Function(ReportView view) go;
  final bool manages;
  final bool showTeamLine;
  final List<TeamPerson> people;
  final String? me;

  late final Strings s = Strings.of(context);
  late final Formats f = Formats.of(context);
  late final TapishColors c = context.colors;
  late final ReportPage page = ReportPage();

  String get periodWords => s.rangeDates(f.day(period.from), f.day(period.to));

  void how(Measure measure, Figure figure, {String? about}) => showHow(
    context,
    measure: measure,
    figure: figure,
    papers: books.papers,
    about: about ?? periodWords,
  );

  Text _quiet(String text) =>
      Text(text, style: TapishType.bodySm.copyWith(color: c.ink2));
  Text _say(String text) =>
      Text(text, style: TapishType.body.copyWith(color: c.ink));
  Widget _link(String label, String path) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TapishButton(
      label: label,
      kind: ButtonKind.secondary,
      onPressed: () => context.go(path),
    ),
  );
  Widget _go(String label, Report report) =>
      _link(label, view.but(report: report).path);

  Tile _tile(
    Measure measure,
    Figure Function(Period p) of, {
    bool compared = true,
    String? note,
  }) => Tile(
    measure,
    of(period),
    before: compared && before != null ? of(before!) : null,
    note: note,
  );
  Widget _tiles(List<Tile> tiles) => TileGrid(tiles, onHow: how);

  Widget _table(ReportTable table) {
    page.tables.add(table);
    return ReportTableView(table, onHow: how);
  }

  Cell _cell(Measure measure, Figure figure, [String? words]) => Cell(
    words ?? cellWords(s, f, figure),
    figure: figure,
    measure: figure.refs.isEmpty ? null : measure,
  );

  void _add(Widget part) => page.parts.add(part);

  ReportPage make() {
    switch (view.report) {
      case Report.overview:
        _overview();
      case Report.leads:
        _leads();
      case Report.proposals:
        _proposals();
      case Report.money:
        _money();
      case Report.forecast:
        _forecast();
      case Report.time:
        _time();
      case Report.done:
        _doneForYou();
      case Report.team:
        _team();
      case Report.week:
        break;
    }
    return page;
  }

  // Overview -----------------------------------------------------------------

  void _overview() {
    final won = books.won(period);
    final value = books.wonValue(period);
    final invoices = books.papers.any(Books.issued);
    final expected = books.forecast(30);
    final cost = books.costPerWin(period);
    final late = books.outstanding(late: true);
    page
      ..records = books.captured(period)
      ..recordsOf = Measure.leads;
    _add(
      _tiles([
        _tile(Measure.leads, books.captured),
        _tile(
          Measure.won,
          books.won,
          note: value.money.isEmpty
              ? null
              : value.money.map(f.money).join('\n'),
        ),
        _tile(Measure.winRate, books.winRate),
        _tile(Measure.replyRate, books.replyRate),
        _tile(Measure.response, books.response),
        _tile(
          Measure.costPerWin,
          books.costPerWin,
          note: cost.enough ? null : whyNot(s, cost, wins: won.n),
        ),
        _tile(Measure.sent, books.proposals),
        _tile(
          Measure.accepted,
          (p) => books.proposals(p, only: const {PaperStatus.accepted}),
        ),
        if (invoices) ...[
          _tile(Measure.invoiced, books.invoiced),
          _tile(Measure.paid, books.paid),
          Tile(
            Measure.outstanding,
            books.outstanding(),
            note: late.money.isEmpty
                ? null
                : '${s.mOverdue}: ${late.money.map(f.money).join(' · ')}',
          ),
        ],
        Tile(
          Measure.expected,
          Sums([for (final e in expected) ...e.figure.all]),
          name: s.expectedDays(30),
        ),
        if (books.times.isNotEmpty) _tile(Measure.hours, books.hours),
      ]),
    );
    if (!invoices) _add(_quiet(s.moneyEmptyOne));
    _add(
      ReportPart(
        title: s.bestSource,
        text: s.bestSourceText,
        children: [
          _say(_best(LeadGroup.origin)),
          _say(_best(LeadGroup.source)),
        ],
      ),
    );
    _add(
      ReportPart(
        title: s.funnelTitle,
        children: [_funnel(), _go(s.seeLeads, Report.leads)],
      ),
    );
    final wait = books.oldestWait;
    _add(
      ReportPart(
        title: s.tabAutopilot,
        children: [
          _say(
            [
              s.doneInPeriod(books.automatic(period).n),
              s.waitingForYou(books.waiting),
              if (wait != null) s.oldestWaits(lengthWords(s, f, wait)),
            ].join(' '),
          ),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              _go(s.seeDone, Report.done),
              _go(s.seeForecast, Report.forecast),
            ],
          ),
        ],
      ),
    );
    if (showTeamLine) {
      _add(
        ReportPart(
          title: s.team,
          text: s.teamPlanLine,
          children: [_link(s.planSee, Routes.plans)],
        ),
      );
    }
  }

  String _best(LeadGroup group) {
    final found = books.best(period, group);
    String word(String key) => groupKeyWord(s, group, key);
    if (found.best case final best?) {
      final rate = found.rate!;
      final values = (
        word(best),
        percentWords(s, rate),
        f.integer(rate.part.length),
        f.integer(rate.of),
      );
      return group == LeadGroup.origin
          ? s.bestOrigin(values.$1, values.$2, values.$3, values.$4)
          : s.bestWay(values.$1, values.$2, values.$3, values.$4);
    }
    if (found.rate != null) return s.bestNoWin;
    return found.closest == null
        ? s.bestNothing
        : s.bestTooFew(word(found.closest!), found.most);
  }

  // Leads --------------------------------------------------------------------

  static const Map<FunnelStep, Measure> _steps = {
    FunnelStep.captured: Measure.leads,
    FunnelStep.contacted: Measure.contacted,
    FunnelStep.proposalSent: Measure.proposalStep,
    FunnelStep.won: Measure.wonStep,
  };

  Widget _funnel({bool withTable = false}) {
    final funnel = books.funnel(period);
    final all = funnel.values.first.n;
    final steps = funnel.entries.toList();
    if (withTable) {
      page.tables.add(
        ReportTable(
          id: 'funnel',
          title: s.funnelStepsTable,
          columns: [('step', ''), ('leads', s.leads)],
          rows: [
            for (final step in steps)
              [
                Cell(_steps[step.key]!.words(s).$1, file: step.key.name),
                _cell(_steps[step.key]!, step.value),
              ],
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, step) in steps.indexed) ...[
          if (i > 0)
            if (Share(step.value.refs, steps[i - 1].value.refs)
                case final moved)
              _quiet(
                moved.enough
                    ? s.funnelMoved(
                        f.integer(moved.part.length),
                        f.integer(moved.of),
                        percentWords(s, moved),
                      )
                    : s.funnelFew(
                        f.integer(moved.part.length),
                        f.integer(moved.of),
                      ),
              ),
          BarList([
            (
              name: _steps[step.key]!.words(s).$1,
              value: f.integer(step.value.n),
              share: all == 0 ? 0 : step.value.n / all,
              onPressed: () => how(_steps[step.key]!, step.value),
            ),
          ], whole: 1),
        ],
        const SizedBox(height: TapishSpace.s2),
        if (all > 0) _quiet(s.funnelOpen(books.stillOpen(period).n)),
      ],
    );
  }

  void _leads() {
    final group = view.group;
    page
      ..records = books.captured(period)
      ..recordsOf = Measure.leads;
    _add(
      _tiles([
        _tile(Measure.leads, books.captured),
        _tile(Measure.won, books.won),
        _tile(Measure.winRate, books.winRate),
        _tile(Measure.replyRate, books.replyRate),
        _tile(Measure.deal, books.dealSize, compared: false),
      ]),
    );
    _add(
      ReportPart(title: s.funnelTitle, children: [_funnel(withTable: true)]),
    );
    final captured = books.capturedBy(period, group);
    final rows = books.byGroup(period, group);
    const most = 8;
    ({String name, String value, double share, VoidCallback onPressed}) bar(
      String name,
      Count count,
    ) => (
      name: name,
      value: f.integer(count.n),
      share: count.n.toDouble(),
      onPressed: () => how(Measure.leads, count, about: '$name · $periodWords'),
    );
    final rest = captured.skip(most).toList();
    _add(
      ReportPart(
        title: s.groupTitle,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishSegmented<LeadGroup>(
              options: {for (final g in LeadGroup.values) g: groupWord(s, g)},
              value: group,
              onChanged: (group) => go(view.but(group: group)),
            ),
          ),
          Overline(s.mLeads),
          BarList(
            [
              for (final (key, count) in captured.take(most))
                bar(groupKeyWord(s, group, key), count),
            ],
            rest: rest.isEmpty
                ? null
                : bar(
                    s.colOther(rest.length),
                    Count([for (final (_, count) in rest) ...count.refs]),
                  ),
          ),
          if (captured.isEmpty) _quiet(s.recordsNone),
          if (group == LeadGroup.origin || group == LeadGroup.source)
            _say(_best(group)),
          if (rows.isNotEmpty)
            _table(
              ReportTable(
                id: 'leads-by-${group.name}',
                title: s.groupTitle,
                columns: [
                  (group.name, groupWord(s, group)),
                  ('captured', s.colCaptured),
                  ('contacted', s.mContacted),
                  ('reply_rate', s.mReplyRate),
                  ('won', s.colWon),
                  ('lost', s.colLost),
                  ('win_rate', s.mWinRate),
                  ('first_contact_minutes', s.mResponse),
                  ('average_deal', s.mDeal),
                ],
                rows: [
                  for (final row in rows)
                    [
                      Cell(groupKeyWord(s, group, row.key), file: row.key),
                      _cell(Measure.leads, row.captured),
                      _cell(Measure.contacted, row.contacted),
                      _cell(Measure.replyRate, row.replied),
                      _cell(Measure.won, row.won),
                      _cell(Measure.lost, row.lost),
                      _cell(Measure.winRate, row.winRate),
                      _cell(Measure.response, row.response),
                      _cell(Measure.deal, row.deal),
                    ],
                ],
              ),
            ),
          if (group == LeadGroup.skill) _quiet(s.groupSkillNote),
        ],
      ),
    );
    _score();
    _add(
      ReportPart(
        title: s.mResponse,
        children: [
          _tiles([
            _tile(Measure.response, books.response),
            _tile(
              Measure.withinHour,
              (p) => books.answeredWithin(p, const Duration(hours: 1)),
            ),
            _tile(
              Measure.withinDay,
              (p) => books.answeredWithin(p, const Duration(hours: 24)),
            ),
          ]),
        ],
      ),
    );
    _costs();
  }

  void _score() {
    final bands = books.winsByBand(period, today: view.rulesOfToday);
    _add(
      ReportPart(
        title: s.scoreTitle,
        children: [
          _say(switch (Books.scoreCheck(bands)) {
            ScoreCheck.tooFew => s.scoreFew,
            ScoreCheck.helps => s.scoreHelps,
            ScoreCheck.doesNot => s.scoreDoesNot,
          }),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishSegmented<bool>(
              options: {false: s.scoreThen, true: s.scoreNow},
              value: view.rulesOfToday,
              onChanged: (now) => go(view.but(rulesOfToday: now)),
            ),
          ),
          _table(
            ReportTable(
              id: 'score-check',
              title: s.scoreTitle,
              columns: [
                ('band', s.filterBand),
                ('won', s.colWon),
                ('decided', '${s.colWon} + ${s.colLost}'),
                ('win_rate', s.mWinRate),
              ],
              rows: [
                for (final MapEntry(key: band, value: share) in bands.entries)
                  [
                    Cell(band.word(s), file: band.name),
                    _cell(Measure.won, Count(share.part)),
                    Cell(f.integer(share.of), file: share.of),
                    _cell(Measure.winRate, share),
                  ],
              ],
            ),
          ),
          if (manages) _link(s.openRules, Routes.scoring),
        ],
      ),
    );
  }

  void _costs() {
    final spent = books.spent(period);
    final won = books.won(period);
    final cost = books.costPerWin(period);
    _add(
      ReportPart(
        title: s.costTitle,
        children: [
          if (spent.refs.isEmpty)
            _say(s.costEmpty)
          else ...[
            _tiles([
              _tile(Measure.spent, books.spent),
              _tile(Measure.won, books.won),
              Tile(
                Measure.costPerWin,
                cost,
                note: cost.enough ? s.costNote : whyNot(s, cost, wins: won.n),
              ),
            ]),
            _table(
              ReportTable(
                id: 'costs-by-origin',
                title: s.costTitle,
                columns: [
                  ('origin', s.filterOrigin),
                  ('spent', s.mSpent),
                  ('captured', s.colCaptured),
                  ('won', s.colWon),
                  ('cost_per_win', s.mCostPerWin),
                ],
                rows: [
                  for (final row in books.costsByOrigin(period))
                    [
                      Cell(
                        row.origin.isEmpty
                            ? s.originGeneral
                            : originWord(s, row.origin),
                        file: row.origin.isEmpty ? 'general' : row.origin,
                      ),
                      _cell(
                        Measure.spent,
                        row.spent,
                        row.spent.refs.isEmpty ? s.costNothing : null,
                      ),
                      _cell(Measure.leads, row.captured),
                      _cell(Measure.won, row.won),
                      _cell(
                        Measure.costPerWin,
                        row.cost,
                        row.origin.isEmpty
                            ? '–'
                            : row.won.n == 0 && row.spent.refs.isNotEmpty
                            ? s.costNoWin
                            : null,
                      ),
                    ],
                ],
              ),
            ),
          ],
          _link(s.costEdit, Routes.analyticsCosts),
        ],
      ),
    );
  }

  // Proposals ----------------------------------------------------------------

  void _proposals() {
    Count only(Period p, PaperStatus status) =>
        books.proposals(p, only: {status});
    Count waits(Period p) =>
        books.proposals(p, only: const {PaperStatus.sent, PaperStatus.viewed});
    page
      ..records = books.proposals(period)
      ..recordsOf = Measure.sent;
    _add(
      _tiles([
        _tile(Measure.sent, books.proposals),
        _tile(Measure.viewed, (p) => books.proposals(p, viewed: true)),
        _tile(Measure.accepted, (p) => only(p, PaperStatus.accepted)),
        _tile(Measure.declined, (p) => only(p, PaperStatus.declined)),
        _tile(Measure.expired, (p) => only(p, PaperStatus.expired)),
        _tile(Measure.waiting, waits),
        _tile(Measure.viewRate, books.viewRate),
        _tile(Measure.acceptRate, books.acceptRate),
        _tile(Measure.toView, books.timeToView),
        _tile(Measure.toAccept, books.timeToAccept),
        _tile(Measure.deal, books.dealSize, compared: false),
      ]),
    );
    _add(
      ReportPart(
        title: s.byMonth,
        children: [
          _table(
            ReportTable(
              id: 'proposals-by-month',
              title: s.byMonth,
              columns: [
                ('month', s.colMonth),
                ('sent', s.mSent),
                ('viewed', s.mViewed),
                ('accepted', s.mAccepted),
                ('acceptance_rate', s.mAcceptRate),
              ],
              rows: [
                for (final m in Books.months(period).reversed)
                  [
                    _month(m),
                    _cell(Measure.sent, books.proposals(m)),
                    _cell(Measure.viewed, books.proposals(m, viewed: true)),
                    _cell(Measure.accepted, only(m, PaperStatus.accepted)),
                    _cell(Measure.acceptRate, books.acceptRate(m)),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Cell _month(Period m) => Cell(
    f.month(m.from),
    file: '${m.from.year}-${'${m.from.month}'.padLeft(2, '0')}',
  );

  // Money --------------------------------------------------------------------

  Sums _in(Sums sums, String currency) => Sums([
    for (final a in sums.all)
      if (a.$2.currency == currency) a,
  ]);

  void _money() {
    final all = books.currencies(period, currency);
    if (all.isEmpty) {
      _add(
        StateMessage(
          icon: TapishIcons.money,
          title: s.moneyEmptyOne,
          text: s.moneyEmpty,
        ),
      );
      return;
    }
    final now = all.contains(view.currency) ? view.currency! : all.first;
    if (all.length > 1) {
      _add(
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishSegmented<String>(
            options: {for (final c in all) c: c},
            value: now,
            onChanged: (c) => go(view.but(currency: c)),
          ),
        ),
      );
    }
    page
      ..records = _in(books.invoiced(period), now)
      ..recordsOf = Measure.invoiced;
    _add(
      _tiles([
        _tile(Measure.invoiced, (p) => _in(books.invoiced(p), now)),
        _tile(Measure.paid, (p) => _in(books.paid(p), now)),
        Tile(Measure.outstanding, _in(books.outstanding(), now)),
        Tile(Measure.notDue, _in(books.outstanding(late: false), now)),
        Tile(Measure.overdue, _in(books.outstanding(late: true), now)),
        _tile(Measure.daysToPay, (p) => books.daysToPay(p, currency: now)),
        Tile(Measure.paidLate, books.paidLate(period, currency: now)),
      ]),
    );
    final ages = books.lateByAge().map((k, v) => MapEntry(k, _in(v, now)));
    if (ages.values.any((v) => v.refs.isNotEmpty)) {
      _add(
        ReportPart(
          title: s.overdueByAge,
          children: [
            _table(
              ReportTable(
                id: 'overdue-by-age',
                title: s.overdueByAge,
                columns: [
                  ('age', s.colWhat),
                  ('invoices', s.colInvoices),
                  ('amount', s.mOverdue),
                ],
                rows: [
                  for (final MapEntry(key: age, value: sum) in ages.entries)
                    [
                      Cell(lateWord(s, age), file: age.name),
                      Cell(f.integer(sum.refs.length), file: sum.refs.length),
                      _cell(Measure.overdue, sum),
                    ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    final months = Books.months(period);
    _add(
      ReportPart(
        title: s.byMonth,
        children: [
          MonthBars(
            months: [
              for (final m in months)
                (m, books.invoiced(m).of(now), books.paid(m).of(now)),
            ],
            names: (s.mInvoiced, s.mPaid),
            currency: now,
          ),
          _table(
            ReportTable(
              id: 'money-by-month',
              title: s.byMonth,
              columns: [
                ('month', s.colMonth),
                ('invoiced', s.mInvoiced),
                ('paid', s.mPaid),
                ('still_unpaid', s.mUnpaid),
              ],
              rows: [
                for (final m in months.reversed)
                  [
                    _month(m),
                    _cell(Measure.invoiced, _in(books.invoiced(m), now)),
                    _cell(Measure.paid, _in(books.paid(m), now)),
                    _cell(Measure.unpaid, _in(books.stillUnpaid(m), now)),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
    final clients = books.moneyByClient(period, now);
    if (clients.isNotEmpty) {
      _add(
        ReportPart(
          title: s.byClient,
          children: [
            _table(
              ReportTable(
                id: 'money-by-client',
                title: s.byClient,
                columns: [
                  ('client', s.filterClient),
                  ('invoiced', s.mInvoiced),
                  ('paid', s.mPaid),
                  ('outstanding', s.mOutstanding),
                  ('days_to_payment', s.mDaysToPay),
                ],
                rows: [
                  for (final row in clients)
                    [
                      Cell(row.client.isEmpty ? s.notSet : row.client),
                      _cell(Measure.invoiced, row.invoiced),
                      _cell(Measure.paid, row.paid),
                      _cell(Measure.outstanding, row.open),
                      _cell(Measure.daysToPay, row.days),
                    ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    final taxes = books.taxes(period, now);
    if (taxes.isNotEmpty) {
      _add(
        ReportPart(
          title: s.taxTitle,
          text: s.taxText,
          children: [
            _table(
              ReportTable(
                id: 'tax',
                title: s.taxTitle,
                columns: [
                  ('tax', s.colWhat),
                  ('invoices', s.colInvoices),
                  ('amount', s.costAmount),
                ],
                rows: [
                  for (final tax in taxes)
                    [
                      Cell(_taxWords(tax.label, tax.rate, tax.withheld)),
                      Cell(
                        f.integer(tax.sum.refs.length),
                        file: tax.sum.refs.length,
                      ),
                      _cell(Measure.invoiced, tax.sum),
                    ],
                ],
              ),
            ),
          ],
        ),
      );
    }
  }

  String _taxWords(String label, int rate, bool withheld) {
    final rest = '${rate % 1000}'
        .padLeft(3, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    final line = s.taxLine(
      label,
      '${rate ~/ 1000}${rest.isEmpty ? '' : '${f.number.point}$rest'}%',
    );
    return withheld ? s.taxKeptBack(line) : line;
  }

  // Time ---------------------------------------------------------------------

  void _time() {
    if (books.times.isEmpty) {
      _add(
        StateMessage(
          icon: TapishIcons.time,
          title: s.timeNone,
          text: s.timeEmpty,
          action: s.openTime,
          onAction: () => context.go(Routes.time),
        ),
      );
      return;
    }
    final rows = books.timeByProject(period);
    final rates = books.hourlyRates(period);
    page
      ..records = books.hours(period)
      ..recordsOf = Measure.hours;
    _add(
      _tiles([
        _tile(Measure.hours, books.hours),
        _tile(Measure.billable, (p) => books.hours(p, billable: true)),
        _tile(Measure.notBillable, (p) => books.hours(p, billable: false)),
        for (final rate in rates)
          Tile(
            Measure.hourly,
            PerOne([
              for (final row in rows)
                if (row.rate.value?.currency == rate.currency) ...row.rate.refs,
            ], value: rate),
          ),
      ]),
    );
    List<Cell> cells(
      List<({Hours now, Hours all, Sums sum, PerOne rate})> all,
      Cell name,
    ) => [
      name,
      _cell(Measure.hours, Hours([for (final r in all) ..._pairs(r.now)])),
      _cell(Measure.hours, Hours([for (final r in all) ..._pairs(r.all)])),
      _cell(Measure.invoiced, Sums([for (final r in all) ...r.sum.all])),
    ];
    if (rows.isEmpty) return;
    _add(
      ReportPart(
        title: s.byProject,
        children: [
          _table(
            ReportTable(
              id: 'time-by-project',
              title: s.byProject,
              columns: [
                ('project', s.projectWord),
                ('client', s.filterClient),
                ('minutes_in_period', s.colHours),
                ('minutes_in_total', s.colAllHours),
                ('invoiced_before_tax', s.colInvoicedAll),
                ('per_hour', s.mHourly),
              ],
              rows: [
                for (final row in rows)
                  () {
                    final line = cells(
                      [
                        (
                          now: row.now,
                          all: row.all,
                          sum: row.sum,
                          rate: row.rate,
                        ),
                      ],
                      Cell(
                        row.project.name,
                        onPressed: () =>
                            context.go(Routes.project(row.project.id)),
                      ),
                    );
                    return [
                      line.first,
                      Cell(row.client),
                      ...line.skip(1),
                      _cell(Measure.hourly, row.rate),
                    ];
                  }(),
              ],
            ),
          ),
          _quiet(s.mHourlyText),
        ],
      ),
    );
    final clients =
        <String, List<({Hours now, Hours all, Sums sum, PerOne rate})>>{};
    for (final r in rows) {
      (clients[r.client] ??= []).add((
        now: r.now,
        all: r.all,
        sum: r.sum,
        rate: r.rate,
      ));
    }
    _add(
      ReportPart(
        title: s.byClient,
        children: [
          _table(
            ReportTable(
              id: 'time-by-client',
              title: s.byClient,
              columns: [
                ('client', s.filterClient),
                ('minutes_in_period', s.colHours),
                ('minutes_in_total', s.colAllHours),
                ('invoiced_before_tax', s.colInvoicedAll),
                ('per_hour', s.mHourly),
              ],
              rows: [
                for (final MapEntry(key: client, value: all) in clients.entries)
                  [
                    ...cells(all, Cell(client.isEmpty ? s.notSet : client)),
                    Cell(
                      switch (books.hourlyRates(period, client: client)) {
                        [] => '–',
                        final rates => rates.map(f.money).join('\n'),
                      },
                      file: [
                        for (final m in books.hourlyRates(
                          period,
                          client: client,
                        ))
                          fileValue(PerOne(const [], value: m)),
                      ].join('; '),
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Iterable<(Ref, Duration)> _pairs(Hours hours) => [
    for (final ref in hours.refs) (ref, ref.time!),
  ];

  // Forecast -----------------------------------------------------------------

  void _forecast() {
    final all = books.forecast(view.days);
    final horizon = s.rangeDates(
      f.day(books.today),
      f.day(plusDays(books.today, view.days)),
    );
    _add(
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TapishSegmented<int>(
          options: {30: s.next30, 60: s.next60, 90: s.next90},
          value: view.days,
          onChanged: (days) => go(view.but(days: days)),
        ),
      ),
    );
    if (all.isEmpty) {
      _add(
        StateMessage(
          icon: TapishIcons.analytics,
          title: s.nothingExpected(view.days),
          text: s.nothingExpectedText,
        ),
      );
    }
    for (final e in all) {
      List<Cell> row(String name, String file, List<(Ref, Money)> of) => [
        Cell(name, file: file),
        _cell(Measure.expected, Sums(of), f.money(e.sum(of))),
      ];
      page.records ??= e.figure;
      page.recordsOf = Measure.expected;
      _add(
        TileGrid([
          Tile(Measure.expected, e.figure, name: s.expectedDays(view.days)),
        ], onHow: (m, figure) => how(m, figure, about: horizon)),
      );
      _add(
        ReportPart(
          title: '${e.currency} · ${s.invoicedOpen}',
          children: [
            _table(
              ReportTable(
                id: 'forecast-${e.currency}-invoiced',
                title: '${e.currency} · ${s.invoicedOpen}',
                columns: [('part', s.colWhat), ('amount', s.costAmount)],
                rows: [
                  row(s.lateNow, 'overdue', e.late),
                  row(s.dueInside, 'due', e.due),
                  row(s.dueLater, 'later', e.later),
                ],
              ),
            ),
          ],
        ),
      );
      _add(
        ReportPart(
          title: '${e.currency} · ${s.agreedOpen}',
          children: [
            _table(
              ReportTable(
                id: 'forecast-${e.currency}-agreed',
                title: '${e.currency} · ${s.agreedOpen}',
                columns: [('part', s.colWhat), ('amount', s.costAmount)],
                rows: [
                  row(s.recurringRow, 'recurring', e.recurring),
                  row(s.milestonesRow, 'milestones', e.milestones),
                  if (e.noDate.isNotEmpty)
                    row(s.milestonesNoDate, 'no_date', e.noDate),
                ],
              ),
            ),
          ],
        ),
      );
      final title = '${e.currency} · ${view.days == 90 ? s.byMonth : s.byWeek}';
      _add(
        ReportPart(
          title: title,
          children: [
            _table(
              ReportTable(
                id: 'forecast-${e.currency}',
                title: title,
                columns: [
                  ('dates', s.colWeek),
                  ('invoiced', s.mInvoiced),
                  ('agreed', s.colAgreed),
                  ('total', s.totalWord),
                ],
                rows: [
                  for (final (p, invoiced, agreed) in e.steps)
                    [
                      Cell(s.rangeDates(f.day(p.from), f.day(p.to))),
                      for (final money in [
                        invoiced,
                        agreed,
                        Money(invoiced.minor + agreed.minor, e.currency),
                      ])
                        Cell(
                          f.money(money),
                          file: fileValue(PerOne(const [], value: money)),
                        ),
                    ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    _add(_quiet(s.estimateNote));
    _add(_link(s.openPipelineForecast, Routes.forecast));
  }

  // Done for you -------------------------------------------------------------

  void _doneForYou() {
    page
      ..records = books.automatic(period)
      ..recordsOf = Measure.done;
    _add(
      _tiles([
        _tile(Measure.done, books.automatic),
        _tile(Measure.undone, books.undone),
      ]),
    );
    final groups = books.doneByGroup(period);
    _add(
      ReportPart(
        title: s.doneInPeriod(books.automatic(period).n),
        children: [
          _table(
            ReportTable(
              id: 'done-for-you',
              title: s.tabAutopilot,
              columns: [('group', s.colWhat), ('count', s.colTimes)],
              rows: [
                for (final MapEntry(key: group, value: count) in groups.entries)
                  [
                    Cell(doneGroupWord(s, group), file: group.name),
                    _cell(Measure.done, count),
                  ],
              ],
            ),
          ),
          _link(s.openActivity, Routes.activity),
        ],
      ),
    );
    final sent = books.sentBy(period);
    if (sent.isNotEmpty) {
      _add(
        ReportPart(
          title: s.sentByTitle,
          children: [
            _table(
              ReportTable(
                id: 'sent-by-automation',
                title: s.sentByTitle,
                columns: [('name', s.automations), ('sent', s.colTimes)],
                rows: [
                  for (final row in sent)
                    [
                      Cell(row.name.isEmpty ? 'Tapish' : row.name),
                      _cell(Measure.done, row.sent),
                    ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    final wait = books.oldestWait;
    _add(
      ReportPart(
        title: s.approvalsTitle,
        children: [
          _tiles([
            _tile(Measure.prepared, books.prepared),
            _tile(Measure.approved, (p) => books.answered(p, 'done')),
            _tile(Measure.skipped, (p) => books.answered(p, 'skipped')),
            _tile(Measure.gone, (p) => books.answered(p, 'gone')),
            _tile(Measure.wait, books.approvalWait),
          ]),
          _say(
            [
              s.waitingForYou(books.waiting),
              if (wait != null) s.oldestWaits(lengthWords(s, f, wait)),
            ].join(' '),
          ),
        ],
      ),
    );
    _add(_quiet(s.noTimeSaved));
  }

  // Team ---------------------------------------------------------------------

  void _team() {
    if (!manages) _add(_say(s.teamOwnOnly));
    final names = {
      for (final p in people) p.id: p.name.isEmpty ? p.email ?? '' : p.name,
    };
    final known = {
      for (final p in people)
        if (manages || p.id == me) p.id,
      if (manages) ...{
        '',
        for (final l in books.leads) l.lead.assignedTo ?? '',
        for (final p in books.papers) ?p.fields['created_by'] as String?,
        for (final t in books.times) ?t.fields['account_id'] as String?,
      },
    };
    String word(String id) =>
        id.isEmpty ? s.teamNobody : names[id] ?? s.teamGone;
    final rows =
        [
          for (final id in known)
            (id: id, books: books.where(Filters(members: {id}))),
        ].where(
          (r) =>
              names.containsKey(r.id) ||
              r.books.captured(period).n > 0 ||
              r.books.contacted(period).n > 0 ||
              r.books.proposals(period).n > 0,
        );
    if (people.length < 2) {
      _add(
        ReportPart(
          title: s.team,
          text: s.teamEmpty,
          children: [if (manages) _link(s.team, Routes.team)],
        ),
      );
    }
    ReportTable table(
      String id,
      String title,
      List<(String, String, Measure, Figure Function(Books b))> columns,
    ) => ReportTable(
      id: 'team-$id',
      title: title,
      columns: [
        ('person', s.filterMember),
        for (final (key, name, _, _) in columns) (key, name),
      ],
      rows: [
        for (final row in rows)
          [
            Cell(word(row.id)),
            for (final (_, _, measure, of) in columns)
              _cell(measure, of(row.books)),
          ],
      ],
    );
    for (final (id, title, columns) in [
      (
        'leads',
        s.leads,
        <(String, String, Measure, Figure Function(Books b))>[
          ('captured', s.colCaptured, Measure.leads, (b) => b.captured(period)),
          (
            'contacted',
            s.mContacted,
            Measure.contacted,
            (b) => b.contacted(period),
          ),
          (
            'reply_rate',
            s.mReplyRate,
            Measure.replyRate,
            (b) => b.replyRate(period),
          ),
          ('won', s.colWon, Measure.won, (b) => b.won(period)),
          ('lost', s.colLost, Measure.lost, (b) => b.lost(period)),
          ('win_rate', s.mWinRate, Measure.winRate, (b) => b.winRate(period)),
          (
            'first_contact_minutes',
            s.mResponse,
            Measure.response,
            (b) => b.response(period),
          ),
        ],
      ),
      (
        'proposals-money',
        '${s.proposalsTab} · ${s.moneyPlace}',
        <(String, String, Measure, Figure Function(Books b))>[
          ('sent', s.mSent, Measure.sent, (b) => b.proposals(period)),
          (
            'acceptance_rate',
            s.mAcceptRate,
            Measure.acceptRate,
            (b) => b.acceptRate(period),
          ),
          (
            'invoiced',
            s.mInvoiced,
            Measure.invoiced,
            (b) => b.invoiced(period),
          ),
          ('paid', s.mPaid, Measure.paid, (b) => b.paid(period)),
        ],
      ),
      (
        'time',
        s.tabTime,
        <(String, String, Measure, Figure Function(Books b))>[
          ('minutes', s.mHours, Measure.hours, (b) => b.hours(period)),
          (
            'billable_minutes',
            s.mBillable,
            Measure.billable,
            (b) => b.hours(period, billable: true),
          ),
        ],
      ),
    ]) {
      _add(
        ReportPart(title: title, children: [_table(table(id, title, columns))]),
      );
    }
  }
}

/// The ways a lead can come in, for a filter: only those that are used.
List<LeadSource> usedSources(Books books) => [
  for (final source in LeadSource.values)
    if (books.leads.any((l) => l.lead.source == source)) source,
];
