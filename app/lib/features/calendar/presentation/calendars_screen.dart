import 'dart:async';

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
import 'package:tapish/features/api/presentation/api_words.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/calendar/data/my_calendars.dart';
import 'package:tapish/features/calendar/domain/calendars.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/presentation/mail_settings.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String _partWord(Strings s, FeedPart part) => switch (part) {
  FeedPart.bookings => s.feedBookings,
  FeedPart.tasks => s.feedTasks,
  FeedPart.days => s.feedDays,
  FeedPart.followUps => s.feedFollowUps,
  FeedPart.dates => s.feedDates,
};

String _refused(Strings s, SyncFailure failure) => switch (failure) {
  CalendarRefused(why: 'address') => s.outsideBadAddress,
  CalendarRefused(why: 'same') => s.outsideSame,
  CalendarRefused(why: 'many') => s.outsideMost(CalendarLinks.most),
  CalendarRefused(why: 'value') => s.outsideBadName,
  _ => wayProblem(s, failure),
};

/// CAL-02: the person's calendar in other apps, and other calendars here.
class CalendarsScreen extends ConsumerWidget {
  const CalendarsScreen({super.key});

  Future<void> _make(
    BuildContext context,
    WidgetRef ref, {
    required bool again,
  }) async {
    final s = Strings.of(context);
    if (again &&
        !await confirmWay(
          context,
          s.feedAgainAsk,
          s.feedAgainText,
          s.feedAgain,
        )) {
      return;
    }
    if (!context.mounted) return;
    String? address;
    await tryWay(
      context,
      ref
          .read(calendarsProvider.notifier)
          .makeFeed()
          .then((made) => address = made),
    );
    if (address case final made? when context.mounted) {
      await showOnce(
        context,
        title: s.feedMade,
        label: s.feedAddress,
        value: made,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final soft = TapishType.body.copyWith(color: c.ink2);
    final found = ref.watch(calendarsProvider);
    final links = found.value;
    final online = ref.watch(onlineProvider).value ?? true;
    final notifier = ref.read(calendarsProvider.notifier);
    final now = DateTime.now();
    String at(DateTime time) => momentWords(s, f, time, now);

    void set({Set<FeedPart>? parts, bool? names}) => unawaited(
      tryWay(context, notifier.setFeed(parts: parts, names: names)),
    );

    return SettingsPage(
      title: s.calendars,
      text: s.calendarsText,
      maxWidth: 680,
      children: [
        if (ref.watch(demoProvider))
          TapishBanner(title: s.calendarsDemo, icon: TapishIcons.info),
        if (found.hasError)
          TapishBanner(
            kind: BannerKind.warning,
            title: s.calendarsNotLoaded,
            action: TapishButton(
              label: s.tryAgain,
              kind: ButtonKind.secondary,
              onPressed: () => ref.invalidate(calendarsProvider),
            ),
          )
        else if (links == null && found.isLoading)
          ListSkeleton(label: s.startLoading)
        else if (links == null)
          Text(s.calendarsNotLoaded, style: soft)
        else ...[
          SettingsSection(
            title: s.outsideTitle,
            text: s.outsideText,
            children: [
              for (final calendar in links.outside)
                _Outside(calendar, at: at, key: ValueKey(calendar.id)),
              if (links.outside.length < CalendarLinks.most)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OnlineButton(
                    compact: true,
                    label: s.outsideAdd,
                    kind: ButtonKind.secondary,
                    onPressed: () => unawaited(
                      showTapishDialog<void>(
                        context,
                        (_) => const _AddOutside(),
                      ),
                    ),
                  ),
                )
              else
                Text(s.outsideMost(CalendarLinks.most), style: soft),
            ],
          ),
          SettingsSection(
            title: s.feedAdd,
            text: s.feedText,
            children: [
              if (links.feed case final feed?) ...[
                Text(
                  feed.readAt == null
                      ? s.feedUnread
                      : s.feedRead(at(feed.readAt!)),
                  style: TapishType.body.copyWith(color: c.ink),
                ),
                for (final part in FeedPart.values)
                  TapishCheck(
                    label: _partWord(s, part),
                    value: feed.parts.contains(part),
                    onChanged: online
                        ? (on) => set(
                            parts: {
                              ...feed.parts.where((p) => p != part),
                              if (on) part,
                            },
                          )
                        : null,
                  ),
                TapishCheck(
                  kind: CheckKind.toggle,
                  label: s.feedNames,
                  value: feed.names,
                  onChanged: online ? (on) => set(names: on) : null,
                ),
                Text(s.feedNamesHelp, style: soft),
                Text(s.feedSecret, style: soft),
                Text(s.feedSlow, style: soft),
                Wrap(
                  spacing: TapishSpace.s2,
                  runSpacing: TapishSpace.s2,
                  children: [
                    OnlineButton(
                      compact: true,
                      label: s.feedAgain,
                      kind: ButtonKind.secondary,
                      onPressed: () => _make(context, ref, again: true),
                    ),
                    OnlineButton(
                      compact: true,
                      label: s.feedEnd,
                      kind: ButtonKind.ghost,
                      onPressed: () async {
                        if (await confirmWay(
                              context,
                              s.feedEndAsk,
                              s.feedEndText,
                              s.feedEnd,
                            ) &&
                            context.mounted) {
                          await tryWay(context, notifier.endFeed());
                        }
                      },
                    ),
                  ],
                ),
              ] else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OnlineButton(
                    compact: true,
                    label: s.feedMake,
                    onPressed: () => _make(context, ref, again: false),
                  ),
                ),
            ],
          ),
        ],
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TapishSpace.s2,
          children: [
            Text(s.weekStartsOn(weekdays(s)[f.weekStart - 1]), style: soft),
            TapishButton(
              label: s.regionFormats,
              kind: ButtonKind.ghost,
              onPressed: () => context.go(Routes.region),
            ),
          ],
        ),
      ],
    );
  }
}

