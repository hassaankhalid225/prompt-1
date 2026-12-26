import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// CAL-03: a time that nobody can book.
class BlockTime extends ConsumerStatefulWidget {
  const BlockTime({super.key, this.busy, this.day, this.minutes});

  /// The time that is changed. Null for a new one.
  final BusyTime? busy;
  final DateTime? day;
  final int? minutes;

  @override
  ConsumerState<BlockTime> createState() => _BlockTimeState();
}

class _BlockTimeState extends ConsumerState<BlockTime> {
  late final BusyTime? _busy = widget.busy;
  late final _label = TextEditingController(text: _busy?.label);
  late bool _allDay = _busy?.allDay ?? false;
  late DateTime _first = dayOf(_busy?.starts ?? widget.day ?? DateTime.now());
  late DateTime _last = _busy == null
      ? _first
      : dayOf(
          _busy.allDay
              ? _busy.ends.subtract(const Duration(minutes: 1))
              : _busy.ends,
        );
  late int _from = _minutes(_busy?.starts) ?? widget.minutes ?? _nextHour();
  late int _until = _minutes(_busy?.ends) ?? (_from + 60).clamp(0, 1425);
  String? _error;
  bool _saving = false;

  static int? _minutes(DateTime? at) =>
      at == null ? null : at.hour * 60 + at.minute;
  static int _nextHour() => ((DateTime.now().hour + 1) * 60).clamp(0, 1380);

  DateTime get _starts => _allDay
      ? _first
      : DateTime(_first.year, _first.month, _first.day, 0, _from);
  DateTime get _ends => _allDay
      ? DateTime(_last.year, _last.month, _last.day + 1)
      : DateTime(_last.year, _last.month, _last.day, 0, _until);

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = Strings.of(context);
    final changes = ref.read(calendarChangesProvider);
    final (starts, ends) = (_starts, _ends);
    final error = !ends.isAfter(starts)
        ? s.busyOrder
        : _busy == null && !ends.isAfter(DateTime.now())
        ? s.busyPast
        : ends.difference(starts) > const Duration(days: 31, hours: 1)
        ? s.busyLong
        : null;
    if (error != null) return setState(() => _error = error);
    if (changes == null || _saving) return;
    setState(() => _saving = true);
    final fields = {
      'starts_at': starts.toUtc().toIso8601String(),
      'ends_at': ends.toUtc().toIso8601String(),
      'all_day': _allDay,
      'label': _label.text.trim(),
    };
    await (_busy == null
        ? changes.addBusy(fields)
        : changes.editBusy(_busy.id, fields));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _remove() async {
    final s = Strings.of(context);
    final changes = ref.read(calendarChangesProvider);
    if (changes == null) return;
    final messenger = Navigator.of(context).context;
    await changes.removeBusy(_busy!.id);
    if (!mounted) return;
    Navigator.pop(context);
    if (!messenger.mounted) return;
    showTapishSnack(
      messenger,
      s.busyRemoved,
      action: s.undo,
      onAction: () =>
          unawaited(changes.editBusy(_busy.id, {'deleted_at': null})),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final online = ref.watch(onlineProvider).value ?? true;
    final meets = (ref.watch(bookingsProvider).value ?? const <Booking>[])
        .where(
          (b) =>
              b.confirmed &&
              b.starts.isBefore(_ends) &&
              _starts.isBefore(b.ends),
        )
        .firstOrNull;
    void set(VoidCallback change) => setState(() {
      change();
      _error = null;
    });

    Widget day(String label, DateTime value, ValueChanged<DateTime> to) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s1h,
          children: [
            Text(
              label,
              style: TapishType.label.copyWith(color: context.colors.ink),
            ),
            TapishButton(
              label: f.day(value),
              icon: TapishIcons.calendar,
              kind: ButtonKind.secondary,
              onPressed: () async {
                final picked = await pickDay(context, label, selected: value);
                if (picked != null) set(() => to(picked));
              },
            ),
          ],
        );

    return TapishDialog(
      title: _busy == null ? s.blockTime : s.busyEdit,
      actions: [
        if (_busy != null)
          TapishButton(
            label: s.busyRemove,
            kind: ButtonKind.ghost,
            onPressed: online ? _remove : null,
          ),
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: _busy == null ? s.blockTime : s.saveChanges,
          loading: _saving,
          loadingLabel: s.working,
          onPressed: online ? _save : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          if (!online)
            TapishBanner(title: s.busyOffline, kind: BannerKind.offline),
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.allDay,
            value: _allDay,
            onChanged: (on) => set(() => _allDay = on),
          ),
          Wrap(
            spacing: TapishSpace.s4,
            runSpacing: TapishSpace.s4,
            children: [
              day(s.busyFrom, _first, (d) {
                _first = d;
                if (_last.isBefore(d)) _last = d;
              }),
              day(s.busyUntil, _last, (d) => _last = d),
            ],
          ),
          if (!_allDay) ...[
            ChoiceField<int>(
              label: s.busyStarts,
              value: _from,
              options: timesOfDay(f, also: _from),
              onPicked: (at) => set(() {
                final length = _until - _from;
                _from = at;
                if (_first == _last && length > 0) {
                  _until = (at + length).clamp(0, 1425);
                }
              }),
            ),
            ChoiceField<int>(
              label: s.busyEnds,
              value: _until,
              options: timesOfDay(f, also: _until),
              onPicked: (at) => set(() => _until = at),
            ),
          ],
          TapishField(
            label: s.busyLabel,
            controller: _label,
            help: s.busyLabelHelp,
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
          ),
          if (_error case final error?)
            TapishBanner(kind: BannerKind.error, title: error),
          if (meets != null)
            TapishBanner(
              title: s.busyMeets(meets.title),
              icon: TapishIcons.info,
            ),
        ],
      ),
    );
  }
}
