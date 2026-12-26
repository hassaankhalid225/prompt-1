import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/billing/presentation/billing_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// BILL-04. Two steps, and nothing stands in the way.
Future<void> cancelPlan(
  BuildContext context,
  WidgetRef ref,
  BillingState now,
) => showTapishDialog<void>(context, (_) => _CancelDialog(now));

class _CancelDialog extends ConsumerStatefulWidget {
  const _CancelDialog(this.now);

  final BillingState now;

  @override
  ConsumerState<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends ConsumerState<_CancelDialog> {
  final _words = TextEditingController();
  bool _second = false;
  bool _busy = false;
  String? _reason;
  String? _error;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  bool get _atStore =>
      widget.now.channel != null && widget.now.channel != PayChannel.web;

  Future<void> _cancel() async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final id = ref.read(myWorkspaceProvider).requireValue.id;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_atStore) {
        await ref.read(storeBillingProvider)?.manage(id);
      } else {
        await ref
            .read(billingServerProvider)!
            .act(
              id,
              PlanAct.cancel,
              reason: _reason,
              words: _words.text.trim().isEmpty
                  ? null
                  : _words.text.trim().characters.take(500).toString(),
            );
      }
      final now = await ref.read(billingProvider.notifier).refresh();
      if (!mounted) return;
      showTapishSnack(
        context,
        now != null && now.state == PaidState.active
            ? s.leaveStill
            : now != null && !now.isPaid
            ? s.leaveDoneNow
            : s.leaveDone(
                planWord(s, widget.now.paid),
                f.day((widget.now.until ?? DateTime.now()).toLocal()),
              ),
      );
      Navigator.pop(context);
    } on BillingRefused {
      _fail(s);
    } on SyncFailure {
      _fail(s);
    }
  }

  void _fail(Strings s) {
    if (mounted) {
      setState(() {
        _busy = false;
        _error = s.leaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final b = widget.now;
    final plan = planWord(s, b.paid);
    final day = f.day((b.until ?? DateTime.now()).toLocal());
    final unpaid = b.state == PaidState.problem;
    final uses = b.uses;
    Text line(String text) =>
        Text(text, style: TapishType.body.copyWith(color: c.ink2));
    final stay = TapishButton(
      label: s.leaveStay,
      kind: _second ? ButtonKind.secondary : ButtonKind.primary,
      onPressed: _busy ? null : () => Navigator.pop(context),
    );
    if (!_second) {
      return TapishDialog(
        title: s.leaveTitle(plan),
        actions: [
          TapishButton(
            label: s.continueLabel,
            kind: ButtonKind.secondary,
            onPressed: () => setState(() => _second = true),
          ),
          stay,
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s2,
          children: [
            line(unpaid ? s.leaveNow : s.leaveKeep(plan, day)),
            if (!unpaid) line(s.leaveFree(day)),
            Semantics(
              header: true,
              child: Text(
                s.leaveWhat,
                style: TapishType.label.copyWith(color: c.ink),
              ),
            ),
            if (b.onAutopilot) line(s.leaveLevel),
            if ((uses['automations'] ?? 0) > 0)
              line(s.leaveAutomations(uses['automations']!)),
            if ((uses['schedules'] ?? 0) > 0)
              line(s.leaveSchedules(uses['schedules']!)),
            if ((uses['people'] ?? 0) > 0) line(s.leavePeople(uses['people']!)),
            line(s.leaveLimits),
            line(s.leaveExport),
            if (b.period == PlanPeriod.year &&
                b.until != null &&
                b.until!.difference(DateTime.now()).inDays > 30)
              line(s.leaveNoRefund),
          ],
        ),
      );
    }
    return TapishDialog(
      title: s.leaveTitle(plan),
      actions: [
        TapishButton(
          label: _atStore
              ? s.leaveGoStore(storeWord(s, b.channel!))
              : s.planCancel,
          kind: ButtonKind.destructive,
          loading: _busy,
          loadingLabel: s.working,
          onPressed: _cancel,
        ),
        stay,
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          if (_error != null)
            TapishBanner(title: _error!, kind: BannerKind.error),
          if (_atStore)
            line(s.leaveStore(storeWord(s, b.channel!)))
          else ...[
            ChoiceField<String>(
              label: s.leaveWhy,
              value: _reason,
              options: {
                'price': s.leavePrice,
                'rare': s.leaveRare,
                'missing': s.leaveMissing,
                'broken': s.leaveBroken,
                'moving': s.leaveMoving,
                'other': s.otherReason,
              },
              onPicked: _busy ? null : (r) => setState(() => _reason = r),
            ),
            TapishField(
              label: s.leaveWords,
              controller: _words,
              lines: 3,
              enabled: !_busy,
            ),
          ],
        ],
      ),
    );
  }
}
