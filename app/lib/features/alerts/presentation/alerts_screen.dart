import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/platform/push_state.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/alerts/data/my_alerts.dart';
import 'package:tapish/features/alerts/domain/alerts.dart';
import 'package:tapish/features/alerts/presentation/alert_words.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/presentation/mail_settings.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// NOTIF-02: what a person is told about, and where.
class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final soft = TapishType.body.copyWith(color: context.colors.ink2);
    final person = ref.watch(myWorkspaceProvider).value?.person;
    final found = ref.watch(alertsProvider);
    final setup = found.value ?? const AlertSetup(AlertServices());
    final state = ref.watch(pushStateProvider).value ?? PushState.cannot;
    final services = setup.services;
    final canPush =
        (kIsWeb ? services.pushKey != null : services.phone) &&
        state != PushState.cannot;
    final hasPush = canPush || setup.devices.isNotEmpty;
    if (person == null) {
      return SettingsPage(
        title: s.notifications,
        children: [ListSkeleton(label: s.startLoading)],
      );
    }
    final choices = AlertChoices.of(person['alerts']);

    void save(AlertChoices next) => unawaited(
      saveTap(
        context,
        ref.read(myWorkspaceProvider.notifier).setPerson({'alerts': next.json}),
      ),
    );

    return SettingsPage(
      title: s.notifications,
      text: s.alertsText,
      maxWidth: 680,
      children: [
        if (ref.watch(demoProvider))
          TapishBanner(title: s.alertsDemo, icon: TapishIcons.info),
        if (found.hasError)
          TapishBanner(
            kind: BannerKind.warning,
            title: s.alertsNotLoaded,
            action: TapishButton(
              label: s.tryAgain,
              kind: ButtonKind.secondary,
              onPressed: () => ref.invalidate(alertsProvider),
            ),
          ),
        SettingsSection(
          title: s.alertWays,
          children: [
            _Way(
              icon: TapishIcons.bell,
              name: s.alertInApp,
              line: s.alertInAppOn,
            ),
            _Way(
              icon: TapishIcons.mail,
              name: s.email,
              line: ref.watch(accountProvider)?.email ?? s.alertEmailYours,
            ),
            if (hasPush) _PushWay(setup, state, can: canPush),
            for (final chat in setup.chats) _ChatWay(chat),
            if (services.slack != null && !setup.chats.any((c) => c.isSlack))
              _Way(
                icon: TapishIcons.link,
                name: 'Slack',
                line: s.alertSlackText,
                actions: [
                  OnlineButton(
                    compact: true,
                    label: s.alertConnect('Slack'),
                    kind: ButtonKind.secondary,
                    onPressed: () => unawaited(_slack(context, ref, services)),
                  ),
                ],
              ),
            if (services.telegram != null &&
                !setup.chats.any((c) => !c.isSlack))
              _Way(
                icon: TapishIcons.link,
                name: 'Telegram',
                line: s.alertTelegramText,
                actions: [
                  OnlineButton(
                    compact: true,
                    label: s.alertConnect('Telegram'),
                    kind: ButtonKind.secondary,
                    onPressed: () =>
                        unawaited(_telegram(context, ref, services.telegram!)),
                  ),
                ],
              ),
            if (found.hasValue && ref.watch(alertServerProvider) != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OnlineButton(
                  compact: true,
                  label: s.alertTest,
                  kind: ButtonKind.ghost,
                  onPressed: () async {
                    if (await tryWay(
                          context,
                          ref.read(alertsProvider.notifier).test(),
                        ) &&
                        context.mounted) {
                      showTapishSnack(context, s.alertTestSent);
                    }
                  },
                ),
              ),
          ],
        ),
        SettingsSection(
          title: s.noticeKinds,
          text: s.alertKindsText,
          children: [
            for (final kind in AlertKind.values)
              _KindRow(kind.word(s), [
                for (final (way, word) in [
                  if (hasPush) (AlertWay.push, s.alertPush),
                  (AlertWay.email, s.email),
                  if (services.chat || setup.chats.isNotEmpty)
                    (AlertWay.chat, _chatName(setup)),
                ])
                  if (kind.starts(way) != null)
                    PickChip(
                      text: word,
                      selected: choices.on(way, kind),
                      spoken: s.alertBy(kind.word(s), word),
                      onPressed: () => save(
                        choices.set(way, kind, on: !choices.on(way, kind)),
                      ),
                    ),
              ]),
            Text(s.alertAlways, style: soft),
          ],
        ),
        SettingsSection(
          title: s.alertQuiet,
          text: s.alertQuietText,
          children: [
            TapishCheck(
              kind: CheckKind.toggle,
              label: s.alertQuietOn,
              value: choices.quiet,
              onChanged: (on) => save(choices.setQuiet(on: on)),
            ),
            if (choices.quiet) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s3,
                children: [
                  for (final (label, value, other, set) in [
                    (
                      s.alertFrom,
                      choices.quietFrom,
                      choices.quietTo,
                      (int at) => choices.setQuiet(from: at),
                    ),
                    (
                      s.alertTo,
                      choices.quietTo,
                      choices.quietFrom,
                      (int at) => choices.setQuiet(to: at),
                    ),
                  ])
                    Expanded(
                      child: ChoiceField<int>(
                        label: label,
                        value: value,
                        options: timesOfDay(f, also: value)..remove(other),
                        onPicked: (at) => save(set(at)),
                      ),
                    ),
                ],
              ),
              _KindRow(s.alertDays, [
                for (final (i, day) in weekdays(s).indexed)
                  PickChip(
                    text: day.substring(0, 3),
                    spoken: day,
                    selected: choices.quietDays.contains(i + 1),
                    onPressed: () => save(
                      choices.setQuiet(
                        days: [
                          for (var d = 1; d <= 7; d++)
                            if (choices.quietDays.contains(d) != (d == i + 1))
                              d,
                        ],
                      ),
                    ),
                  ),
              ]),
              _KindRow(s.alertStill, [
                for (final kind in const [AlertKind.hot, AlertKind.replied])
                  PickChip(
                    text: kind.word(s),
                    selected: choices.still.contains(kind.name),
                    onPressed: () => save(
                      choices.setQuiet(
                        still: choices.still.contains(kind.name)
                            ? ([...choices.still]..remove(kind.name))
                            : [...choices.still, kind.name],
                      ),
                    ),
                  ),
              ]),
            ],
          ],
        ),
        SettingsSection(
          title: s.alertDigest,
          text: s.alertDigestText,
          children: [
            TapishCheck(
              kind: CheckKind.toggle,
              label: s.alertDigestOn,
              value: choices.digest,
              onChanged: (on) => save(choices.setDigest(on: on)),
            ),
            if (choices.digest) ...[
              ChoiceField<int>(
                label: s.alertDigestAt,
                value: choices.digestAt,
                options: timesOfDay(f, also: choices.digestAt),
                onPicked: (at) => save(choices.setDigest(at: at)),
              ),
              TapishCheck(
                kind: CheckKind.toggle,
                label: s.alertWeekdays,
                value: choices.weekdaysOnly,
                onChanged: (on) => save(choices.setDigest(weekdays: on)),
              ),
            ],
            TapishCheck(
              kind: CheckKind.toggle,
              label: s.alertWeekly,
              value: choices.weekly,
              onChanged: (on) => save(choices.setWeekly(on: on)),
            ),
          ],
        ),
        if (choices.json.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(
              label: s.alertReset,
              kind: ButtonKind.ghost,
              onPressed: () {
                final was = choices;
                save(const AlertChoices({}));
                showTapishSnack(
                  context,
                  s.alertResetDone,
                  action: s.undo,
                  onAction: () => save(was),
                );
              },
            ),
          ),
      ],
    );
  }

  static String _chatName(AlertSetup setup) {
    final slack =
        setup.services.slack != null || setup.chats.any((c) => c.isSlack);
    final telegram =
        setup.services.telegram != null || setup.chats.any((c) => !c.isSlack);
    return [if (slack) 'Slack', if (telegram) 'Telegram'].join(', ');
  }
}

