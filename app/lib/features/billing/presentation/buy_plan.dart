import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/billing/presentation/billing_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String storeWords(Strings s, StoreAnswer answer) => switch (answer) {
  StoreAnswer.waiting => s.buyWaiting,
  StoreAnswer.otherWorkspace => s.buyOther,
  StoreAnswer.left => s.returnNone,
  _ => s.buyFailed,
};

/// BILL-03. On the web a confirmation comes first; in a phone app the store
/// shows its own.
Future<void> buyPlan(
  BuildContext context,
  WidgetRef ref,
  Shop shop,
  PlanName plan,
  PlanPeriod period,
) async {
  final s = Strings.of(context);
  final router = GoRouter.of(context);
  final store = ref.read(storeBillingProvider);
  final b = ref.read(billingProvider).value;
  if (shop.channel == PayChannel.web || store == null || b == null) {
    await showTapishDialog<void>(
      context,
      (_) => _BuyDialog(shop, plan, period),
    );
    return;
  }
  final id = ref.read(myWorkspaceProvider).requireValue.id;
  try {
    final answer = await store.buy(
      id,
      plan,
      period,
      from: b.isPaid ? b.paid : null,
      fromPeriod: b.period,
    );
    if (answer == StoreAnswer.bought) return router.go(Routes.planReturn);
    if (context.mounted) showTapishSnack(context, storeWords(s, answer));
  } on BillingRefused catch (error) {
    if (context.mounted) showTapishSnack(context, whyNot(s, error));
  } on SyncFailure catch (error) {
    if (context.mounted) showTapishSnack(context, whyNot(s, error));
  }
}

class _BuyDialog extends ConsumerStatefulWidget {
  const _BuyDialog(this.shop, this.plan, this.period);

  final Shop shop;
  final PlanName plan;
  final PlanPeriod period;

  @override
  ConsumerState<_BuyDialog> createState() => _BuyDialogState();
}

class _BuyDialogState extends ConsumerState<_BuyDialog> {
  late final BillingState _now = ref.read(billingProvider).requireValue!;
  late final String _id = ref.read(myWorkspaceProvider).requireValue.id;
  PlanChange? _change;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_now.isPaid) unawaited(_preview());
  }

  Future<void> _preview() async {
    try {
      final change = await ref
          .read(billingServerProvider)!
          .preview(_id, widget.plan, widget.period);
      if (mounted) setState(() => _change = change);
    } on BillingRefused catch (error) {
      _fail(error);
    } on SyncFailure catch (error) {
      _fail(error);
    }
  }

  void _fail(Object error) {
    if (mounted) {
      setState(() {
        _busy = false;
        _error = whyNot(Strings.of(context), error);
      });
    }
  }

  Future<void> _go() async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final router = GoRouter.of(context);
    final server = ref.read(billingServerProvider)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_now.isPaid) {
        await server.act(
          _id,
          PlanAct.change,
          plan: widget.plan,
          period: widget.period,
        );
        await ref.read(billingProvider.notifier).refresh();
        if (!mounted) return;
        final name = planWord(s, widget.plan);
        showTapishSnack(
          context,
          _change?.from == null
              ? s.buyChanged(name)
              : s.buyChangedLater(name, f.day(_change!.from!.toLocal())),
        );
        Navigator.pop(context);
        return router.go(Routes.billing);
      }
      final page = await server.start(_id, widget.plan, widget.period);
      if (!mounted) return;
      if (page == null) {
        Navigator.pop(context);
        return router.go(Routes.planReturn);
      }
      await ref.read(leaveForProvider)(page);
    } on BillingRefused catch (error) {
      _fail(error);
    } on SyncFailure catch (error) {
      _fail(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final price = widget.shop.price(widget.plan, widget.period)!;
    final words = priceWords(s, f, price.money, widget.period);
    final change = _change;
    final renews = periodAfter(now, widget.period);
    final people = _now.uses['people'] ?? 0;
    return TapishDialog(
      title: s.buyTitle(
        planWord(s, widget.plan),
        periodWord(s, widget.period).toLowerCase(),
        ref.watch(myWorkspaceProvider).requireValue.name,
      ),
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
        TapishButton(
          label: _now.isPaid ? s.buyChange : s.buyGo,
          loading: _busy,
          loadingLabel: s.working,
          onPressed: _now.isPaid && change == null ? null : _go,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          if (_error != null)
            TapishBanner(title: _error!, kind: BannerKind.error),
          if (_now.isPaid && change == null && _error == null)
            Skeleton(height: TapishType.body.fontSize! * 3),
          for (final line in [
            if (!_now.isPaid) s.buyPrice(words, f.day(renews)),
            if (change?.today case final today?)
              s.buyToday(f.money(today), words),
            if (change?.from case final from?)
              s.buyLater(f.day(from.toLocal()), planWord(s, _now.paid)),
            if (change?.from != null && people > 0) s.buyPeople(people),
            s.planPriceStays(words),
            if (_now.isTrial(now))
              s.buyTrial(
                (_now.trialEndsAt.difference(now).inMinutes / (24 * 60)).ceil(),
              ),
            if (!_now.isPaid) s.buySeller(widget.shop.seller),
          ])
            Text(line, style: TapishType.body.copyWith(color: c.ink2)),
        ],
      ),
    );
  }
}

/// Where the payment page sends the person back to. The address says only
/// how the page was left; the plan comes from the server.
class PlanReturnScreen extends ConsumerStatefulWidget {
  const PlanReturnScreen({super.key, this.left = false});

  /// Without having paid.
  final bool left;

  @override
  ConsumerState<PlanReturnScreen> createState() => _PlanReturnScreenState();
}

class _PlanReturnScreenState extends ConsumerState<PlanReturnScreen> {
  Timer? _timer;
  int _tries = 0;

  @override
  void initState() {
    super.initState();
    if (widget.left) return;
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _tries++;
      final paid = ref.read(billingProvider).value?.isPaid ?? false;
      // After a minute it says so, and goes on asking for a while.
      if (paid || _tries > 200) return timer.cancel();
      unawaited(ref.read(billingProvider.notifier).refresh());
      if (_tries == 20) setState(() {});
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
    final c = context.colors;
    final b = ref.watch(billingProvider).value;
    final paid = b?.isPaid ?? false;
    void done() => context.go(Routes.billing);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(TapishSpace.s4),
        child: Semantics(
          liveRegion: true,
          child: paid
              ? StateMessage(
                  icon: TapishIcons.check,
                  title: s.returnThanks(planWord(s, b!.paid)),
                  text: b.paused.isEmpty ? null : s.returnPaused,
                  action: s.returnDone,
                  onAction: done,
                )
              : widget.left
              ? StateMessage(
                  title: s.returnNone,
                  action: s.returnDone,
                  onAction: done,
                )
              : _tries >= 20
              ? StateMessage(
                  icon: TapishIcons.hourglass,
                  title: s.returnSlow,
                  action: s.returnDone,
                  onAction: done,
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: TapishSpace.s3,
                  children: [
                    const TapishSpinner(),
                    Text(
                      s.returnChecking,
                      style: TapishType.headingSm.copyWith(color: c.ink),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