class _Outside extends ConsumerWidget {
  const _Outside(this.calendar, {required this.at, super.key});

  final OutsideCalendar calendar;
  final String Function(DateTime time) at;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    final notifier = ref.read(calendarsProvider.notifier);
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: TapishSpace.s2,
        children: [
          Text(
            calendar.name,
            style: TapishType.headingSm.copyWith(color: c.ink),
          ),
          Text(calendar.host, style: soft),
          if (calendar.problem case final problem?)
            TapishBanner(
              kind: BannerKind.warning,
              title: switch (problem) {
                OutsideProblem.gone => s.outsideGone,
                OutsideProblem.notCalendar => s.outsideNot,
                OutsideProblem.big => s.outsideBig,
                OutsideProblem.other => s.outsideFails,
              },
              text: calendar.readAt == null ? null : s.outsideKept,
            ),
          Text(
            [
              if (calendar.readAt case final time?) ...[
                s.outsideTimes(calendar.times),
                s.feedRead(at(time)),
              ] else
                s.feedUnread,
            ].join(' · '),
            style: soft,
          ),
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              OnlineButton(
                compact: true,
                label: s.outsideReadNow,
                kind: ButtonKind.ghost,
                onPressed: () => tryWay(context, notifier.read(calendar.id)),
              ),
              OnlineButton(
                compact: true,
                label: s.outsideRemove,
                kind: ButtonKind.ghost,
                onPressed: () async {
                  if (await confirmWay(
                        context,
                        s.outsideRemoveAsk(calendar.name),
                        s.outsideRemoveText,
                        s.outsideRemove,
                      ) &&
                      context.mounted) {
                    await tryWay(context, notifier.remove(calendar.id));
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddOutside extends ConsumerStatefulWidget {
  const _AddOutside();

  @override
  ConsumerState<_AddOutside> createState() => _AddOutsideState();
}

class _AddOutsideState extends ConsumerState<_AddOutside> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  String? _nameError;
  String? _addressError;
  bool _working = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_working) return;
    final s = Strings.of(context);
    setState(() {
      _nameError = _name.text.trim().isEmpty ? s.outsideBadName : null;
      _addressError = _address.text.trim().isEmpty ? s.outsideBadAddress : null;
    });
    if (_nameError != null || _addressError != null) return;
    setState(() => _working = true);
    try {
      await ref
          .read(calendarsProvider.notifier)
          .add(_name.text.trim(), _address.text.trim());
      if (mounted) Navigator.pop(context);
    } on SyncFailure catch (failure) {
      if (mounted) {
        setState(() {
          _working = false;
          _addressError = _refused(s, failure);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final soft = TapishType.body.copyWith(color: context.colors.ink2);
    return TapishDialog(
      title: s.outsideAdd,
      text: s.outsideAddText,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.outsideAddDo,
          loading: _working,
          loadingLabel: s.working,
          onPressed: _add,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(
            label: s.outsideName,
            help: s.outsideNameHelp,
            controller: _name,
            error: _nameError,
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
          ),
          TapishField(
            label: s.outsideAddress,
            controller: _address,
            error: _addressError,
            keyboard: TextInputType.url,
            inputFormatters: [LengthLimitingTextInputFormatter(1000)],
          ),
          for (final where in [
            s.outsideGoogle,
            s.outsideOutlook,
            s.outsideApple,
          ])
            Text(where, style: soft),
        ],
      ),
    );
  }
}