/// Goes to Slack, where the person picks the channel. Slack comes back to
/// [SlackReturn].
Future<void> _slack(
  BuildContext context,
  WidgetRef ref,
  AlertServices services,
) async {
  final s = Strings.of(context);
  final site = siteAddress();
  final go = await showTapishDialog<bool>(
    context,
    (context) => TapishDialog(
      title: s.alertConnect('Slack'),
      text: kIsWeb ? s.alertSlackAsk : s.alertSlackWeb(site ?? ''),
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        if (kIsWeb)
          TapishButton(
            label: s.alertSlackGo,
            onPressed: () => Navigator.pop(context, true),
          ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  String? code;
  if (!await tryWay(context, () async {
    code = await ref.read(alertsProvider.notifier).code('slack');
  }())) {
    return;
  }
  await launchUrl(
    Uri.https('slack.com', '/oauth/v2/authorize', {
      'client_id': services.slack,
      'scope': 'incoming-webhook',
      'state': code,
      'redirect_uri': '$site${Routes.slackBack}',
    }),
    webOnlyWindowName: '_self',
  );
}

Future<void> _telegram(BuildContext context, WidgetRef ref, String bot) async {
  String? code;
  if (!await tryWay(context, () async {
        code = await ref.read(alertsProvider.notifier).code('telegram');
      }()) ||
      !context.mounted) {
    return;
  }
  final name = await showTapishDialog<String>(
    context,
    (_) => _TelegramDialog(bot: bot, code: code!),
  );
  if (name != null && context.mounted) {
    showTapishSnack(context, Strings.of(context).alertConnected(name));
  }
}

class _TelegramDialog extends ConsumerStatefulWidget {
  const _TelegramDialog({required this.bot, required this.code});

  final String bot;
  final String code;

  @override
  ConsumerState<_TelegramDialog> createState() => _TelegramDialogState();
}

class _TelegramDialogState extends ConsumerState<_TelegramDialog> {
  Timer? _timer;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) async {
      // The code works for ten minutes.
      if (++_asked > 200) return _timer?.cancel();
      try {
        await ref.read(alertsProvider.notifier).again();
      } on SyncFailure {
        return;
      }
      if (!mounted) return;
      final chat = ref
          .read(alertsProvider)
          .value
          ?.chats
          .where((c) => !c.isSlack && !c.broken)
          .firstOrNull;
      if (chat != null) Navigator.pop(context, chat.name);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.alertConnect('Telegram'),
      text: s.alertTelegramAsk,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.alertTelegramGo,
          onPressed: () => unawaited(
            ref.read(openLinkProvider)(
              Uri.https('t.me', '/${widget.bot}', {'start': widget.code}),
            ),
          ),
        ),
      ],
      child: CopyLine(
        label: s.alertTelegramCode(widget.bot),
        text: widget.code,
      ),
    );
  }
}

