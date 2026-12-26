import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// LEAD-04. The lead comes back at nine in the morning of the chosen day.
Future<void> snoozeLead(
  BuildContext context,
  WidgetRef ref,
  MyLead lead,
) async {
  final s = Strings.of(context);
  final f = Formats.of(context);
  final now = DateTime.now();
  DateTime at(int days) => DateTime(now.year, now.month, now.day + days, 9);
  final choices = {
    at(1): s.tomorrow,
    at(3): s.inThreeDays,
    at(8 - now.weekday): s.nextMonday,
  };
  var until = await showTapishDialog<DateTime>(
    context,
    (context) => TapishDialog(
      title: s.snoozeUntil,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        children: [
          for (final MapEntry(key: time, value: words) in choices.entries)
            MenuRow(
              label: words,
              detail: s.dayAtTime(f.day(time), f.time(time)),
              icon: TapishIcons.snooze,
              onPressed: () => Navigator.pop(context, time),
            ),
          MenuRow(
            label: s.pickDate,
            icon: TapishIcons.calendar,
            onPressed: () => Navigator.pop(context, now),
          ),
        ],
      ),
    ),
  );
  if (until == now && context.mounted) {
    final day = await pickDay(context, s.snoozeUntil, selected: at(1));
    until = day == null ? null : DateTime(day.year, day.month, day.day, 9);
  }
  final changes = ref.read(crmChangesProvider);
  if (until == null || !until.isAfter(now) || changes == null) return;
  await changes.snooze(lead.id, until);
  if (!context.mounted) return;
  showTapishSnack(
    context,
    s.snoozedUntil(momentWords(s, f, until, now)),
    action: s.undo,
    onAction: () => changes.snooze(lead.id, lead.snoozedUntil),
  );
}
