import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/arrivals/presentation/hooks_screen.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum _Box { gmail, outlook, other }

/// CAP-08: email that is sent on to the workspace becomes leads.
class MailInScreen extends ConsumerStatefulWidget {
  const MailInScreen({super.key});

  @override
  ConsumerState<MailInScreen> createState() => _MailInScreenState();
}

class _MailInScreenState extends ConsumerState<MailInScreen> {
  final _sender = TextEditingController();
  _Box _box = _Box.gmail;

  @override
  void dispose() {
    _sender.dispose();
    super.dispose();
  }

  Future<bool> _change(String action, [String? value]) =>
      tryWay(context, ref.read(waysProvider.notifier).mail(action, value));

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? true;
    final body = TapishType.body.copyWith(color: c.ink);
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    return WayPage(
      title: s.waysMail,
      text: s.mailInText,
      builder: (ways) {
        final mail = ways.mail;
        return [
          if (ref.watch(demoProvider))
            TapishBanner(title: s.wayDemo, icon: TapishIcons.info),
          if (mail.address case final address?)
            CopyLine(label: s.mailInAddress, text: address)
          else
            TapishBanner(title: s.mailInOff, icon: TapishIcons.info),
          TapishBanner(
            title: s.mailInOnlyYours,
            text: s.mailInRisk,
            icon: TapishIcons.shieldCheck,
          ),
          SettingsSection(
            title: s.mailInBySelf,
            children: [
              TapishSegmented<_Box>(
                options: {
                  _Box.gmail: s.boxGmail,
                  _Box.outlook: s.boxOutlook,
                  _Box.other: s.boxOther,
                },
                value: _box,
                onChanged: (box) => setState(() => _box = box),
              ),
              for (final (i, step) in switch (_box) {
                _Box.gmail => s.stepsGmail,
                _Box.outlook => s.stepsOutlook,
                _Box.other => s.stepsOther,
              }.split('\n').indexed)
                Text(s.numberedStep(i + 1, step), style: body),
              Text(s.mailInGood, style: soft),
            ],
          ),
          SettingsSection(
            title: s.mailInWho,
            text: s.mailInWhoText,
            children: [
              TapishCheck(
                kind: CheckKind.toggle,
                label: s.mailInOpen,
                value: mail.open,
                onChanged: manages
                    ? (on) => _change(on ? 'open' : 'close')
                    : null,
              ),
              for (final sender in mail.senders)
                Row(
                  children: [
                    Expanded(child: Text(sender, style: body)),
                    if (manages)
                      TapishIconButton(
                        icon: TapishIcons.trash,
                        label: s.senderForget(sender),
                        onPressed: () => _change('forget', sender),
                      ),
                  ],
                ),
              if (manages) ...[
                TapishField(
                  label: s.senderAddress,
                  controller: _sender,
                  keyboard: TextInputType.emailAddress,
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TapishButton(
                    label: s.senderAdd,
                    icon: TapishIcons.plus,
                    kind: ButtonKind.secondary,
                    onPressed: () async {
                      if (await _change('allow', _sender.text)) _sender.clear();
                    },
                  ),
                ),
              ],
            ],
          ),
          if (ways.held.isNotEmpty)
            MenuRow(
              label: s.waysHeld,
              icon: TapishIcons.hourglass,
              detail: s.heldCount(ways.held.length),
              onPressed: () => context.go(Routes.heldItems),
            ),
          SettingsSection(
            title: s.mailInRecent,
            text: ways.mails.isEmpty ? s.mailInNone : null,
            children: [
              for (final arrived in ways.mails)
                ArrivalLine(
                  title: arrived.subject.isEmpty
                      ? s.mailNoSubject
                      : arrived.subject,
                  text: [
                    arrived.sender,
                    mailResult(s, arrived.result),
                    momentWords(s, f, arrived.at.toLocal(), DateTime.now()),
                  ].join(' · '),
                  leadId: arrived.leadId,
                ),
            ],
          ),
          if (manages && mail.address != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.mailInRenew,
                kind: ButtonKind.ghost,
                onPressed: () async {
                  if (await confirmWay(
                    context,
                    s.mailInRenewTitle,
                    s.mailInRenewText,
                    s.mailInRenew,
                  )) {
                    await _change('renew');
                  }
                },
              ),
            ),
        ];
      },
    );
  }
}
