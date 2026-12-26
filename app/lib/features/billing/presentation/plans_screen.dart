import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/billing/presentation/billing_screen.dart';
import 'package:tapish/features/billing/presentation/billing_words.dart';
import 'package:tapish/features/billing/presentation/buy_plan.dart';
import 'package:tapish/features/billing/presentation/cancel_plan.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// BILL-02.
class PlansScreen extends ConsumerStatefulWidget {
  const PlansScreen({super.key});

  @override
  ConsumerState<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends ConsumerState<PlansScreen> {
  PlanPeriod _period = PlanPeriod.month;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final b = ref.watch(billingProvider).value;
    final onWeb = ref.watch(onWebProvider);
    final online = ref.watch(onlineProvider).value ?? true;
    final asked = ref.watch(shopProvider);
    final shop = asked.value;
    final failed = asked.hasError && !asked.isLoading;
    final waiting = asked.isLoading && !asked.hasValue;
    // Only the web names prices where nothing can be bought.
    final infoOnly = !waiting && !failed && shop == null;
    final prices = shop?.prices ?? (infoOnly && onWeb ? listPrices : null);
    PlanPrice? price(PlanName plan, PlanPeriod period) =>
        prices?.where((p) => p.plan == plan && p.period == period).firstOrNull;
    final month = price(PlanName.pro, PlanPeriod.month);
    final year = price(PlanName.pro, PlanPeriod.year);
    final saved = month == null || year == null
        ? null
        : savedPercent(month.money, year.money);
    final may =
        online &&
        shop != null &&
        b != null &&
        b.manages &&
        (!b.isPaid || b.channel == shop.channel);
    final selling = ref.watch(featureProvider(Feature.purchases));
    final rows = planRows(s, f);

    Widget? button(PlanName plan) {
      if (!may) return null;
      if (plan == PlanName.free) {
        return b.isPaid && b.state != PaidState.cancelled
            ? TapishButton(
                label: s.plansToFree,
                kind: ButtonKind.secondary,
                expand: true,
                onPressed: () => cancelPlan(context, ref, b),
              )
            : null;
      }
      if (!selling || price(plan, _period) == null) return null;
      // Down and to another period at once, or to a shorter period, is
      // cancelling and buying again.
      final can =
          !b.isPaid ||
          b.state == PaidState.active &&
              b.next == null &&
              switch (plan.index - b.paid.index) {
                > 0 =>
                  !(b.period == PlanPeriod.year && _period == PlanPeriod.month),
                0 => b.period == PlanPeriod.month && _period == PlanPeriod.year,
                _ => b.period == _period,
              };
      return can
          ? TapishButton(
              label: s.plansChoose(planWord(s, plan)),
              kind: plan == PlanName.pro
                  ? ButtonKind.primary
                  : ButtonKind.secondary,
              expand: true,
              onPressed: () => buyPlan(context, ref, shop, plan, _period),
            )
          : null;
    }

    Widget column(PlanName plan, {bool level = false}) {
      final at = price(plan, _period);
      final mine = b?.plan == plan;
      return TapishCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s2,
          children: [
            Wrap(
              spacing: TapishSpace.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    planWord(s, plan),
                    style: TapishType.heading.copyWith(color: c.ink),
                  ),
                ),
                if (mine) Overline(s.planYours, color: c.ink2),
              ],
            ),
            if (plan == PlanName.free)
              Text(
                s.planFreeLine,
                style: TapishType.headingSm.copyWith(color: c.ink),
              )
            else if (at != null) ...[
              Text(
                priceWords(s, f, at.money, _period, text: at.text),
                style: TapishType.headingSm.copyWith(color: c.ink),
              ),
              if (_period == PlanPeriod.year && at.text == null)
                Text(
                  s.planMonthOfYear(
                    f.money(Money(at.money.minor ~/ 12, at.money.currency)),
                  ),
                  style: TapishType.bodySm.copyWith(color: c.ink2),
                ),
            ] else if (waiting && online)
              const Skeleton(width: 120, height: 20),
            // Beside each other the rows of the plans stand level.
            ?button(plan) ??
                (level && may
                    ? const SizedBox(height: TapishSize.controlMd)
                    : null),
            Column(
              children: [
                for (final row in rows)
                  PlanLine(row.name, row.values[plan.index]),
              ],
            ),
          ],
        ),
      );
    }

    return SettingsPage(
      title: s.plansTitle,
      backTo: Routes.billing,
      backLabel: s.billing,
      maxWidth: 1080,
      children: [
        if (shop?.test ?? false) TapishBanner(title: s.planTestMode),
        if (!selling) TapishBanner(title: s.plansPaused),
        if (!online)
          TapishBanner(title: s.plansOffline, kind: BannerKind.offline)
        else if (failed)
          TapishBanner(
            title: s.plansNoPrices,
            kind: BannerKind.error,
            action: TapishButton(
              label: s.tryAgain,
              kind: ButtonKind.secondary,
              onPressed: () => ref.invalidate(shopProvider),
            ),
          ),
        if (infoOnly && onWeb)
          Semantics(
            header: true,
            child: Text(
              s.plansList,
              style: TapishType.headingSm.copyWith(color: c.ink),
            ),
          ),
        if (prices != null || waiting)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishSegmented<PlanPeriod>(
              options: {
                PlanPeriod.month: s.planMonthly,
                PlanPeriod.year: saved == null
                    ? s.planYearly
                    : '${s.planYearly} · ${s.plansSave(saved)}',
              },
              value: _period,
              onChanged: (p) => setState(() => _period = p),
            ),
          ),
        if (b != null &&
            b.isPaid &&
            b.uses['people'] != null &&
            b.uses['people']! > 0 &&
            b.paid == PlanName.team)
          TapishBanner(title: s.buyPeople(b.uses['people']!)),
        LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 720
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: TapishSpace.s3,
                    children: [
                      for (final plan in PlanName.values)
                        Expanded(child: column(plan, level: true)),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: TapishSpace.s3,
                  children: [for (final plan in PlanName.values) column(plan)],
                ),
        ),
        for (final line in [
          s.plansFreeLevel,
          if (prices != null) s.plansOnePrice,
          if (shop?.channel == PayChannel.web) s.plansTax,
          if (b?.isTrial(now) ?? false) s.plansNoCard,
          s.plansStays,
          s.plansCancel,
          s.plansData,
        ])
          Text(line, style: TapishType.bodySm.copyWith(color: c.ink2)),
      ],
    );
  }
}
