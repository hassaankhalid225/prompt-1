import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/calendar/presentation/calendar_words.dart';
import 'package:tapish/features/calendar/presentation/free_times.dart';
import 'package:tapish/features/settings/presentation/data_screen.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// CAL-04.
class BookingDetails extends ConsumerWidget {
  const BookingDetails({required this.id, super.key});

  final String id;

  Future<void> _move(BuildContext context, WidgetRef ref, Booking b) async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final changes = ref.read(calendarChangesProvider);
    final server = ref.read(bookingServerProvider);
    if (changes == null || server == null || b.pageId == null) return;
    final to = await showTapishDialog<DateTime>(
      context,
      (context) => TapishDialog(
        title: s.pickTime,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: FreeTimes(
          pageId: b.pageId!,
          typeId: b.typeId,
          bookingId: b.id,
          from: b.starts,
          onPick: (at) => Navigator.pop(context, at),
        ),
      ),
    );
    if (to == null || !context.mounted) return;
    final mail = ref.read(bookingSetupProvider).value?.state.mail ?? false;
    final when = s.dayAtTime(f.day(to), f.time(to));
    final sure = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: s.moveTell(b.name),
        text: mail ? s.moveTellText(when) : s.moveNoMail(when, b.name),
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
          TapishButton(
            label: mail ? s.moveSend : s.moveOnly,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (sure != true) return;
    try {
      final done = await changes.move(b.id, to);
      if (context.mounted) {
        showTapishSnack(context, done ? s.bookingMoved : s.bookingTaken);
      }
    } on SyncFailure {
      if (context.mounted) showTapishSnack(context, s.somethingWrong);
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref, Booking b) async {
    final s = Strings.of(context);
    final changes = ref.read(calendarChangesProvider);
    if (changes == null) return;
    final mail = ref.read(bookingSetupProvider).value?.state.mail ?? false;
    final reason = await showTapishDialog<String>(
      context,
      (_) => _CancelDialog(name: b.name, mail: mail),
    );
    if (reason == null) return;
    try {
      await changes.cancel(b.id, reason);
      if (context.mounted) showTapishSnack(context, s.bookingCancelled);
    } on SyncFailure {
      if (context.mounted) showTapishSnack(context, s.somethingWrong);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final found = ref.watch(bookingsProvider);
    final online = ref.watch(onlineProvider).value ?? true;
    // Tells whether emails go out, before somebody presses a button.
    ref.watch(bookingSetupProvider);
    final b = found.value?.where((b) => b.id == id).firstOrNull;
    if (b == null) {
      return SettingsPage(
        title: s.kindBooking,
        backTo: Routes.calendar,
        backLabel: s.back,
        children: [
          if (found.hasValue)
            StateMessage(icon: TapishIcons.calendar, title: s.bookingGone)
          else if (found.hasError)
            StateMessage(
              icon: TapishIcons.error,
              title: s.couldNotLoad,
              action: s.tryAgain,
              onAction: () => ref.invalidate(bookingsProvider),
            )
          else
            ListSkeleton(label: s.startLoading),
        ],
      );
    }
    final now = DateTime.now();
    final open = b.confirmed && !b.isPast(now);
    final body = TapishType.body.copyWith(color: c.ink);
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    String span(DateTime from, DateTime until) =>
        s.dayAtTime(f.day(from), s.timeRange(f.time(from), f.time(until)));
    String moment(DateTime at) => s.dayAtTime(f.day(at), f.time(at));
    final place = [
      b.place.word(s),
      if (b.place == MeetingPlace.phone)
        b.phone
      else if (b.placeWords.isNotEmpty)
        b.placeWords,
    ].join(': ');

    return SettingsPage(
      title: b.title,
      text: b.name,
      backTo: Routes.calendar,
      backLabel: s.back,
      children: [
        if (!online)
          TapishBanner(title: s.bookingOffline, kind: BannerKind.offline),
        SettingsSection(
          title: switch (b) {
            _ when b.confirmed =>
              b.isPast(now) ? s.itemPast : s.bookingConfirmed,
            Booking(cancelledBy: 'notMe') => s.bookingNotTheirs(
              f.day(b.cancelledAt!),
              b.email,
            ),
            _ => s.bookingCancelledBy(
              b.cancelledBy == 'visitor' || b.cancelledName.isEmpty
                  ? b.name
                  : b.cancelledName,
              f.day(b.cancelledAt ?? now),
            ),
          },
          text: b.cancelReason.isEmpty ? null : s.bookingReason(b.cancelReason),
          children: [
            Text(s.bookingYour(span(b.starts, b.ends)), style: body),
            Text(
              s.bookingTheirs(
                span(inZone(b.starts, b.zone), inZone(b.ends, b.zone)),
                b.name,
                zoneWords(b.zone),
              ),
              style: small,
            ),
            SelectableText(b.email, style: body),
            Text(place, style: body),
            Text(switch (b.how) {
              'link' => s.howLink,
              'known' => s.howKnown,
              _ => s.howScreen(b.email),
            }, style: small),
            Wrap(
              spacing: TapishSpace.s2,
              runSpacing: TapishSpace.s2,
              children: [
                if (b.leadId case final lead?)
                  TapishButton(
                    label: s.openLeadOf,
                    onPressed: () => context.go(Routes.myLead(lead)),
                  )
                else if (b.clientId case final client?)
                  TapishButton(
                    label: s.openClientOf,
                    onPressed: () => context.go(Routes.client(client)),
                  ),
                if (open) ...[
                  if (b.pageId != null)
                    TapishButton(
                      label: s.moveBooking,
                      kind: ButtonKind.secondary,
                      onPressed: online
                          ? () => unawaited(_move(context, ref, b))
                          : null,
                    ),
                  TapishButton(
                    label: s.cancelBooking,
                    kind: ButtonKind.secondary,
                    onPressed: online
                        ? () => unawaited(_cancel(context, ref, b))
                        : null,
                  ),
                  TapishButton(
                    label: s.calendarFile,
                    icon: TapishIcons.download,
                    kind: ButtonKind.ghost,
                    onPressed: () => ref.read(saveFileProvider)(
                      'meeting.ics',
                      utf8.encode(
                        calendarFile(
                          uid: b.id,
                          title: '${b.title}: ${b.name}',
                          starts: b.starts,
                          ends: b.ends,
                          now: now,
                          place: place,
                          changes: b.fields['moves'] as int? ?? 0,
                        ),
                      ),
                      'text/calendar',
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        if (b.answers.any((a) => a.$2.isNotEmpty))
          SettingsSection(
            title: s.bookingAnswers,
            children: [
              for (final (question, answer) in b.answers)
                if (answer.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(question, style: small),
                      Text(answer, style: body),
                    ],
                  ),
            ],
          ),
        if (b.history.isNotEmpty)
          SettingsSection(
            title: s.bookingHistory,
            children: [
              for (final h in b.history)
                Text(
                  h.from == null || h.to == null
                      ? s.bookedOn(moment(h.at))
                      : s.movedOn(moment(h.from!), moment(h.to!)),
                  style: small,
                ),
            ],
          ),
      ],
    );
  }
}

class _CancelDialog extends StatefulWidget {
  const _CancelDialog({required this.name, required this.mail});

  final String name;
  final bool mail;

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.cancelAsk,
      text: widget.mail
          ? s.cancelTell(widget.name)
          : s.cancelNoMail(widget.name),
      actions: [
        TapishButton(
          label: s.keepBooking,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.cancelBooking,
          kind: ButtonKind.destructive,
          onPressed: () => Navigator.pop(context, _reason.text.trim()),
        ),
      ],
      child: TapishField(
        label: s.cancelReason,
        controller: _reason,
        lines: 3,
        inputFormatters: [LengthLimitingTextInputFormatter(300)],
      ),
    );
  }
}
