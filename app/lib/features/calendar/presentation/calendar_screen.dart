import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/calendar/domain/calendar_item.dart';
import 'package:tapish/features/calendar/presentation/block_time.dart';
import 'package:tapish/features/calendar/presentation/calendar_words.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/crm/presentation/task_tile.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/assigned.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum CalendarView { agenda, week, month }

const _viewKey = 'calendar.view';
const double _hour = 48;

/// CAL-01.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late CalendarView? _chosen = CalendarView.values
      .asNameMap()[ref.read(preferencesProvider).getString(_viewKey)];
  DateTime _day = dayOf(DateTime.now());
  final Set<ItemKind> _hidden = {};

  DateTime get _today => dayOf(DateTime.now());

  Future<void> _ask(DateTime day, [int? minutes]) async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final block = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: minutes == null
            ? f.day(day)
            : s.dayAtTime(f.day(day), f.time(DateTime(2000, 1, 1, 0, minutes))),
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Column(
          children: [
            MenuRow(
              label: s.addTaskHere,
              icon: TapishIcons.check,
              onPressed: () => Navigator.pop(context, false),
            ),
            MenuRow(
              label: s.blockThis,
              icon: TapishIcons.lock,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (block == null || !mounted) return;
    if (block) {
      await _block(day, minutes);
    } else {
      await showTaskForm(context, day: day, minutes: minutes);
    }
  }

  Future<void> _block([DateTime? day, int? minutes]) => showTapishDialog<void>(
    context,
    (_) => BlockTime(day: day, minutes: minutes),
  );

  void _open(CalendarItem item) {
    if (item.booking case final booking?) {
      context.go(Routes.booking(booking.id));
    } else if (item.busy case final busy? when busy.outside) {
      unawaited(_elsewhere(busy));
    } else if (item.busy case final busy?) {
      unawaited(showTapishDialog<void>(context, (_) => BlockTime(busy: busy)));
    } else if (item.task case final task?) {
      unawaited(showTaskForm(context, task: task));
    } else if (item.leadId case final lead?) {
      context.go(Routes.myLead(lead));
    } else if (item.clientId case final client?) {
      context.go(Routes.client(client));
    }
  }

  /// A busy time of another calendar is only shown here.
  Future<void> _elsewhere(BusyTime busy) async {
    final s = Strings.of(context);
    final settings = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: busy.label,
        text: s.busyElsewhere,
        actions: [
          TapishButton(
            label: s.calendars,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, true),
          ),
          TapishButton(
            label: s.gotIt,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
    if (mounted && (settings ?? false)) context.go(Routes.calendars);
  }

  void _list(DateTime day, List<CalendarItem> items) => unawaited(
    showTapishDialog<void>(
      context,
      (dialog) => TapishDialog(
        title: Formats.of(context).day(day),
        actions: [
          TapishButton(
            label: Strings.of(context).gotIt,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(dialog),
          ),
        ],
        child: Column(
          children: [
            for (final item in items)
              _Row(
                item: item,
                onOpen: () {
                  Navigator.pop(dialog);
                  _open(item);
                },
              ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final phone = width < TapishLayout.breakpointRail;
    final onlyAgenda = width < 360 || (phone && scale >= 1.5);
    final view = onlyAgenda
        ? CalendarView.agenda
        : _chosen ?? (phone ? CalendarView.agenda : CalendarView.week);
    final tasks = ref.watch(tasksProvider);
    final bookings = ref.watch(bookingsProvider);
    final mine = ref.watch(shownToMeProvider);
    final online = ref.watch(onlineProvider).value ?? true;
    final all = calendarItems(
      tasks: [
        for (final task in tasks.value ?? const <Task>[])
          if (mine(task.assignedTo)) task,
      ],
      enrolments: ref.watch(enrolmentsProvider).value ?? const <Enrolment>[],
      messages: ref.watch(messagesProvider).value ?? const <Message>[],
      bookings: bookings.value ?? const [],
      busy: ref.watch(busyTimesProvider).value ?? const <BusyTime>[],
    );
    final items = [
      for (final item in all)
        if (!_hidden.contains(item.kind)) item,
    ];
    final days = phone ? 3 : 7;
    final first = switch (view) {
      CalendarView.agenda => _day,
      CalendarView.week =>
        phone
            ? _day
            : DateTime(
                _day.year,
                _day.month,
                _day.day - (_day.weekday - f.weekStart) % 7,
              ),
      CalendarView.month => DateTime(_day.year, _day.month),
    };
    void move(int by) => setState(
      () => _day = switch (view) {
        CalendarView.agenda => DateTime(
          _day.year,
          _day.month,
          _day.day + 7 * by,
        ),
        CalendarView.week => DateTime(
          _day.year,
          _day.month,
          _day.day + days * by,
        ),
        CalendarView.month => DateTime(_day.year, _day.month + by),
      },
    );
    void toToday() => setState(() => _day = _today);

    final loading = !tasks.hasValue || !bookings.hasValue;
    final body = tasks.hasError || bookings.hasError
        ? StateMessage(
            icon: TapishIcons.error,
            title: s.calendarError,
            action: s.tryAgain,
            onAction: () => ref
              ..invalidate(tasksProvider)
              ..invalidate(bookingsProvider),
          )
        : loading
        ? ListSkeleton(label: s.startLoading)
        : all.isNotEmpty && items.isEmpty
        ? StateMessage(
            icon: TapishIcons.filter,
            title: s.calendarHidden,
            action: s.showEverything,
            onAction: () => setState(_hidden.clear),
          )
        : switch (view) {
            CalendarView.agenda => _Agenda(
              first: first,
              items: items,
              onOpen: _open,
              onAdd: () => showTaskForm(context),
            ),
            CalendarView.week => _Week(
              first: first,
              days: days,
              items: items,
              titlesOnly: scale >= 1.3,
              onOpen: _open,
              onList: _list,
              onEmpty: _ask,
            ),
            CalendarView.month => _Month(
              month: first,
              day: _day,
              wide: width >= TapishLayout.breakpointTwoPane,
              items: items,
              onOpen: _open,
              onList: _list,
              onDay: (day) => setState(() => _day = day),
              onEmpty: _ask,
            ),
          };

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyT): toToday,
        const SingleActivator(LogicalKeyboardKey.pageUp): () => move(-1),
        const SingleActivator(LogicalKeyboardKey.pageDown): () => move(1),
      },
      child: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
        ),
        children: [
          ScreenHeader(title: s.calendar),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s3,
              children: [
                if (!online)
                  TapishBanner(
                    title: s.calendarOffline,
                    kind: BannerKind.offline,
                  ),
                Wrap(
                  spacing: TapishSpace.s3,
                  runSpacing: TapishSpace.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (ref.watch(teammatesProvider).isNotEmpty)
                      const MineSwitch(),
                    if (!onlyAgenda)
                      TapishSegmented<CalendarView>(
                        options: {
                          CalendarView.agenda: s.viewAgenda,
                          CalendarView.week: s.viewWeek,
                          CalendarView.month: s.viewMonth,
                        },
                        value: view,
                        onChanged: (to) {
                          setState(() => _chosen = to);
                          unawaited(
                            ref
                                .read(preferencesProvider)
                                .setString(_viewKey, to.name),
                          );
                        },
                      ),
                    TapishButton(
                      label: s.addTask,
                      icon: TapishIcons.plus,
                      onPressed: () => showTaskForm(context),
                    ),
                    TapishButton(
                      label: s.blockTime,
                      icon: TapishIcons.lock,
                      kind: ButtonKind.secondary,
                      onPressed: _block,
                    ),
                    TapishButton(
                      label: s.feedAdd,
                      icon: TapishIcons.link,
                      kind: ButtonKind.ghost,
                      onPressed: () => context.go(Routes.calendars),
                    ),
                  ],
                ),
                Wrap(
                  spacing: TapishSpace.s1,
                  runSpacing: TapishSpace.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TapishButton(
                      label: s.today,
                      kind: ButtonKind.secondary,
                      onPressed: toToday,
                    ),
                    TapishIconButton(
                      icon: TapishIcons.chevronStart,
                      label: s.earlier,
                      onPressed: () => move(-1),
                    ),
                    TapishIconButton(
                      icon: TapishIcons.chevronEnd,
                      label: s.laterPeriod,
                      onPressed: () => move(1),
                    ),
                    TapishButton(
                      label: view == CalendarView.month
                          ? f.month(first)
                          : f.day(first),
                      icon: TapishIcons.calendar,
                      kind: ButtonKind.ghost,
                      onPressed: () async {
                        final day = await pickDay(
                          context,
                          s.chooseDate,
                          selected: _day,
                        );
                        if (day != null) setState(() => _day = day);
                      },
                    ),
                  ],
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: TapishSpace.s2,
                    children: [
                      for (final kind in ItemKind.values)
                        PickChip(
                          text: kind.word(s),
                          selected: !_hidden.contains(kind),
                          spoken: _hidden.contains(kind)
                              ? s.kindHidden(kind.word(s))
                              : s.kindShown(kind.word(s)),
                          onPressed: () => setState(
                            () => _hidden.contains(kind)
                                ? _hidden.remove(kind)
                                : _hidden.add(kind),
                          ),
                        ),
                    ],
                  ),
                ),
                if (ref.watch(deviceZoneProvider).value case final zone?)
                  Text(
                    s.timesIn(zoneWords(zone)),
                    style: TapishType.bodySm.copyWith(
                      color: context.colors.ink2,
                    ),
                  ),
                body,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One item with its time above its title. Nothing in it is cut.
class _Row extends ConsumerWidget {
  const _Row({required this.item, required this.onOpen});

  final CalendarItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final over = itemOver(s, item, now);
    final task = item.task;
    return Row(
      children: [
        Expanded(
          child: Pressable(
            onPressed: onOpen,
            label: itemSpoken(s, f, item, now),
            excludeChild: true,
            builder: (context, state) => Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: TapishSize.touch),
              padding: const EdgeInsets.all(TapishSpace.s2),
              decoration: BoxDecoration(
                color: stateLayer(c, state),
                borderRadius: BorderRadius.circular(TapishRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s3,
                children: [
                  TapishIcon(item.kind.icon, color: c.ink2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TabularText(
                          [
                            itemTime(s, f, item),
                            ?theirTime(s, f, item),
                            item.kind.word(s),
                            ?over,
                          ].join(' · '),
                          style: TapishType.bodySm.copyWith(color: c.ink2),
                        ),
                        Text(
                          itemTitle(s, item),
                          style: TapishType.body.copyWith(
                            color: over == null ? c.ink : c.ink3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (task != null && task.open)
          TapishIconButton(
            icon: TapishIcons.check,
            label: s.taskSpoken(task.title, s.notDone),
            onPressed: () => unawaited(finishTask(context, ref, task)),
          ),
      ],
    );
  }
}

class _Agenda extends StatefulWidget {
  const _Agenda({
    required this.first,
    required this.items,
    required this.onOpen,
    required this.onAdd,
  });

  final DateTime first;
  final List<CalendarItem> items;
  final void Function(CalendarItem item) onOpen;
  final VoidCallback onAdd;

  @override
  State<_Agenda> createState() => _AgendaState();
}

class _AgendaState extends State<_Agenda> {
  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final today = dayOf(now);
    final first = widget.first;
    // A long blocked time stands on each of its days, for eight weeks ahead.
    final days = <DateTime, List<CalendarItem>>{if (first == today) today: []};
    for (var i = 0; i < 56; i++) {
      final day = DateTime(first.year, first.month, first.day + i);
      final on = [
        for (final item in widget.items)
          if (item.isOn(day)) item,
      ];
      if (on.isNotEmpty) days[day] = on;
    }
    if (days.values.every((items) => items.isEmpty)) {
      return StateMessage(
        icon: TapishIcons.calendar,
        title: s.calendarEmpty,
        text: s.calendarEmptyText,
        action: s.addTask,
        onAction: widget.onAdd,
      );
    }
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final MapEntry(key: day, value: items) in days.entries) ...[
              Container(
                margin: const EdgeInsets.only(top: TapishSpace.s4),
                padding: const EdgeInsets.only(bottom: TapishSpace.s1),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.rule)),
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    '${weekdayOf(f, day)}, ${dayWords(s, f, day, now)}',
                    style: TapishType.label.copyWith(color: c.ink),
                  ),
                ),
              ),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(TapishSpace.s2),
                  child: Text(
                    s.nothingToday,
                    style: TapishType.body.copyWith(color: c.ink2),
                  ),
                ),
              for (final item in items)
                _Row(item: item, onOpen: () => widget.onOpen(item)),
            ],
          ],
        ),
      ),
    );
  }
}

