import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/calendar/presentation/calendar_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Shows a part of the setup once the page is read.
class BookingFrame extends ConsumerWidget {
  const BookingFrame({
    required this.title,
    required this.builder,
    super.key,
    this.backTo = Routes.bookingPage,
    this.empty,
  });

  final String title;
  final String backTo;

  /// Shown before the page was set up.
  final Widget? empty;
  final List<Widget> Function(
    BookingSetup setup,
    BookingPage page,
    Future<void> Function(Json fields) set,
  )
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final online = ref.watch(onlineProvider).value ?? true;
    final found = ref.watch(bookingSetupProvider);
    final changes = ref.watch(calendarChangesProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final setup = found.value;
    final page = setup?.page;
    return SettingsPage(
      title: title,
      backTo: backTo,
      backLabel: backTo == Routes.settings ? null : s.backToBooking,
      children: [
        if (!online)
          TapishBanner(title: s.bookingOffline2, kind: BannerKind.offline)
        else if (found.hasError)
          StateMessage(
            icon: TapishIcons.error,
            title: s.couldNotLoad,
            action: s.tryAgain,
            onAction: () => ref.invalidate(bookingSetupProvider),
          )
        else if (setup == null || changes == null)
          ListSkeleton(label: s.startLoading)
        else if (page == null)
          empty ??
              StateMessage(
                icon: TapishIcons.calendar,
                title: s.bookingIntroTitle,
                action: s.backToBooking,
                onAction: () => context.go(Routes.bookingPage),
              )
        else
          // Is also called by a field that stores after its page is gone.
          ...builder(setup, page, (fields) async {
            await changes.setPage(page, fields);
            container.invalidate(bookingSetupProvider);
          }),
      ],
    );
  }
}

/// BOOK-01.
class BookingSettings extends ConsumerStatefulWidget {
  const BookingSettings({super.key});

  @override
  ConsumerState<BookingSettings> createState() => _BookingSettingsState();
}

class _BookingSettingsState extends ConsumerState<BookingSettings> {
  bool _making = false;
  String? _nameError;

  Future<void> _make() async {
    final s = Strings.of(context);
    final changes = ref.read(calendarChangesProvider);
    final workspace = ref.read(myWorkspaceProvider).value;
    if (changes == null || workspace == null || _making) return;
    setState(() => _making = true);
    try {
      await changes.makePage(
        name: workspace.person['name'] as String? ?? workspace.name,
        timeZone: workspace.timeZone,
        first: MeetingType({
          ...MeetingType.usual,
          'id': 'first',
          'name': s.firstType,
          'slug': slugOf(s.firstType),
          'place': 'later',
        }),
      );
      ref.invalidate(bookingSetupProvider);
    } on SyncFailure {
      if (mounted) showTapishSnack(context, s.somethingWrong);
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final demo = ref.watch(demoProvider);
    final site = demo ? null : siteAddress();
    final small = TapishType.bodySm.copyWith(color: c.ink2);

    return BookingFrame(
      title: s.bookingSettings,
      backTo: Routes.settings,
      empty: _making
          ? ListSkeleton(label: s.startLoading)
          : StateMessage(
              icon: TapishIcons.calendar,
              title: s.bookingIntroTitle,
              text: s.bookingIntroText,
              action: s.bookingStart,
              onAction: _make,
            ),
      builder: (setup, page, set) {
        final now = DateTime.now();
        final address = site == null ? null : '$site/b/${page.slug}';
        final days = page.daysOff
            .where((d) => !DateTime.parse('${d['to']}').isBefore(now))
            .length;
        return [
          if (demo)
            TapishBanner(title: s.bookingNoSite, icon: TapishIcons.info)
          else if (!setup.state.mail)
            TapishBanner(title: s.bookingNoMail, icon: TapishIcons.info)
          else if (setup.state.screenUntil case final until?)
            TapishBanner(
              kind: BannerKind.warning,
              title: s.bookingScreenOnly(f.day(until)),
            ),
          SettingsSection(
            title: s.bookingSettings,
            text: address,
            children: [
              TapishCheck(
                kind: CheckKind.toggle,
                label: s.pageOn,
                value: page.on,
                onChanged: page.on || page.canGoOn
                    ? (on) => saveTap(context, set({'is_on': on}))
                    : null,
              ),
              if (!page.on && !page.canGoOn)
                TapishBanner(
                  title: s.pageBefore,
                  icon: TapishIcons.info,
                  text: [
                    if (!page.types.any((t) => t.on)) s.needType,
                    if (!page.hasHours) s.needHours,
                    if (!page.seenEmails) s.needEmails,
                  ].map((line) => '• $line').join('\n'),
                ),
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  TapishButton(
                    label: s.seeEmails,
                    icon: TapishIcons.mail,
                    kind: page.seenEmails
                        ? ButtonKind.secondary
                        : ButtonKind.primary,
                    onPressed: () async {
                      await showTapishDialog<void>(
                        context,
                        (_) => const _Emails(),
                      );
                      if (!page.seenEmails && context.mounted) {
                        await saveTap(
                          context,
                          set({
                            'emails_seen_at': DateTime.now()
                                .toUtc()
                                .toIso8601String(),
                          }),
                        );
                      }
                    },
                  ),
                  if (address != null && page.on) ...[
                    TapishButton(
                      label: s.copyLink,
                      icon: TapishIcons.copy,
                      kind: ButtonKind.secondary,
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: address));
                        if (context.mounted) {
                          showTapishSnack(context, s.linkCopied);
                        }
                      },
                    ),
                    TapishButton(
                      label: s.openPage,
                      icon: TapishIcons.external,
                      kind: ButtonKind.ghost,
                      onPressed: () =>
                          ref.read(openLinkProvider)(Uri.parse(address)),
                    ),
                  ],
                ],
              ),
            ],
          ),
          SettingsSection(
            title: s.meetingTypes,
            children: [
              for (final type in page.types)
                MenuRow(
                  label: type.name,
                  icon: TapishIcons.calendar,
                  detail: [
                    s.typeLine(
                      type.minutes,
                      MeetingPlace.values
                          .byName('${type.fields['place']}')
                          .word(s),
                    ),
                    if (!type.on) s.typeOff,
                  ].join(' · '),
                  onPressed: () => context.go(Routes.meetingType(type.id)),
                ),
              if (page.types.length < 20)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TapishButton(
                    label: s.addType,
                    icon: TapishIcons.plus,
                    kind: ButtonKind.secondary,
                    onPressed: () => context.go(Routes.newMeetingType),
                  ),
                ),
            ],
          ),
          SettingsSection(
            title: s.hoursTitle,
            children: [
              MenuRow(
                label: page.hasHours ? hoursWords(s, f, page) : s.hoursNone,
                icon: TapishIcons.time,
                detail: s.daysOffCount(days),
                onPressed: () => context.go(Routes.bookingHours),
              ),
            ],
          ),
          SettingsSection(
            title: s.pageDetails,
            children: [
              SavingField(
                label: s.pageName,
                initial: page.slug,
                longest: 40,
                help: address == null ? null : s.pageNameHelp(address),
                check: (text) =>
                    goodPageName(text.toLowerCase()) ? null : s.pageNameBad,
                save: (text) async {
                  final name = text.toLowerCase();
                  if (name == page.slug) return;
                  if (mounted) setState(() => _nameError = null);
                  if (!goodPageName(name)) return;
                  try {
                    await set({'slug': name});
                  } on ValueRefused {
                    if (mounted) setState(() => _nameError = s.pageNameTaken);
                    rethrow;
                  }
                },
              ),
              if (_nameError case final error?)
                TapishBanner(kind: BannerKind.error, title: error),
              SavingField(
                label: s.pageIntro,
                initial: page.intro,
                lines: 3,
                longest: 300,
                save: (text) => set({'intro': text}),
              ),
              SavingField(
                label: s.pagePrivacy,
                initial: page.privacy,
                longest: 300,
                keyboard: TextInputType.url,
                check: (text) => goodLink(text) ? null : s.httpsBad,
                save: (text) => set({'privacy_url': text}),
              ),
              ChoiceField<int>(
                label: s.pageCutoff,
                value: page.cutoff,
                options: {
                  for (final h in {
                    0, 1, 2, 4, 8, 12, 24, 48, 72, page.cutoff, //
                  }.toList()..sort())
                    h: s.hoursBefore(h),
                },
                onPicked: (h) => saveTap(context, set({'cutoff_hours': h})),
              ),
              Text(s.seeEmailsText, style: small),
            ],
          ),
        ];
      },
    );
  }
}

