import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/calendar/presentation/booking_settings.dart';
import 'package:tapish/features/calendar/presentation/calendar_words.dart';
import 'package:tapish/features/calendar/presentation/free_times.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/mail/presentation/mail_settings.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Whether the ranges of a day are in order and apart.
String? hoursProblem(Strings s, List<(String, String)> ranges) {
  final sorted = [...ranges]..sort((a, b) => a.$1.compareTo(b.$1));
  for (final (i, (from, until)) in sorted.indexed) {
    if (from.compareTo(until) >= 0) return s.busyOrder;
    if (i > 0 && sorted[i - 1].$2.compareTo(from) > 0) return s.hoursOverlap;
  }
  return null;
}

/// BOOK-03.
class BookingHours extends ConsumerStatefulWidget {
  const BookingHours({super.key});

  @override
  ConsumerState<BookingHours> createState() => _BookingHoursState();
}

class _BookingHoursState extends ConsumerState<BookingHours> {
  /// Hours that were changed and cannot be stored as they are.
  Map<int, List<(String, String)>>? _held;
  String? _type;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    final bookings = ref.watch(bookingsProvider).value ?? const <Booking>[];

    return BookingFrame(
      title: s.hoursTitle,
      builder: (setup, page, set) {
        final hours = _held ?? page.hours;
        void change(int day, List<(String, String)> ranges) {
          final next = {
            ...hours,
            day: [...ranges]..sort((a, b) => a.$1.compareTo(b.$1)),
          };
          final bad = next.values.any((r) => hoursProblem(s, r) != null);
          setState(() => _held = next);
          if (bad) return;
          unawaited(
            saveTap(
              context,
              set({'hours': hoursJson(next)}).whenComplete(() {
                if (mounted && identical(_held, next)) {
                  setState(() => _held = null);
                }
              }),
            ),
          );
        }

        final today = dayOf(DateTime.now());
        final off = [
          for (final d in page.daysOff)
            if (!DateTime.parse('${d['to']}').isBefore(today)) d,
        ];
        Future<void> setOff(List<Json> days) =>
            saveTap(context, set({'days_off': days}));
        final types = [
          for (final t in page.types)
            if (t.on) t,
        ];
        final shown =
            types.where((t) => t.id == _type).firstOrNull ?? types.firstOrNull;

        return [
          SettingsSection(
            title: s.hoursTitle,
            text: s.hoursIn(zoneWords(page.timeZone)),
            children: [
              if (!page.hasHours)
                TapishBanner(kind: BannerKind.warning, title: s.hoursNone),
              for (final (i, name) in weekdays(s).indexed)
                _Day(
                  name: name,
                  ranges: hours[i + 1] ?? const [],
                  onChanged: (ranges) => change(i + 1, ranges),
                ),
              if ((hours[1] ?? const []).isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TapishButton(
                    label: s.copyHours,
                    icon: TapishIcons.copy,
                    kind: ButtonKind.ghost,
                    onPressed: hoursProblem(s, hours[1]!) != null
                        ? null
                        : () => saveTap(
                            context,
                            set({
                              'hours': hoursJson({
                                ...page.hours,
                                for (var day = 1; day <= 5; day++)
                                  day: hours[1]!,
                              }),
                            }),
                          ),
                  ),
                ),
              ChoiceField<String>(
                label: s.hoursZone,
                value: page.timeZone,
                options: {
                  for (final zone in {page.timeZone, ...timeZones})
                    zone: zoneWords(zone),
                },
                searchLabel: s.searchRecords,
                nothing: s.noRecord,
                onPicked: (zone) => saveTap(context, set({'time_zone': zone})),
              ),
            ],
          ),
          SettingsSection(
            title: s.daysOff,
            children: [
              for (final d in off)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [
                          dayOffWords(s, f, d),
                          if ('${d['label'] ?? ''}'.isNotEmpty) '${d['label']}',
                        ].join(' · '),
                        style: TapishType.body.copyWith(color: c.ink),
                      ),
                    ),
                    TapishIconButton(
                      icon: TapishIcons.trash,
                      label: s.dayOffRemove(dayOffWords(s, f, d)),
                      onPressed: () async {
                        final before = page.daysOff;
                        await setOff([...before]..remove(d));
                        if (!context.mounted) return;
                        showTapishSnack(
                          context,
                          s.dayOffRemoved,
                          action: s.undo,
                          onAction: () => unawaited(setOff(before)),
                        );
                      },
                    ),
                  ],
                ),
              if (off.isEmpty) Text(s.daysOffCount(0), style: small),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: s.addDaysOff,
                  icon: TapishIcons.plus,
                  kind: ButtonKind.secondary,
                  onPressed: page.daysOff.length >= 100
                      ? null
                      : () async {
                          final added = await showTapishDialog<Json>(
                            context,
                            (_) => _DaysOff(bookings: bookings),
                          );
                          if (added == null) return;
                          await setOff(
                            [...page.daysOff, added]..sort(
                              (a, b) =>
                                  '${a['from']}'.compareTo('${b['from']}'),
                            ),
                          );
                        },
                ),
              ),
            ],
          ),
          if (shown != null)
            SettingsSection(
              title: s.visitorsSee,
              text: s.visitorsSeeText,
              children: [
                if (types.length > 1)
                  ChoiceField<String>(
                    label: s.meetingTypes,
                    value: shown.id,
                    options: {for (final t in types) t.id: t.name},
                    onPicked: (id) => setState(() => _type = id),
                  ),
                FreeTimes(
                  // Read again after each change of the page.
                  key: ValueKey(page.fields.toString()),
                  pageId: page.id,
                  typeId: shown.id,
                ),
              ],
            ),
        ];
      },
    );
  }
}

