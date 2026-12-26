import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/analytics/domain/figure.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/analytics/presentation/report_words.dart';
import 'package:tapish/features/automation/domain/automation.dart' show Done;
import 'package:tapish/features/automation/presentation/automation_words.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// ANA-08: what a number means, and the records it is made of.
Future<void> showHow(
  BuildContext context, {
  required Measure measure,
  required Figure figure,
  required List<Paper> papers,
  String? about,
}) => showTapishDialog<void>(context, (dialog) {
  final s = Strings.of(dialog);
  final f = Formats.of(dialog);
  final c = dialog.colors;
  final (name, meaning) = measure.words(s);
  final (value, detail) = figureWords(s, f, figure);
  final refs = figure.refs;
  const most = 50;
  return TapishDialog(
    title: name,
    text: meaning,
    actions: [
      TapishButton(label: s.gotIt, onPressed: () => Navigator.pop(dialog)),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (about != null)
          Text(about, style: TapishType.bodySm.copyWith(color: c.ink2)),
        TabularText(value, style: TapishType.heading.copyWith(color: c.ink)),
        if (detail.isNotEmpty)
          Text(detail, style: TapishType.bodySm.copyWith(color: c.ink2)),
        const SizedBox(height: TapishSpace.s4),
        Overline(s.recordsBehind),
        const SizedBox(height: TapishSpace.s1),
        if (refs.isEmpty)
          Text(s.recordsNone, style: TapishType.body.copyWith(color: c.ink2)),
        for (final ref in refs.take(most))
          MenuRow(
            label: ref.kind == RefKind.done
                ? doneWords(
                    s,
                    Done(ref.id, {
                      'what': ref.target,
                      'facts': {'title': ref.title},
                    }),
                  )
                : ref.title.isEmpty
                ? s.numberNone
                : ref.title,
            detail: [
              if (ref.day case final day?) f.day(day),
              if (ref.money case final money?) f.money(money),
              if (ref.time case final time?) lengthWords(s, f, time),
            ].join(' · '),
            onPressed: () {
              Navigator.pop(dialog);
              context.go(_pathOf(ref, papers));
            },
          ),
        if (refs.length > most)
          Text(
            s.recordsMore(refs.length - most),
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
      ],
    ),
  );
});

String _pathOf(Ref ref, List<Paper> papers) => switch (ref.kind) {
  RefKind.lead => '${Routes.myLeads}/${ref.id}',
  RefKind.paper => Routes.paper(papers.firstWhere((p) => p.id == ref.id)),
  RefKind.project => Routes.project(ref.id),
  RefKind.time => switch (ref.target) {
    final project? => Routes.project(project),
    null => Routes.time,
  },
  RefKind.cost => Routes.analyticsCosts,
  RefKind.schedule => Routes.schedule(ref.id),
  RefKind.approval => Routes.automations,
  RefKind.done => Routes.activity,
};

/// What a tile shows: a number and the same one of the period before.
@immutable
class Tile {
  const Tile(this.measure, this.figure, {this.before, this.note, this.name});

  final Measure measure;
  final Figure figure;
  final Figure? before;

  /// In place of the line under the number.
  final String? note;
  final String? name;
}

/// Tiles in as many columns as there is room for. A tile grows with its text.
class TileGrid extends StatelessWidget {
  const TileGrid(this.tiles, {required this.onHow, super.key});

  final List<Tile> tiles;
  final void Function(Measure measure, Figure figure) onHow;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final unit = MediaQuery.textScalerOf(context).scale(168);
      final columns = (box.maxWidth / unit).floor().clamp(1, 4);
      final rows = [
        for (var i = 0; i < tiles.length; i += columns)
          tiles.sublist(i, (i + columns).clamp(0, tiles.length)),
      ];
      return Column(
        spacing: TapishSpace.s3,
        children: [
          for (final row in rows)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TapishSpace.s3,
                children: [
                  for (var i = 0; i < columns; i++)
                    Expanded(
                      child: i < row.length
                          ? _TileBox(row[i], onHow)
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _TileBox extends StatelessWidget {
  const _TileBox(this.tile, this.onHow);

  final Tile tile;
  final void Function(Measure measure, Figure figure) onHow;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final name = tile.name ?? tile.measure.words(s).$1;
    final (value, detail) = figureWords(s, f, tile.figure);
    final change = tile.before == null
        ? ''
        : changeWords(s, f, tile.figure, tile.before!);
    final lines = [
      if (tile.note ?? detail case final line when line.isNotEmpty) line,
      if (change.isNotEmpty) change,
    ];
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    return Tooltip(
      message: s.howCounted,
      excludeFromSemantics: true,
      child: Pressable(
        label: [name, value, ...lines].join(', '),
        excludeChild: true,
        onPressed: () => onHow(tile.measure, tile.figure),
        builder: (context, state) => Container(
          width: double.infinity,
          padding: const EdgeInsets.all(TapishSpace.s4),
          decoration: BoxDecoration(
            color: state.hover || state.pressed ? c.bg2 : c.surfaceRaised,
            border: Border.all(color: c.rule),
            borderRadius: BorderRadius.circular(TapishRadius.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s1,
            children: [
              Text(name, style: TapishType.label.copyWith(color: c.ink2)),
              TabularText(
                value,
                style: TapishType.heading.copyWith(color: c.ink),
              ),
              for (final line in lines) Text(line, style: small),
            ],
          ),
        ),
      ),
    );
  }
}

/// A part of a report under its heading.
class ReportPart extends StatelessWidget {
  const ReportPart({
    required this.title,
    required this.children,
    super.key,
    this.text,
  });

  final String title;
  final String? text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s3,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TapishType.headingSm.copyWith(color: c.ink),
          ),
        ),
        if (text != null)
          Text(text!, style: TapishType.body.copyWith(color: c.ink2)),
        ...children,
      ],
    );
  }
}