/// Where Slack sends the person back to.
class SlackReturn extends ConsumerStatefulWidget {
  const SlackReturn({required this.code, required this.secret, super.key});

  final String? code;
  final String? secret;

  @override
  ConsumerState<SlackReturn> createState() => _SlackReturnState();
}

class _SlackReturnState extends ConsumerState<SlackReturn> {
  String? _problem;
  bool _begun = false;

  Future<void> _finish() async {
    final s = Strings.of(context);
    // Whoever pressed "Cancel" at Slack comes back without a code.
    if (widget.code == null || widget.secret == null) {
      return context.go(Routes.alerts);
    }
    try {
      final name = await ref
          .read(alertsProvider.notifier)
          .finishSlack(widget.code!, widget.secret!);
      if (!mounted) return;
      showTapishSnack(context, s.alertConnected(name));
      context.go(Routes.alerts);
    } on AlertRefused catch (refused) {
      if (mounted) setState(() => _problem = alertRefusal(s, refused.why));
    } on SyncFailure {
      if (mounted) setState(() => _problem = s.alertSlackFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    if (!_begun && ref.watch(alertsProvider).value != null) {
      _begun = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_finish()));
    }
    return SettingsPage(
      title: s.alertConnect('Slack'),
      backTo: Routes.alerts,
      backLabel: s.notifications,
      children: [
        if (_problem case final problem?)
          TapishBanner(kind: BannerKind.error, title: problem)
        else
          ListSkeleton(label: s.startLoading),
      ],
    );
  }
}

