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
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/mail_words.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

int minutesOf(String clock) {
  final [h, m, ...] = clock.split(':').map(int.parse).toList();
  return h * 60 + m;
}

List<String> weekdays(Strings s) => [
  s.monday, s.tuesday, s.wednesday, s.thursday, s.friday, s.saturday, //
  s.sunday,
];

/// MAIL-06, MAIL-07 and AUTO-01: how emails look, when automatic ones go, and
/// who gets none.
class MailSettings extends ConsumerWidget {
  const MailSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final workspace = ref.watch(myWorkspaceProvider).value;
    final online = ref.watch(onlineProvider).value ?? true;
    final found = ref.watch(mailSetupProvider);
    final setup = found.value;
    final changes = ref.watch(mailChangesProvider);
    final demo = ref.watch(demoProvider);
    final change = ref.read(myWorkspaceProvider.notifier);
    final container = ProviderScope.containerOf(context, listen: false);
    final small = TapishType.bodySm.copyWith(color: c.ink2);

    // Is also called by a field that stores after its page is gone.
    Future<void> after(Future<void> work) async {
      await work;
      container.invalidate(mailSetupProvider);
    }

    Future<void> sender(Map<String, Object?> fields) =>
        after(changes!.setSender(fields));
    Future<void> autopilot(Map<String, Object?> fields) =>
        after(changes!.setAutopilot(fields));

    void hours({String? opens, String? closes}) {
      final from = opens ?? setup!.opens;
      final until = closes ?? setup!.closes;
      if (minutesOf(from) >= minutesOf(until)) {
        showTapishSnack(context, s.hoursBad);
        return;
      }
      unawaited(saveTap(context, autopilot({'opens': from, 'closes': until})));
    }

    return SettingsPage(
      title: s.mailSettings,
      children: [
        if (!online)
          TapishBanner(title: s.mailNeedsNet, kind: BannerKind.offline)
        else if (found.hasError)
          StateMessage(
            icon: TapishIcons.error,
            title: s.couldNotLoad,
            action: s.tryAgain,
            onAction: () => ref.invalidate(mailSetupProvider),
          )
        else if (setup == null || workspace == null || changes == null)
          ListSkeleton(label: s.startLoading)
        else ...[
          if (setup.state.simulated)
            TapishBanner(
              icon: TapishIcons.info,
              title: demo ? s.mailInDemo : s.mailOffServer,
            ),
          if (setup.state.pausedUntil case final until?)
            TapishBanner(
              kind: BannerKind.warning,
              title: s.mailPausedTitle,
              text: setup.state.pausedFor == 'spam'
                  ? s.pausedSpam(f.day(until.toLocal()))
                  : s.pausedBounces(f.day(until.toLocal())),
            ),
          SettingsSection(
            title: s.mailFrom,
            text: setup.state.domain == null
                ? s.mailFromNone
                : s.mailFromText(
                    '${setup.state.address}@${setup.state.domain}',
                  ),
            children: [
              if (workspace.manages)
                SavingField(
                  label: s.postalAddress,
                  initial: workspace.workspace['address'] as String? ?? '',
                  lines: 3,
                  longest: 300,
                  help: s.postalHelp,
                  save: (text) => change.setWorkspace({
                    'address': text.isEmpty ? null : text,
                  }),
                ),
              TapishCheck(
                kind: CheckKind.toggle,
                label: s.withBusiness,
                value: setup.withBusiness,
                onChanged: (on) =>
                    saveTap(context, sender({'with_business': on})),
              ),
              SavingField(
                label: s.signature,
                initial: setup.signature,
                lines: 3,
                longest: 500,
                help: s.signatureHelp,
                save: (text) => sender({'signature': text}),
              ),
              TapishCheck(
                kind: CheckKind.toggle,
                label: s.copyReplies,
                value: setup.copyReplies,
                onChanged: (on) =>
                    saveTap(context, sender({'copy_replies': on})),
              ),
              Text(
                s.mailToday(setup.state.today, setup.state.limit),
                style: small,
              ),
            ],
          ),
          if (workspace.manages)
            SettingsSection(
              title: s.autopilotTitle,
              text: s.autopilotText,
              children: [
                TapishCheck(
                  kind: CheckKind.toggle,
                  label: s.autopilotPause,
                  value: setup.paused,
                  onChanged: (on) => saveTap(
                    context,
                    autopilot({
                      'paused_at': on
                          ? DateTime.now().toUtc().toIso8601String()
                          : null,
                    }),
                  ),
                ),
                ChoiceField<int>(
                  label: s.autopilotFrom,
                  value: minutesOf(setup.opens),
                  options: timesOfDay(f, also: minutesOf(setup.opens)),
                  onPicked: (at) => hours(opens: clockText(at)),
                ),
                ChoiceField<int>(
                  label: s.autopilotUntil,
                  value: minutesOf(setup.closes),
                  options: timesOfDay(f, also: minutesOf(setup.closes)),
                  onPicked: (at) => hours(closes: clockText(at)),
                ),
                Text(
                  s.autopilotDays,
                  style: TapishType.label.copyWith(color: c.ink),
                ),
                Wrap(
                  spacing: TapishSpace.s4,
                  children: [
                    for (final (i, day) in weekdays(s).indexed)
                      TapishCheck(
                        label: day,
                        value: setup.days.contains(i + 1),
                        // One day always stays.
                        onChanged:
                            setup.days.length == 1 && setup.days.contains(i + 1)
                            ? null
                            : (on) => saveTap(
                                context,
                                autopilot({
                                  'days': [
                                    for (var d = 1; d <= 7; d++)
                                      if (d == i + 1
                                          ? on
                                          : setup.days.contains(d))
                                        d,
                                  ],
                                }),
                              ),
                      ),
                  ],
                ),
                ChoiceField<int>(
                  label: s.autopilotCancel,
                  value: setup.cancelMinutes,
                  options: {
                    for (final n in {0, 5, 10, 30, 60, setup.cancelMinutes})
                      n: s.cancelMinutes(n),
                  },
                  onPicked: (n) =>
                      saveTap(context, autopilot({'cancel_minutes': n})),
                ),
              ],
            ),
        ],
        const _Blocked(),
      ],
    );
  }
}