bool goodLink(String text) => RegExp(r'^https://\S+$').hasMatch(text);

/// "Mon to Fri, 10:00 to 17:00", or each day by itself.
String hoursWords(Strings s, Formats f, BookingPage page) {
  final hours = page.hours;
  String clock(String at) {
    final [h, m] = at.split(':').map(int.parse).toList();
    return f.time(DateTime(2000, 1, 1, h, m));
  }

  final parts = <(int, int, String)>[];
  for (var day = 1; day <= 7; day++) {
    final words = [
      for (final (from, until) in hours[day] ?? const <(String, String)>[])
        s.timeRange(clock(from), clock(until)),
    ].join(', ');
    if (words.isEmpty) continue;
    if (parts.isNotEmpty &&
        parts.last.$2 == day - 1 &&
        parts.last.$3 == words) {
      parts.last = (parts.last.$1, day, words);
    } else {
      parts.add((day, day, words));
    }
  }
  String name(int day) => f.weekdays[(day - f.weekStart) % 7];
  String days(int from, int until) =>
      from == until ? name(from) : s.timeRange(name(from), name(until));
  return [
    for (final (from, until, words) in parts) '${days(from, until)}, $words',
  ].join('\n');
}

/// The five emails of Rule B6 in short.
class _Emails extends StatelessWidget {
  const _Emails();

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return TapishDialog(
      title: s.seeEmails,
      text: s.seeEmailsText,
      actions: [
        TapishButton(label: s.gotIt, onPressed: () => Navigator.pop(context)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          for (final (subject, text) in [
            (s.mailConfirm, s.mailConfirmText),
            (s.mailBooked, s.mailBookedText),
            (s.mailMoved, s.mailMovedText),
            (s.mailOffSubject, s.mailOffText),
            (s.mailReminder, s.mailReminderText),
          ])
            TapishCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(subject, style: TapishType.label.copyWith(color: c.ink)),
                  Text(text, style: TapishType.bodySm.copyWith(color: c.ink2)),
                ],
              ),
            ),
          Text(s.mailAlways, style: TapishType.bodySm.copyWith(color: c.ink2)),
        ],
      ),
    );
  }
}
