import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/domain/figure.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/analytics/domain/view.dart';
import 'package:tapish/features/analytics/presentation/report_parts.dart';
import 'package:tapish/features/analytics/presentation/report_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The Monday of the week of [day].
DateTime mondayOf(DateTime day) => plusDays(day, 1 - day.weekday);

/// ANA-11: what one week came to, in a page to read in a minute.
class WeekReport extends ConsumerWidget {
  const WeekReport({required this.view, required this.books, super.key});

  final ReportView view;
  final Books books;

  /// How many weeks can be looked at.
  static const weeks = 12;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = mondayOf(books.today);
    final mondays = [for (var i = 0; i < weeks; i++) plusDays(now, -7 * i)];
    // The last week that is over, until one is chosen.
    final monday = mondays.firstWhere(
      (m) => m == view.week,
      orElse: () => mondays[1],
    );
    final week = Period(monday, plusDays(monday, 6));
    final before = Period(plusDays(monday, -7), plusDays(monday, -1));
    void how(Measure measure, Figure figure) => showHow(
      context,
      measure: measure,
      figure: figure,
      papers: books.papers,
      about: s.rangeDates(f.day(week.from), f.day(week.to)),
    );
    Tile tile(Measure measure, Figure Function(Period p) of) =>
        Tile(measure, of(week), before: of(before));
    final tiles = [
      tile(Measure.leads, books.captured),
      tile(Measure.contacted, books.contacted),
      tile(Measure.sent, books.proposals),
      tile(Measure.won, books.won),
      tile(Measure.lost, books.lost),
      tile(Measure.invoiced, books.invoiced),
      tile(Measure.paid, books.paid),
      tile(Measure.hours, books.hours),
      tile(Measure.done, books.automatic),
    ];
    final quiet = tiles.every((t) => t.figure.refs.isEmpty);
    final late = books.outstanding(late: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s6,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ChoiceField<DateTime>(
              label: s.weekLabel,
              value: monday,
              options: {
                for (final m in mondays)
                  m: s.rangeDates(f.day(m), f.day(plusDays(m, 6))),
              },
              help: monday == now ? s.weekEarlier : null,
              onPicked: (m) => context.go(view.but(week: m).path),
            ),
          ),
        ),
        if (quiet && books.waiting == 0 && late.money.isEmpty)
          Text(s.weekQuiet, style: TapishType.body.copyWith(color: c.ink))
        else ...[
          ReportPart(
            title: s.weekOf(f.day(week.from), f.day(week.to)),
            children: [TileGrid(tiles, onHow: how)],
          ),
          ReportPart(
            title: s.weekNow,
            children: [
              TileGrid([
                Tile(Measure.outstanding, books.outstanding()),
                Tile(Measure.overdue, late),
                Tile(
                  Measure.expected,
                  Sums([for (final e in books.forecast(30)) ...e.figure.all]),
                  name: s.expectedDays(30),
                ),
              ], onHow: how),
              Text(
                s.waitingForYou(books.waiting),
                style: TapishType.body.copyWith(color: c.ink),
              ),
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  TapishButton(
                    label: s.seeDone,
                    kind: ButtonKind.secondary,
                    onPressed: () => context.go(
                      ReportView(
                        report: Report.done,
                        kind: RangeKind.custom,
                        chosen: week,
                      ).path,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }
}