/// Lengths side by side, each with its name and its number: the table of
/// itself.
class BarList extends StatelessWidget {
  const BarList(this.bars, {super.key, this.rest, this.whole});

  final List<
    ({String name, String value, double share, VoidCallback onPressed})
  >
  bars;

  /// What stands for the groups that are not shown.
  final ({String name, String value, double share, VoidCallback onPressed})?
  rest;

  /// What a full bar stands for, where that is not the longest of these.
  final double? whole;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final most =
        whole ??
        [
          for (final bar in [...bars, ?rest]) bar.share,
        ].fold<double>(0, (a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final bar in [...bars, ?rest])
          Pressable(
            label: '${bar.name}, ${bar.value}',
            excludeChild: true,
            onPressed: bar.onPressed,
            builder: (context, state) => Container(
              color: state.hover || state.pressed ? c.bg2 : null,
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(vertical: TapishSpace.s1h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TapishSpace.s1,
                children: [
                  Row(
                    spacing: TapishSpace.s3,
                    children: [
                      Expanded(
                        child: Text(
                          bar.name,
                          style: TapishType.body.copyWith(color: c.ink),
                        ),
                      ),
                      TabularText(
                        bar.value,
                        style: TapishType.label.copyWith(color: c.ink),
                      ),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: most == 0 ? 0 : bar.share / most,
                      child: Container(
                        height: TapishSpace.s2,
                        decoration: BoxDecoration(
                          color: c.ink,
                          borderRadius:
                              const BorderRadiusDirectional.horizontal(
                                end: Radius.circular(TapishRadius.xs),
                              ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// One cell: a figure that explains itself, or words.
@immutable
class Cell {
  const Cell(this.text, {this.file, this.figure, this.measure, this.onPressed});

  final String text;

  /// In a file, where that is not the text.
  final Object? file;
  final Figure? figure;
  final Measure? measure;
  final VoidCallback? onPressed;

  Object? get inFile => figure == null ? file ?? text : fileValue(figure!);
}

/// The rows of a table, on the screen and in a file.
@immutable
class ReportTable {
  const ReportTable({
    required this.id,
    required this.title,
    required this.columns,
    required this.rows,
  });

  /// In the name of its file.
  final String id;
  final String title;

  /// The names for the file, which never change, and the ones for people.
  final List<(String, String)> columns;
  final List<List<Cell>> rows;

  List<Map<String, Object?>> get file => [
    for (final row in rows)
      {for (final (i, cell) in row.indexed) columns[i].$1: cell.inFile},
  ];
}

/// Shows a table: in columns where they fit, else each row as a card.
class ReportTableView extends StatelessWidget {
  const ReportTableView(this.table, {required this.onHow, super.key});

  final ReportTable table;
  final void Function(Measure measure, Figure figure) onHow;

  VoidCallback? _open(Cell cell) =>
      cell.onPressed ??
      (cell.figure == null || cell.measure == null
          ? null
          : () => onHow(cell.measure!, cell.figure!));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    Widget words(
      Cell cell,
      String column, {
      required bool end,
      bool card = false,
    }) {
      final open = _open(cell);
      final text = TabularText(
        cell.text,
        textAlign: end ? TextAlign.end : TextAlign.start,
        style: TapishType.body.copyWith(
          color: c.ink,
          decoration: open == null ? null : TextDecoration.underline,
          decorationColor: c.ruleStrong,
        ),
      );
      return open == null
          ? Container(
              constraints: BoxConstraints(minHeight: card ? 32 : 0),
              alignment: card ? AlignmentDirectional.centerEnd : null,
              child: Semantics(label: '$column, ', child: text),
            )
          : Pressable(
              label: '$column, ${cell.text}',
              excludeChild: true,
              // The rows of a card stand close; each is still 32 high.
              minTarget: !card,
              onPressed: open,
              builder: (context, state) => Container(
                constraints: const BoxConstraints(minHeight: 32),
                alignment: end
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                color: state.hover || state.pressed ? c.bg2 : null,
                child: text,
              ),
            );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final need = MediaQuery.textScalerOf(context)
            .scale(120 + 92.0 * (table.columns.length - 1));
        if (box.maxWidth < need) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final row in table.rows)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.rule)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: TapishSpace.s1,
                    children: [
                      DefaultTextStyle.merge(
                        style: TapishType.label,
                        child: words(
                          row.first,
                          table.columns.first.$2,
                          end: false,
                        ),
                      ),
                      for (final (i, cell) in row.indexed.skip(1))
                        Row(
                          spacing: TapishSpace.s3,
                          children: [
                            Expanded(
                              child: ExcludeSemantics(
                                child: Text(table.columns[i].$2, style: small),
                              ),
                            ),
                            Expanded(
                              child: words(
                                cell,
                                table.columns[i].$2,
                                end: true,
                                card: true,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
            ],
          );
        }
        Widget line(List<Widget> cells, {required bool head}) => Container(
          constraints: BoxConstraints(minHeight: head ? 0 : 48),
          padding: EdgeInsets.only(bottom: head ? TapishSpace.s2 : 0),
          alignment: AlignmentDirectional.centerStart,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: head ? c.ruleInk : c.rule,
                width: head ? TapishStroke.emphasis : TapishStroke.hairline,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: head
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.center,
            spacing: TapishSpace.s2,
            children: [
              for (final (i, cell) in cells.indexed)
                Expanded(flex: i == 0 && cells.length < 8 ? 3 : 2, child: cell),
            ],
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: line(head: true, [
                for (final (i, column) in table.columns.indexed)
                  Text(
                    column.$2,
                    textAlign: i == 0 ? TextAlign.start : TextAlign.end,
                    style: small,
                  ),
              ]),
            ),
            for (final row in table.rows)
              line(head: false, [
                for (final (i, cell) in row.indexed)
                  words(cell, table.columns[i].$2, end: i > 0),
              ]),
          ],
        );
      },
    );
  }
}

/// Two amounts for each month, side by side. The table under it has the
/// numbers; a column says its own when it is pointed at.
class MonthBars extends StatelessWidget {
  const MonthBars({
    required this.months,
    required this.names,
    required this.currency,
    super.key,
  });

  final List<(Period, int, int)> months;
  final (String, String) names;
  final String currency;

  static const _height = 160.0;

  @override
  Widget build(BuildContext context) {
    final f = Formats.of(context);
    final c = context.colors;
    // More than two years would be too thin to tell apart.
    final shown = months.length > 24
        ? months.sublist(months.length - 24)
        : months;
    final most = shown.fold<int>(
      0,
      (most, m) => [most, m.$2, m.$3].reduce((a, b) => a > b ? a : b),
    );
    if (most <= 0) return const SizedBox.shrink();
    final small = TapishType.caption.copyWith(color: c.ink2);
    Widget bar(int value, Color color) => Flexible(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 24),
        height: value <= 0 ? 0 : (_height * value / most).clamp(2, _height),
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(TapishRadius.xs),
          ),
        ),
      ),
    );
    Widget key(String name, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: TapishSpace.s2,
      children: [
        Container(width: 12, height: 12, color: color),
        Text(name, style: TapishType.bodySm.copyWith(color: c.ink)),
      ],
    );
    final every = (shown.length / 6).ceil();
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          Wrap(
            spacing: TapishSpace.s4,
            children: [key(names.$1, c.ruleStrong), key(names.$2, c.ink)],
          ),
          TabularText(f.money(Money(most, currency)), style: small),
          Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: c.rule),
                bottom: BorderSide(color: c.ruleStrong),
              ),
            ),
            height: _height + 2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (month, first, second) in shown)
                  Expanded(
                    child: Tooltip(
                      message:
                          '${f.month(month.from)}\n'
                          '${names.$1}: ${f.money(Money(first, currency))}\n'
                          '${names.$2}: ${f.money(Money(second, currency))}',
                      child: Container(
                        height: _height,
                        color: Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: TapishSpace.s1,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 2,
                          children: [
                            bar(first, c.ruleStrong),
                            bar(second, c.ink),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              for (final (i, (month, _, _)) in shown.indexed)
                Expanded(
                  child: Text(
                    i % every == 0 ? f.month(month.from).split(' ').first : '',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: small,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
