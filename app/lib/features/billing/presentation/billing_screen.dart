import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import 'package:tapish/features/billing/presentation/buy_plan.dart';
import 'package:tapish/features/billing/presentation/cancel_plan.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/support/presentation/legal_links.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// BILL-01.
class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  String? _busy;
  String? _error;

  Future<void> _run(String what, Future<String?> Function() work) async {
    if (_busy != null) return;
    setState(() {
      _busy = what;
      _error = null;
    });
    final s = Strings.of(context);
    try {
      final said = await work();
      await ref.read(billingProvider.notifier).refresh();
      if (mounted && said != null) showTapishSnack(context, said);
    } on BillingRefused {
      if (mounted) setState(() => _error = s.planFailed);
    } on SyncFailure catch (failure) {
      if (mounted) {
        setState(
          () => _error = failure is NoConnection ? s.noServer : s.planFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final found = ref.watch(billingProvider);
    final b = found.value;
    if (b == null) {
      return SettingsPage(
        title: s.billing,
        children: [
          if (found.hasError)
            StateMessage(
              title: s.planLoadFailed,
              action: s.tryAgain,
              onAction: () => ref.invalidate(billingProvider),
            )
          else
            ListSkeleton(label: s.startLoading),
        ],
      );
    }
    final onWeb = ref.watch(onWebProvider);
    final store = ref.watch(storeBillingProvider);
    final shop = ref.watch(shopProvider).value;
    final server = ref.watch(billingServerProvider)!;
    final id = ref.watch(myWorkspaceProvider).requireValue.id;
    // A plan is changed where it was bought.
    final here = b.isPaid && shop != null && b.channel == shop.channel;
    final act = b.manages && here;
    final words = planWord(s, b.paid);

    final (heading, line) = _status(s, f, b, now);
    final paused = {
      'level': (_) => s.pausedLevel,
      'automations': s.pausedAutomations,
      'schedules': s.pausedSchedules,
      'people': s.pausedPeople,
    };
    final rows = planRows(s, f);
    Text quiet(String text) =>
        Text(text, style: TapishType.bodySm.copyWith(color: c.ink2));

    return SettingsPage(
      title: s.billing,
      children: [
        if (shop?.test ?? false) TapishBanner(title: s.planTestMode),
        if (_error != null)
          TapishBanner(title: _error!, kind: BannerKind.error),
        if (b.state == PaidState.problem && b.until != null)
          TapishBanner(
            title: s.planProblem(f.day(b.until!.toLocal()), words),
            kind: BannerKind.error,
          ),
        TapishCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapishSpace.s2,
            children: [
              Semantics(
                header: true,
                child: Text(
                  heading,
                  style: TapishType.heading.copyWith(color: c.ink),
                ),
              ),
              if (b.state != PaidState.problem)
                Text(line, style: TapishType.body.copyWith(color: c.ink)),
              if (b.isTrial(now))
                ExcludeSemantics(
                  child: TapishMeter(
                    '',
                    '',
                    1 - b.trialEndsAt.difference(now).inHours / (21 * 24),
                  ),
                ),
              if (b.next != null && b.until != null)
                Text(
                  s.planWaits(planWord(s, b.next!), f.day(b.until!.toLocal())),
                  style: TapishType.body.copyWith(color: c.ink),
                ),
              if (b.isPaid && b.channel != null)
                quiet(
                  b.channel == PayChannel.web
                      ? here
                            ? s.planByWeb(shop.seller)
                            : s.planByWebPlain
                      : s.planByStore(storeWord(s, b.channel!)),
                ),
              if (b.price != null &&
                  b.period != null &&
                  b.isPaid &&
                  b.state != PaidState.cancelled)
                quiet(s.planPriceStays(priceWords(s, f, b.price!, b.period!))),
              if (b.period == PlanPeriod.year &&
                  b.state == PaidState.active &&
                  b.ownerEmail != null)
                quiet(s.planReminder(b.ownerEmail!)),
              if (b.isPaid && b.channel != null && b.manages && !here)
                if (onWeb && b.channel != PayChannel.web)
                  quiet(s.planOtherStore(storeWord(s, b.channel!)))
                else if (!onWeb)
                  quiet(s.planOtherApp),
            ],
          ),
        ),
        if (b.paused.isNotEmpty)
          SettingsSection(
            title: s.planPausedTitle,
            text: s.planPausedKept,
            children: [
              Column(
                children: [
                  for (final MapEntry(:key, :value) in b.paused.entries)
                    if (paused[key] case final words?)
                      MenuRow(
                        label: words(value),
                        icon: TapishIcons.pause,
                        onPressed: () => context.go(switch (key) {
                          'level' || 'automations' => Routes.automations,
                          'schedules' => Routes.money,
                          _ => Routes.billing,
                        }),
                      ),
                ],
              ),
            ],
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s2,
          children: [
            TapishButton(
              label: s.planSee,
              large: true,
              expand: true,
              onPressed: () => context.go(Routes.plans),
            ),
            if (act && b.next != null)
              OnlineButton(
                label: s.planKeep(words),
                kind: ButtonKind.secondary,
                busy: _busy == 'keep',
                onPressed: () => _run('keep', () async {
                  await server.act(id, PlanAct.keep);
                  return s.planKept(words);
                }),
              ),
            if (act &&
                ref.watch(featureProvider(Feature.purchases)) &&
                b.state == PaidState.active &&
                b.next == null &&
                b.period == PlanPeriod.month)
              OnlineButton(
                label: s.planToYear,
                kind: ButtonKind.secondary,
                onPressed: () =>
                    buyPlan(context, ref, shop, b.paid, PlanPeriod.year),
              ),
            if (act && b.state == PaidState.cancelled && onWeb)
              OnlineButton(
                label: s.planResume,
                kind: ButtonKind.secondary,
                busy: _busy == 'resume',
                onPressed: () => _run('resume', () async {
                  await server.act(id, PlanAct.resume);
                  return s.planResumed(f.day(b.until!.toLocal()));
                }),
              ),
            if (act && onWeb)
              OnlineButton(
                label: s.planPayMethod,
                kind: ButtonKind.secondary,
                busy: _busy == 'manage',
                onPressed: () => _run('manage', () async {
                  final page = await server.manage(id);
                  if (page == null) return s.planNoPage;
                  await ref.read(openLinkProvider)(page);
                  return null;
                }),
              ),
            if (act && !onWeb && store != null)
              OnlineButton(
                label: s.planManageStore(storeWord(s, store.channel)),
                kind: ButtonKind.secondary,
                busy: _busy == 'store',
                onPressed: () => _run('store', () async {
                  await store.manage(id);
                  return null;
                }),
              ),
            if (!onWeb && store != null && b.manages && shop != null)
              OnlineButton(
                label: s.planRestore,
                kind: ButtonKind.secondary,
                busy: _busy == 'restore',
                onPressed: () => _run(
                  'restore',
                  () async => switch (await store.restore(id)) {
                    StoreAnswer.bought => s.planRestored,
                    StoreAnswer.left => s.planRestoredNone,
                    final other => storeWords(s, other),
                  },
                ),
              ),
            if (b.manages && shop != null)
              TapishButton(
                label: s.planHistory,
                kind: ButtonKind.secondary,
                large: true,
                expand: true,
                onPressed: () => context.go(Routes.planHistory),
              ),
            // A plan of the web can be cancelled from everywhere.
            if (b.manages &&
                b.isPaid &&
                b.state != PaidState.cancelled &&
                (here || b.channel == PayChannel.web && store != null))
              OnlineButton(
                label: s.planCancel,
                kind: ButtonKind.ghost,
                onPressed: () => cancelPlan(context, ref, b),
              ),
            if (!b.manages) quiet(s.planOnlyManagers),
            const LegalLinks(),
          ],
        ),
        SettingsSection(
          title: s.planMonth,
          children: [
            for (final (key, name) in [
              ('papers', s.meterPapers),
              ('drafts', s.planDrafts),
              ('messages', s.meterMessages),
              ('readings', s.planReadings),
              ('sequences', s.meterSequences),
              ('people', s.meterPeople),
            ])
              if (b.limits[key] case final most?)
                TapishMeter(
                  name,
                  s.usedOf(f.integer(b.used[key] ?? 0), f.integer(most)),
                  (b.used[key] ?? 0) / most,
                ),
            for (final (:kind, :until) in b.given)
              quiet(
                s.planGivenLine(switch (kind) {
                  'drafts' => s.planDrafts,
                  'messages' => s.meterMessages,
                  _ => s.planReadings,
                }, f.day(until.toLocal())),
              ),
            quiet(s.meterAgain(f.day(DateTime(now.year, now.month + 1)))),
          ],
        ),
        SettingsSection(
          title: s.planIncluded,
          children: [
            Column(
              children: [
                for (final row in rows)
                  PlanLine(row.name, row.values[b.plan.index]),
              ],
            ),
          ],
        ),
      ],
    );
  }

  static (String, String) _status(
    Strings s,
    Formats f,
    BillingState b,
    DateTime now,
  ) {
    String day(DateTime at) => f.day(at.toLocal());
    final plan = planWord(s, b.plan);
    if (b.isGranted) return (plan, s.planGiven(day(b.grantedUntil!)));
    if (b.isPaid) {
      if (b.until == null) return (plan, s.planNoEnd);
      if (b.state == PaidState.cancelled) {
        return (plan, s.planCancelled(day(b.until!)));
      }
      final period = periodWord(s, b.period ?? PlanPeriod.month);
      return (
        plan,
        b.price == null
            ? s.planPaidPlain(period, day(b.until!))
            : s.planPaid(period, f.money(b.price!), day(b.until!)),
      );
    }
    if (b.isTrial(now)) {
      final end = b.trialEndsAt.toLocal();
      return (
        s.planTrialName,
        DateUtils.isSameDay(end, now)
            ? s.planTrialToday(f.time(end))
            : s.planTrial(
                (b.trialEndsAt.difference(now).inMinutes / (24 * 60)).ceil(),
                day(end),
              ),
      );
    }
    final since = now.difference(b.trialEndsAt).inDays;
    return (
      plan,
      since >= 0 && since < 14
          ? s.planTrialEnded(day(b.trialEndsAt))
          : s.planFreeLine,
    );
  }
}

/// A name with its value at the end, over a thin line.
class PlanLine extends StatelessWidget {
  const PlanLine(this.name, this.value, {super.key});

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.rule)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s3,
          children: [
            Expanded(
              flex: 3,
              child: Text(
                name,
                style: TapishType.bodySm.copyWith(color: c.ink2),
              ),
            ),
            Expanded(
              flex: 2,
              child: TabularText(
                value,
                textAlign: TextAlign.end,
                style: TapishType.label.copyWith(color: c.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