String dayOffWords(Strings s, Formats f, Json d) {
  final from = f.day(DateTime.parse('${d['from']}'));
  return d['from'] == d['to']
      ? from
      : s.timeRange(from, f.day(DateTime.parse('${d['to']}')));
}

class _Day extends StatelessWidget {
  const _Day({
    required this.name,
    required this.ranges,
    required this.onChanged,
  });

  final String name;
  final List<(String, String)> ranges;
  final ValueChanged<List<(String, String)>> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    String clock(String at) {
      final minutes = minutesOf(at);
      return f.time(DateTime(2000, 1, 1, 0, minutes));
    }

    // The end can also be midnight.
    Map<int, String> ends(String now) => {
      ...timesOfDay(f, also: minutesOf(now) % 1440)..remove(0),
      1440: f.time(DateTime(2000)),
    };
    List<(String, String)> withRange(int i, (String, String) range) => [
      for (final (j, r) in ranges.indexed)
        if (j == i) range else r,
    ];
    final problem = hoursProblem(s, ranges);
    final last = ranges.isEmpty ? null : minutesOf(ranges.last.$2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        TapishCheck(
          kind: CheckKind.toggle,
          label: name,
          value: ranges.isNotEmpty,
          onChanged: (on) => onChanged([if (on) ('10:00', '17:00')]),
        ),
        for (final (i, (from, until)) in ranges.indexed)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: TapishSpace.s2,
            children: [
              Expanded(
                child: ChoiceField<int>(
                  label: s.dayFrom(name),
                  value: minutesOf(from),
                  options: timesOfDay(f, also: minutesOf(from)),
                  onPicked: (at) =>
                      onChanged(withRange(i, (clockText(at), until))),
                ),
              ),
              Expanded(
                child: ChoiceField<int>(
                  label: s.dayUntil(name),
                  value: minutesOf(until),
                  options: ends(until),
                  onPicked: (at) =>
                      onChanged(withRange(i, (from, clockText(at)))),
                ),
              ),
              TapishIconButton(
                icon: TapishIcons.trash,
                label: s.removeHours(clock(from), clock(until), name),
                onPressed: () => onChanged([...ranges]..removeAt(i)),
              ),
            ],
          ),
        if (problem != null)
          TapishBanner(kind: BannerKind.error, title: problem),
        if (last != null && last < 1380 && ranges.length < 6)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(
              label: s.addHours(name),
              icon: TapishIcons.plus,
              kind: ButtonKind.ghost,
              onPressed: () => onChanged([
                ...ranges,
                (clockText(last + 30), clockText((last + 90).clamp(0, 1440))),
              ]),
            ),
          ),
      ],
    );
  }
}

class _DaysOff extends StatefulWidget {
  const _DaysOff({required this.bookings});

  final List<Booking> bookings;

  @override
  State<_DaysOff> createState() => _DaysOffState();
}

class _DaysOffState extends State<_DaysOff> {
  final _label = TextEditingController();
  DateTime? _from;
  DateTime? _to;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final from = _from;
    final to = _to ?? from;
    final bad = from != null && to!.isBefore(from);
    final booked = from == null
        ? 0
        : widget.bookings.where((b) {
            final day = dayOf(b.starts);
            return b.confirmed && !day.isBefore(from) && !day.isAfter(to!);
          }).length;
    return TapishDialog(
      title: s.addDaysOff,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.addDaysOff,
          onPressed: from == null || bad
              ? null
              : () => Navigator.pop(context, <String, Object?>{
                  'from': dayText(from),
                  'to': dayText(to!),
                  'label': _label.text.trim(),
                }),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          DateField(
            label: s.busyFrom,
            value: from,
            onChanged: (day) => setState(() => _from = day),
          ),
          DateField(
            label: s.busyUntil,
            value: to,
            onChanged: (day) => setState(() => _to = day),
          ),
          TapishField(
            label: s.busyLabel,
            controller: _label,
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
          ),
          if (bad) TapishBanner(kind: BannerKind.error, title: s.busyOrder),
          if (booked > 0)
            TapishBanner(
              title: s.dayOffBookings(booked),
              icon: TapishIcons.info,
            ),
        ],
      ),
    );
  }
}
