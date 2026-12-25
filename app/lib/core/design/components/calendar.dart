import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Picks one day from a month. Returns the day, or null.
class CalendarDialog extends StatefulWidget {
  const CalendarDialog({
    required this.title,
    required this.today,
    super.key,
    this.selected,
  });

  final String title;
  final DateTime today;
  final DateTime? selected;

  @override
  State<CalendarDialog> createState() => _CalendarDialogState();
}

class _CalendarDialogState extends State<CalendarDialog> {
  late DateTime _month = DateUtils.dateOnly(
    (widget.selected ?? widget.today).copyWith(day: 1),
  );

  void _move(int months) =>
      setState(() => _month = DateUtils.addMonthsToMonthDate(_month, months));

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final f = Formats.of(context);
    // Weeks start on Monday.
    final before = _month.weekday - 1;
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final weeks = ((before + days) / 7).ceil();
    return TapishDialog(
      title: widget.title,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        children: [
          Row(
            children: [
              TapishIconButton(
                icon: TapishIcons.chevronStart,
                label: s.previousMonth,
                onPressed: () => _move(-1),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    f.month(_month),
                    textAlign: TextAlign.center,
                    style: TapishType.headingSm.copyWith(color: c.ink),
                  ),
                ),
              ),
              TapishIconButton(
                icon: TapishIcons.chevronEnd,
                label: s.nextMonth,
                onPressed: () => _move(1),
              ),
            ],
          ),
          // The spoken name of each day has its month, so these are for the
          // eye only.
          ExcludeSemantics(
            child: Row(
              children: [
                for (final day in Formats.weekdays)
                  Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: TapishType.caption.copyWith(color: c.ink2),
                    ),
                  ),
              ],
            ),
          ),
          for (var week = 0; week < weeks; week++)
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: switch (week * 7 + i - before + 1) {
                      final day when day < 1 || day > days =>
                        const SizedBox.shrink(),
                      final day => _Day(
                        _month.copyWith(day: day),
                        spoken: f.day(_month.copyWith(day: day)),
                        selected: DateUtils.isSameDay(
                          widget.selected,
                          _month.copyWith(day: day),
                        ),
                        today: DateUtils.isSameDay(
                          widget.today,
                          _month.copyWith(day: day),
                        ),
                      ),
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day(
    this.day, {
    required this.spoken,
    required this.selected,
    required this.today,
  });

  final DateTime day;
  final String spoken;
  final bool selected;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onPressed: () => Navigator.pop(context, day),
      label: spoken,
      excludeChild: true,
      selected: selected,
      minTarget: false,
      builder: (context, state) => Container(
        constraints: const BoxConstraints(minHeight: TapishSize.touch),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.ink : stateLayer(c, state),
          border: Border.all(
            color: today && !selected ? c.ruleStrong : Colors.transparent,
          ),
          borderRadius: BorderRadius.circular(TapishRadius.md),
        ),
        child: Text(
          '${day.day}',
          style: TapishType.body
              .copyWith(color: selected ? c.onInk : c.ink)
              .weight(today || selected ? 700 : 500),
        ),
      ),
    );
  }
}
