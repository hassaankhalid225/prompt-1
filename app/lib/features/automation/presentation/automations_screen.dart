import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/automation/presentation/automation_words.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The three screens of the place Automations.
enum AutomationTab {
  rules(Routes.automations),
  followUps(Routes.sequences),
  activity(Routes.activity);

  const AutomationTab(this.path);

  final String path;
}

class AutomationFrame extends StatelessWidget {
  const AutomationFrame({required this.tab, required this.children, super.key});

  final AutomationTab tab;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
      ),
      children: [
        ScreenHeader(title: s.automations),
        Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TapishSpace.s4,
                children: [
                  TapishSegmented<AutomationTab>(
                    options: {
                      AutomationTab.rules: s.autoRules,
                      AutomationTab.followUps: s.autoFollowUps,
                      AutomationTab.activity: s.autoActivity,
                    },
                    value: tab,
                    onChanged: (to) => context.go(to.path),
                  ),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// AUTO-01: how much runs by itself, and the rules.
class AutomationsScreen extends ConsumerWidget {
  const AutomationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final all = ref.watch(automationsProvider).value;
    // A member sees the rules of the workspace and changes none.
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? true;
    final changes = manages ? ref.watch(automationChangesProvider) : null;
    final setup = ref.watch(mailSetupProvider).value;
    final mail = manages ? ref.watch(mailChangesProvider) : null;
    final own = [
      for (final a in all ?? const <Automation>[])
        if (a.builtIn == null) a,
    ]..sort((a, b) => a.name.compareTo(b.name));
    Automation? shipped(String key) =>
        all?.where((a) => a.builtIn == key).firstOrNull;

    Future<void> set(Json fields) async {
      await mail!.setAutopilot(fields);
      ref.invalidate(mailSetupProvider);
    }

    final level = setup?.autopilot['level'] as String? ?? 'assisted';
    final line = setup?.autopilot['dismiss_below'] as int?;
    final small = TapishType.bodySm.copyWith(color: c.ink2);

    return AutomationFrame(
      tab: AutomationTab.rules,
      children: [
        if (setup?.paused ?? false)
          TapishBanner(
            kind: BannerKind.warning,
            title: s.autoPaused,
            text: s.autoPausedText,
            action: TapishButton(
              label: s.autoCarryOn,
              kind: ButtonKind.secondary,
              onPressed: mail == null
                  ? null
                  : () => saveTap(context, set({'paused_at': null})),
            ),
          ),
        SettingsSection(
          title: s.autoLevel,
          children: [
            TapishSegmented<String>(
              options: {
                'manual': s.levelManual,
                'assisted': s.levelAssisted,
                'autopilot': s.levelAutopilot,
              },
              value: level,
              onChanged: setup == null || mail == null
                  ? null
                  : (to) => saveTap(context, set({'level': to})),
            ),
            Text(switch (level) {
              'manual' => s.levelManualText,
              'autopilot' => s.levelAutopilotText,
              _ => s.levelAssistedText,
            }, style: small),
            MenuRow(
              label: s.autoHours,
              icon: TapishIcons.time,
              onPressed: () => context.go(Routes.mail),
            ),
          ],
        ),
        SettingsSection(
          title: s.autoReady,
          children: [
            if (all == null) ListSkeleton(label: s.startLoading),
            for (final key in const ['tellHot', 'quietLead', 'followProposal'])
              if (shipped(key) case final item?)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TapishCheck(
                      kind: CheckKind.toggle,
                      label: builtInWords(s, item).$1,
                      value: item.isOn,
                      onChanged: changes == null
                          ? null
                          : (on) =>
                                unawaited(changes.edit(item.id, {'is_on': on})),
                    ),
                    Text(builtInWords(s, item).$2, style: small),
                  ],
                ),
            ChoiceField<int>(
              label: s.autoDismiss,
              value: line ?? 0,
              options: {
                0: s.autoDismissOff,
                for (final n in {20, 30, 40, 50, ?line}) n: f.integer(n),
              },
              help: s.autoDismissText,
              onPicked: setup == null || mail == null
                  ? null
                  : (n) => saveTap(
                      context,
                      set({'dismiss_below': n == 0 ? null : n}),
                    ),
            ),
          ],
        ),
        SettingsSection(
          title: s.autoOwn,
          children: [
            if (all != null && own.isEmpty) Text(s.autoOwnNone, style: small),
            for (final a in own)
              MenuRow(
                label: a.name,
                icon: TapishIcons.automations,
                detail: a.failing
                    ? s.autoFailing
                    : [
                        if (!a.isOn) s.autoOffWord,
                        a.start?.word(s) ?? '',
                        if (a.lastRunAt case final at?)
                          s.autoLastRun(momentWords(s, f, at, now)),
                      ].join(' · '),
                onPressed: manages
                    ? () => context.go(Routes.automation(a.id))
                    : null,
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.autoNew,
                icon: TapishIcons.plus,
                onPressed: changes == null
                    ? null
                    : () => context.go(Routes.newAutomation),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// AUTO-07 and AUTO-10: what comes, and what was done.
class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final changes = ref.watch(automationChangesProvider);
    final mail = ref.watch(mailChangesProvider);
    final done = [...?ref.watch(doneProvider).value]
      ..sort((a, b) => b.at.compareTo(a.at));
    final queued = [
      for (final m in ref.watch(messagesProvider).value ?? const <Message>[])
        if (m.status == MailStatus.queued && m.sendAt != null) m,
    ];
    final running = [
      for (final e
          in ref.watch(enrolmentsProvider).value ?? const <Enrolment>[])
        if (e.state == EnrolmentState.running && e.nextAt != null) e,
    ]..sort((a, b) => a.nextAt!.compareTo(b.nextAt!));
    final body = TapishType.body.copyWith(color: c.ink);
    final small = TapishType.caption.copyWith(color: c.ink2);

    VoidCallback? record(String? leadId, String? clientId) => leadId != null
        ? () => context.go(Routes.myLead(leadId))
        : clientId != null
        ? () => context.go(Routes.client(clientId))
        : null;

    Future<void> undo(Done item) async {
      try {
        final ok = await changes!.undo(item.id);
        if (!ok && context.mounted) showTapishSnack(context, s.undoTooLate);
      } on SyncFailure {
        if (context.mounted) showTapishSnack(context, s.needsConnection);
      }
    }

    return AutomationFrame(
      tab: AutomationTab.activity,
      children: [
        SettingsSection(
          title: s.comingUp,
          children: [
            if (queued.isEmpty && running.isEmpty)
              Text(s.comingNone, style: small),
            for (final m in queued)
              Row(
                children: [
                  Expanded(
                    child: MenuRow(
                      label: s.comingEmail(m.subject, m.who),
                      icon: TapishIcons.mail,
                      detail: momentWords(s, f, m.sendAt!.toLocal(), now),
                      onPressed: record(m.leadId, m.clientId),
                    ),
                  ),
                  TapishIconButton(
                    icon: TapishIcons.close,
                    label: s.comingStop,
                    onPressed: mail == null
                        ? null
                        : () => saveTap(context, mail.stop(m.id)),
                  ),
                ],
              ),
            for (final e in running)
              MenuRow(
                label: s.comingStep(e.name, e.person),
                icon: TapishIcons.automations,
                detail: momentWords(s, f, e.nextAt!.toLocal(), now),
                onPressed: record(e.leadId, e.clientId),
              ),
          ],
        ),
        SettingsSection(
          title: s.doneForYou,
          children: [
            if (done.isEmpty) Text(s.doneNone, style: small),
            for (final item in done.take(200))
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(doneWords(s, item), style: body),
                        Text(
                          [
                            s.doneBy(item.by, momentWords(s, f, item.at, now)),
                            if (item.undone) s.undone,
                          ].join(' · '),
                          style: small,
                        ),
                      ],
                    ),
                  ),
                  if (ref.watch(featureProvider(Feature.assistant)))
                    TapishIconButton(
                      icon: TapishIcons.assistant,
                      label: s.astAskWhy,
                      onPressed: () =>
                          context.go(Routes.askAbout('activity', item.id)),
                    ),
                  if (item.canUndo)
                    TapishButton(
                      label: s.undo,
                      kind: ButtonKind.ghost,
                      onPressed: changes == null ? null : () => undo(item),
                    )
                  else if (record(item.leadId, item.clientId) case final open?)
                    TapishIconButton(
                      icon: TapishIcons.chevronEnd,
                      label: s.open,
                      onPressed: open,
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