class _Blocked extends ConsumerWidget {
  const _Blocked();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final changes = ref.watch(mailChangesProvider);
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? true;
    final all = [
      ...ref.watch(suppressionsProvider).value ?? const <Suppression>[],
    ]..sort((a, b) => a.email.compareTo(b.email));
    return SettingsSection(
      title: s.doNotEmail,
      text: s.blockedText,
      children: [
        if (all.isEmpty)
          Text(s.blockedNone, style: TapishType.body.copyWith(color: c.ink2)),
        for (final item in all)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.email,
                      style: TapishType.body.copyWith(color: c.ink),
                    ),
                    Text(
                      item.note.isEmpty
                          ? blockedWords(s, item.reason)
                          : item.note,
                      style: TapishType.caption.copyWith(color: c.ink2),
                    ),
                  ],
                ),
              ),
              // What the person themself asked for stays.
              if (manages &&
                  const {'doNotContact', 'bounced'}.contains(item.reason))
                TapishIconButton(
                  icon: TapishIcons.trash,
                  label: s.removeItem(item.email),
                  onPressed: changes == null
                      ? null
                      : () async {
                          await changes.unblock(item.id);
                          if (context.mounted) {
                            showTapishSnack(
                              context,
                              s.blockRemoved(item.email),
                            );
                          }
                        },
                ),
            ],
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishButton(
            label: s.blockAdd,
            icon: TapishIcons.plus,
            kind: ButtonKind.secondary,
            onPressed: changes == null
                ? null
                : () async {
                    final email = await showTapishDialog<String>(
                      context,
                      (_) => const _BlockDialog(),
                    );
                    if (email != null && !all.any((b) => b.email == email)) {
                      await changes.block(email, '');
                    }
                  },
          ),
        ),
      ],
    );
  }
}

class _BlockDialog extends StatefulWidget {
  const _BlockDialog();

  @override
  State<_BlockDialog> createState() => _BlockDialogState();
}

class _BlockDialogState extends State<_BlockDialog> {
  final _email = TextEditingController();
  bool _bad = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _add() {
    final email = _email.text.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return setState(() => _bad = true);
    }
    Navigator.pop(context, email);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.blockAdd,
      text: s.blockedText,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(label: s.blockAdd, onPressed: _add),
      ],
      child: TapishField(
        label: s.email,
        controller: _email,
        keyboard: TextInputType.emailAddress,
        error: _bad ? s.errNoAddress : null,
        inputFormatters: [LengthLimitingTextInputFormatter(254)],
        onChanged: (_) => setState(() => _bad = false),
        keepsFocus: true,
        onSubmitted: (_) => _add(),
      ),
    );
  }
}
