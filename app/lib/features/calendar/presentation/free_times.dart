import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/presentation/calendar_screen.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The free times of two weeks by day, on the clock of this device.
class FreeTimes extends ConsumerStatefulWidget {
  const FreeTimes({
    required this.pageId,
    required this.typeId,
    super.key,
    this.bookingId,
    this.from,
    this.onPick,
  });

  final String pageId;
  final String typeId;

  /// The booking that is moved. Its own time counts as free.
  final String? bookingId;

  /// When that booking is now. Moving it there would change nothing.
  final DateTime? from;

  /// Without it the times are only shown.
  final ValueChanged<DateTime>? onPick;

  @override
  ConsumerState<FreeTimes> createState() => _FreeTimesState();
}

class _FreeTimesState extends ConsumerState<FreeTimes> {
  int _weeks = 0;
  Map<DateTime, List<DateTime>>? _days;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(FreeTimes old) {
    super.didUpdateWidget(old);
    if (old.typeId != widget.typeId) unawaited(_load());
  }

  Future<void> _load() async {
    final weeks = _weeks;
    final type = widget.typeId;
    setState(() {
      _days = null;
      _failed = false;
    });
    final today = dayOf(DateTime.now());
    final first = DateTime(today.year, today.month, today.day + 14 * weeks);
    final until = DateTime(first.year, first.month, first.day + 14);
    try {
      final times = await ref
          .read(bookingServerProvider)!
          .times(
            widget.pageId,
            type,
            // A day more on both sides: the page can be in another zone.
            first: first.subtract(const Duration(days: 1)),
            last: until,
            booking: widget.bookingId,
          );
      if (!mounted || weeks != _weeks || type != widget.typeId) return;
      final days = <DateTime, List<DateTime>>{};
      for (final at in times) {
        final local = at.toLocal();
        if (local.isBefore(first) || !local.isBefore(until)) continue;
        if (widget.from?.isAtSameMomentAs(at) ?? false) continue;
        days.putIfAbsent(dayOf(local), () => []).add(local);
      }
      setState(() => _days = days);
    } on SyncFailure {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _move(int by) {
    _weeks += by;
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final pick = widget.onPick;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s3,
      children: [
        if (_failed)
          TapishBanner(
            kind: BannerKind.error,
            title: s.couldNotLoad,
            action: TapishButton(
              label: s.tryAgain,
              kind: ButtonKind.secondary,
              onPressed: _load,
            ),
          )
        else if (_days == null)
          ListSkeleton(label: s.startLoading)
        else if (_days!.isEmpty)
          Text(s.noFreeTimes, style: TapishType.body.copyWith(color: c.ink2))
        else
          for (final MapEntry(key: day, value: times) in _days!.entries)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s1,
              children: [
                Text(
                  '${weekdayOf(f, day)}, ${dayWords(s, f, day, now)}',
                  style: TapishType.label.copyWith(color: c.ink),
                ),
                if (pick == null)
                  Text(
                    times.map(f.time).join(', '),
                    style: TapishType.bodySm.copyWith(color: c.ink2),
                  )
                else
                  Wrap(
                    spacing: TapishSpace.s2,
                    runSpacing: TapishSpace.s2,
                    children: [
                      for (final at in times)
                        TapishButton(
                          label: f.time(at),
                          kind: ButtonKind.secondary,
                          onPressed: () => pick(at),
                        ),
                    ],
                  ),
              ],
            ),
        if (pick != null)
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              if (_weeks > 0)
                TapishButton(
                  label: s.earlierDays,
                  kind: ButtonKind.ghost,
                  onPressed: () => _move(-1),
                ),
              TapishButton(
                label: s.laterDays,
                kind: ButtonKind.ghost,
                onPressed: () => _move(1),
              ),
            ],
          ),
      ],
    );
  }
}