String weekdayOf(Formats f, DateTime day) =>
    f.weekdays[(day.weekday - f.weekStart) % 7];

/// A small item in a grid.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.item,
    required this.onOpen,
    this.withTime = false,
    this.withIcon = true,
    this.lines = 1,
  });

  final CalendarItem item;
  final VoidCallback onOpen;
  final bool withTime;
  final bool withIcon;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final over = itemOver(s, item, DateTime.now()) != null;
    final ink = over ? c.ink3 : c.ink;
    final spoken = itemSpoken(s, f, item, DateTime.now());
    return Tooltip(
      message: spoken,
      excludeFromSemantics: true,
      child: Pressable(
        onPressed: onOpen,
        label: spoken,
        excludeChild: true,
        minTarget: false,
        insetRing: true,
        radius: TapishRadius.sm,
        builder: (context, state) => Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: TapishSpace.s1h,
            vertical: TapishSpace.half,
          ),
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              stateLayer(c, state),
              item.kind == ItemKind.busy ? c.bg2 : c.surfaceRaised,
            ),
            border: Border.all(
              color: item.kind == ItemKind.booking ? c.ink : c.ruleStrong,
            ),
            borderRadius: BorderRadius.circular(TapishRadius.sm),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s1,
            children: [
              if (withIcon)
                TapishIcon(
                  item.kind.icon,
                  size: TapishSize.glyph,
                  color: c.ink2,
                ),
              Expanded(
                child: Text(
                  withTime && !item.allDay
                      ? '${f.time(item.starts)} ${itemTitle(s, item)}'
                      : itemTitle(s, item),
                  style: TapishType.caption.copyWith(color: ink),
                  overflow: TextOverflow.fade,
                  maxLines: lines,
                  softWrap: lines > 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Week extends StatefulWidget {
  const _Week({
    required this.first,
    required this.days,
    required this.items,
    required this.titlesOnly,
    required this.onOpen,
    required this.onList,
    required this.onEmpty,
  });

  final DateTime first;
  final int days;
  final List<CalendarItem> items;
  final bool titlesOnly;
  final void Function(CalendarItem item) onOpen;
  final void Function(DateTime day, List<CalendarItem> items) onList;
  final void Function(DateTime day, int minutes) onEmpty;

  @override
  State<_Week> createState() => _WeekState();
}

class _WeekState extends State<_Week> {
  final _scroll = ScrollController(initialScrollOffset: 8 * _hour - 8);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final scaler = MediaQuery.textScalerOf(context);
    final gutter = scaler.scale(f.clock24 ? 44 : 60);
    final days = [
      for (var i = 0; i < widget.days; i++)
        DateTime(widget.first.year, widget.first.month, widget.first.day + i),
    ];
    final whole = {
      for (final day in days)
        day: [
          for (final item in widget.items)
            if (item.allDay && item.isOn(day)) item,
        ],
    };

    Widget column(DateTime day) {
      final next = DateTime(day.year, day.month, day.day + 1);
      final (:placed, :more) = sideBySide([
        for (final item in widget.items)
          if (!item.allDay && item.isOn(day)) item,
      ]);
      double at(DateTime t) => t.isBefore(day)
          ? 0
          : !t.isBefore(next)
          ? 24 * _hour
          : (t.hour + t.minute / 60) * _hour;
      return LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth - 2;
          Widget place(
            DateTime from,
            DateTime to,
            int lane,
            int lanes,
            Widget w,
          ) {
            final top = min(at(from), 24 * _hour - 24);
            return Positioned(
              top: top,
              height: max(24, at(to) - top) - 1,
              left: 1 + width / lanes * lane,
              width: width / lanes - 1,
              child: w,
            );
          }

          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // The buttons above the grid do the same for the keyboard.
                  excludeFromSemantics: true,
                  onTapUp: (tap) => widget.onEmpty(
                    day,
                    (tap.localPosition.dy / _hour * 2).floor().clamp(0, 47) *
                        30,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: c.rule)),
                    ),
                  ),
                ),
              ),
              for (final p in placed)
                place(
                  p.item.starts,
                  p.item.ends,
                  p.lane,
                  p.lanes,
                  _Tile(
                    item: p.item,
                    withTime: !widget.titlesOnly,
                    withIcon: width / p.lanes > 70,
                    lines: at(p.item.ends) - at(p.item.starts) >= 40 ? 3 : 1,
                    onOpen: () => widget.onOpen(p.item),
                  ),
                ),
              for (final hidden in more)
                place(
                  hidden.first.starts,
                  hidden.first.starts,
                  2,
                  3,
                  _More(
                    count: hidden.length,
                    onPressed: () => widget.onList(day, hidden),
                  ),
                ),
              if (dayOf(now) == day)
                Positioned(
                  top: at(now),
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Container(height: 2, color: c.crimson),
                  ),
                ),
            ],
          );
        },
      );
    }

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: gutter),
            for (final day in days)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(TapishSpace.half),
                  child: Column(
                    spacing: TapishSpace.half,
                    children: [
                      Semantics(
                        header: true,
                        label: f.day(day),
                        excludeSemantics: true,
                        child: Text(
                          '${weekdayOf(f, day)} ${day.day}',
                          textAlign: TextAlign.center,
                          style: TapishType.labelSm.copyWith(
                            color: day == dayOf(now) ? c.ink : c.ink2,
                            decoration: day == dayOf(now)
                                ? TextDecoration.underline
                                : null,
                          ),
                        ),
                      ),
                      for (final item in whole[day]!.take(3))
                        _Tile(item: item, onOpen: () => widget.onOpen(item)),
                      if (whole[day]!.length > 3)
                        _More(
                          count: whole[day]!.length - 3,
                          onPressed: () => widget.onList(day, whole[day]!),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        Container(
          height: (MediaQuery.sizeOf(context).height - 330).clamp(300, 900),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.ruleStrong)),
          ),
          child: SingleChildScrollView(
            controller: _scroll,
            child: SizedBox(
              height: 24 * _hour,
              child: CustomPaint(
                painter: _Hours(c.rule, gutter),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeSemantics(
                      child: SizedBox(
                        width: gutter,
                        child: Stack(
                          children: [
                            for (var h = 1; h < 24; h++)
                              Positioned(
                                top: h * _hour - scaler.scale(8),
                                left: 0,
                                child: TabularText(
                                  f.time(DateTime(2000, 1, 1, h)),
                                  style: TapishType.caption.copyWith(
                                    color: c.ink2,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    for (final day in days) Expanded(child: column(day)),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (widget.items.every((i) => !days.any(i.isOn)))
          Padding(
            padding: const EdgeInsets.all(TapishSpace.s3),
            child: Text(
              s.calendarEmpty,
              style: TapishType.body.copyWith(color: c.ink2),
            ),
          ),
      ],
    );
  }
}

class _Hours extends CustomPainter {
  const _Hours(this.color, this.gutter);

  final Color color;
  final double gutter;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var h = 1; h < 24; h++) {
      canvas.drawLine(
        Offset(gutter, h * _hour),
        Offset(size.width, h * _hour),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Hours old) => old.color != color || old.gutter != gutter;
}

class _More extends StatelessWidget {
  const _More({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    minTarget: false,
    insetRing: true,
    radius: TapishRadius.sm,
    builder: (context, state) => Text(
      Strings.of(context).moreItems(count),
      maxLines: 1,
      style: TapishType.caption.copyWith(
        color: context.colors.ink,
        decoration: TextDecoration.underline,
      ),
    ),
  );
}

class _Month extends StatelessWidget {
  const _Month({
    required this.month,
    required this.day,
    required this.wide,
    required this.items,
    required this.onOpen,
    required this.onList,
    required this.onDay,
    required this.onEmpty,
  });

  final DateTime month;
  final DateTime day;

  /// With titles in the days. Otherwise a day has a number, and its items are
  /// under the grid.
  final bool wide;
  final List<CalendarItem> items;
  final void Function(CalendarItem item) onOpen;
  final void Function(DateTime day, List<CalendarItem> items) onList;
  final ValueChanged<DateTime> onDay;
  final void Function(DateTime day) onEmpty;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final today = dayOf(DateTime.now());
    final before = (month.weekday - f.weekStart) % 7;
    final weeks =
        ((before + DateUtils.getDaysInMonth(month.year, month.month)) / 7)
            .ceil();
    List<CalendarItem> on(DateTime day) => [
      for (final item in items)
        if (item.isOn(day)) item,
    ];

    Widget cell(DateTime d) {
      final mine = on(d);
      final inMonth = d.month == month.month;
      final number = Text(
        '${d.day}',
        style: TapishType.labelSm.copyWith(
          color: inMonth ? c.ink : c.ink3,
          decoration: d == today ? TextDecoration.underline : null,
        ),
      );
      final box = BoxDecoration(
        border: Border.all(
          color: !wide && d == day ? c.ink : c.rule,
          width: !wide && d == day ? 2 : 1,
        ),
      );
      if (!wide) {
        return Pressable(
          onPressed: () => onDay(d),
          selected: d == day,
          insetRing: true,
          radius: 0,
          label: '${f.day(d)}, ${s.itemsCount(mine.length)}',
          excludeChild: true,
          builder: (context, state) => Container(
            constraints: const BoxConstraints(minHeight: 56),
            width: double.infinity,
            padding: const EdgeInsets.all(TapishSpace.s1),
            decoration: box.copyWith(color: stateLayer(c, state)),
            child: Column(
              children: [
                number,
                if (mine.isNotEmpty)
                  Text(
                    f.integer(mine.length),
                    style: TapishType.caption.copyWith(color: c.ink2),
                  ),
              ],
            ),
          ),
        );
      }
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () => onEmpty(d),
        child: Container(
          constraints: const BoxConstraints(minHeight: 112),
          padding: const EdgeInsets.all(TapishSpace.s1),
          decoration: box,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.half,
            children: [
              Semantics(label: f.day(d), excludeSemantics: true, child: number),
              for (final item in mine.take(3))
                _Tile(item: item, withTime: true, onOpen: () => onOpen(item)),
              if (mine.length > 3)
                _More(count: mine.length - 3, onPressed: () => onList(d, mine)),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (final day in f.weekdays)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(TapishSpace.s1),
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: TapishType.caption.copyWith(color: c.ink2),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (var week = 0; week < weeks; week++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: cell(
                      DateTime(
                        month.year,
                        month.month,
                        1 - before + week * 7 + i,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (!wide) ...[
          Padding(
            padding: const EdgeInsets.only(top: TapishSpace.s4),
            child: Semantics(
              header: true,
              child: Text(
                f.day(day),
                style: TapishType.label.copyWith(color: c.ink),
              ),
            ),
          ),
          if (on(day).isEmpty)
            Text(s.nothingDay, style: TapishType.body.copyWith(color: c.ink2)),
          for (final item in on(day))
            _Row(item: item, onOpen: () => onOpen(item)),
        ],
      ],
    );
  }
}