/// A name with chips under it, or beside it where there is room.
class _KindRow extends StatelessWidget {
  const _KindRow(this.name, this.chips);

  final String name;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: TapishSpace.s3,
    runSpacing: TapishSpace.s1,
    children: [
      Text(name, style: TapishType.body.copyWith(color: context.colors.ink)),
      Wrap(
        spacing: TapishSpace.s2,
        runSpacing: TapishSpace.s2,
        children: chips,
      ),
    ],
  );
}

class _Way extends StatelessWidget {
  const _Way({
    required this.icon,
    required this.name,
    required this.line,
    this.actions = const [],
  });

  final TapishIconData icon;
  final String name;
  final String line;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s3,
      children: [
        TapishIcon(icon, color: c.ink2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s1,
            children: [
              Text(name, style: TapishType.label.copyWith(color: c.ink)),
              Text(line, style: TapishType.body.copyWith(color: c.ink2)),
              if (actions.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: TapishSpace.s1,
                  children: actions,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PushWay extends ConsumerWidget {
  const _PushWay(this.setup, this.state, {required this.can});

  final AlertSetup setup;
  final PushState state;
  final bool can;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final change = ref.read(alertsProvider.notifier);
    final here = setup.here != null && state == PushState.on;
    Future<void> run(Future<void> work) => tryWay(context, work);
    return _Way(
      icon: TapishIcons.bell,
      name: s.alertPush,
      line: here
          ? s.alertPushOn
          : state == PushState.blocked
          ? (kIsWeb ? s.alertPushBlocked : s.alertPushBlockedPhone)
          : can
          ? s.alertPushOff
          : s.alertPushOther,
      actions: [
        if (can && !here && state != PushState.blocked)
          OnlineButton(
            compact: true,
            label: s.alertPushTurnOn,
            kind: ButtonKind.secondary,
            onPressed: () => unawaited(turnOnPush(context, ref)),
          ),
        for (final device in setup.devices) ...[
          if (setup.devices.length > 1 || !here)
            Text(
              device.id == setup.here ? s.alertThis(device.name) : device.name,
              style: TapishType.label.copyWith(color: context.colors.ink),
            ),
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.alertDetails,
            value: device.details,
            onChanged: (on) =>
                unawaited(run(change.setDetails(device.id, on: on))),
          ),
          OnlineButton(
            compact: true,
            label: s.alertTurnOff,
            kind: ButtonKind.ghost,
            onPressed: () => unawaited(
              run(
                device.id == setup.here
                    ? change.turnOffHere()
                    : change.forget(device.id),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// NOTIF-03: says why before the device asks.
Future<void> turnOnPush(BuildContext context, WidgetRef ref) async {
  final s = Strings.of(context);
  final yes = await showTapishDialog<bool>(
    context,
    (context) => TapishDialog(
      title: s.alertPushTurnOn,
      text: s.alertPushWhy,
      actions: [
        TapishButton(
          label: s.notNow,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.alertPushYes,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  var on = false;
  if (await tryWay(context, () async {
        on = await ref.read(alertsProvider.notifier).turnOn();
      }()) &&
      context.mounted) {
    showTapishSnack(context, on ? s.alertPushDone : s.alertPushFailed);
  }
}

class _ChatWay extends ConsumerWidget {
  const _ChatWay(this.chat);

  final AlertChat chat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final change = ref.read(alertsProvider.notifier);
    return _Way(
      icon: TapishIcons.link,
      name: chat.isSlack ? 'Slack' : 'Telegram',
      line: chat.broken ? s.alertBroken : s.alertGoesTo(chat.name),
      actions: [
        if (!chat.broken)
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.alertDetails,
            value: chat.details,
            onChanged: (on) =>
                unawaited(tryWay(context, change.setDetails(chat.id, on: on))),
          ),
        OnlineButton(
          compact: true,
          label: s.alertDisconnect,
          kind: ButtonKind.ghost,
          onPressed: () =>
              unawaited(tryWay(context, change.disconnect(chat.id))),
        ),
      ],
    );
  }
}
