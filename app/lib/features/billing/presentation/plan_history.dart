import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/billing/presentation/billing_words.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// BILL-05.
class PlanHistoryScreen extends ConsumerWidget {
  const PlanHistoryScreen({super.key});

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    String nothing,
    Future<Uri?> Function(BillingServer server, String id) ask,
  ) async {
    final s = Strings.of(context);
    try {
      final page = await ask(
        ref.read(billingServerProvider)!,
        ref.read(myWorkspaceProvider).requireValue.id,
      );
      if (page != null) {
        await ref.read(openLinkProvider)(page);
      } else if (context.mounted) {
        showTapishSnack(context, nothing);
      }
    } on SyncFailure {
      if (context.mounted) showTapishSnack(context, s.planFailed);
    } on BillingRefused {
      if (context.mounted) showTapishSnack(context, s.planFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final b = ref.watch(billingProvider).value;
    final onWeb = ref.watch(onWebProvider);
    final store = ref.watch(storeBillingProvider);
    final found = ref.watch(planPaymentsProvider);
    final atStore = b?.channel != null && b!.channel != PayChannel.web;

    List<Widget> body() {
      if (b == null) return [ListSkeleton(label: s.startLoading)];
      if (!b.manages) return [StateMessage(title: s.historyClosed)];
      if (atStore) {
        final name = storeWord(s, b.channel!);
        return [
          Text(
            s.historyStore(name),
            style: TapishType.body.copyWith(color: c.ink2),
          ),
          if (store?.channel == b.channel)
            OnlineButton(
              label: s.historyStoreOpen(name),
              kind: ButtonKind.secondary,
              onPressed: () =>
                  store!.manage(ref.read(myWorkspaceProvider).requireValue.id),
            ),
        ];
      }
      if (!onWeb && b.channel == PayChannel.web) {
        return [
          Text(s.historyOther, style: TapishType.body.copyWith(color: c.ink2)),
        ];
      }
      final all = found.value;
      return [
        if (b.isPaid)
          OnlineButton(
            label: s.historyDetails,
            kind: ButtonKind.secondary,
            onPressed: () => _open(
              context,
              ref,
              s.planNoPage,
              (server, id) => server.manage(id),
            ),
          ),
        if (found.hasError)
          StateMessage(
            title: s.planLoadFailed,
            action: s.tryAgain,
            onAction: () => ref.invalidate(planPaymentsProvider),
          )
        else if (all == null)
          ListSkeleton(label: s.startLoading)
        else if (all.isEmpty)
          StateMessage(icon: TapishIcons.receipt, title: s.historyNone)
        else
          Column(
            children: [
              for (final p in all)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: c.rule)),
                  ),
                  child: Row(
                    spacing: TapishSpace.s2,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.plan == null || p.period == null
                                  ? f.day(p.at.toLocal())
                                  : s.historyFor(
                                      planWord(s, p.plan!),
                                      periodWord(s, p.period!).toLowerCase(),
                                    ),
                              style: TapishType.body.copyWith(color: c.ink),
                            ),
                            Text(
                              [
                                f.day(p.at.toLocal()),
                                switch (p.state) {
                                  'paid' => s.historyPaid,
                                  'refunded' => s.historyRefunded,
                                  _ => s.historyFailed,
                                },
                              ].join(' · '),
                              style: TapishType.bodySm.copyWith(color: c.ink2),
                            ),
                          ],
                        ),
                      ),
                      TabularText(
                        f.money(p.amount),
                        style: TapishType.label.copyWith(color: c.ink),
                      ),
                      if (p.state != 'failed')
                        TapishButton(
                          label: s.historyReceipt,
                          kind: ButtonKind.ghost,
                          onPressed: () => _open(
                            context,
                            ref,
                            s.historyNoReceipt,
                            (server, id) => server.receipt(id, p.id),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
      ];
    }

    return SettingsPage(
      title: s.planHistory,
      backTo: Routes.billing,
      backLabel: s.billing,
      children: body(),
    );
  }
}
