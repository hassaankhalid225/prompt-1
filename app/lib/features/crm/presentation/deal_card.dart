import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/presentation/close_lead.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/snooze.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/crm/presentation/task_tile.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum _CardAction { move, next, won, lost, snooze, open }

/// Rule P2: what the pipeline shows of a lead.
class DealCard extends ConsumerWidget {
  const DealCard(
    this.deal, {
    required this.quietLimit,
    super.key,
    this.lifted = false,
    this.onKey,
  });

  final Deal deal;
  final int quietLimit;

  /// Picked up with the keyboard or the pointer.
  final bool lifted;
  final KeyEventResult Function(KeyEvent event)? onKey;

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final s = Strings.of(context);
    final lead = deal.lead;
    final open = lead.stage.isOpen;
    final action = await showTapishDialog<_CardAction>(
      context,
      (context) => TapishDialog(
        title: lead.title,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Column(
          children: [
            for (final (action, words, icon) in [
              (_CardAction.open, s.open, TapishIcons.arrowEnd),
              (_CardAction.move, s.moveTo, TapishIcons.pipeline),
              if (open) ...[
                (_CardAction.next, s.setNextStep, TapishIcons.flag),
                (_CardAction.won, s.markWon, TapishIcons.check),
                (_CardAction.lost, s.markLost, TapishIcons.close),
                (_CardAction.snooze, s.snooze, TapishIcons.snooze),
              ],
            ])
              MenuRow(
                label: words,
                icon: icon,
                onPressed: () => Navigator.pop(context, action),
              ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _CardAction.open:
        context.go(Routes.myLead(lead.id));
      case _CardAction.move:
        await chooseStage(context, ref, lead);
      case _CardAction.next:
        await showTaskForm(context, leadId: lead.id, nextStep: true);
      case _CardAction.won:
        await moveLead(context, ref, lead, LeadStage.won);
      case _CardAction.lost:
        await moveLead(context, ref, lead, LeadStage.lost);
      case _CardAction.snooze:
        await snoozeLead(context, ref, lead);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final lead = deal.lead;
    final open = lead.stage.isOpen;
    final step = open ? deal.nextStep : null;
    final due = step == null ? null : dueWords(s, f, step, now);
    final value = lead.wonValue ?? lead.value;
    final who = [?lead.clientName, ?lead.company].join(' · ');
    final quiet = deal.quietDays(now, quietLimit);
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    return Pressable(
      onPressed: () => context.go(Routes.myLead(lead.id)),
      minTarget: false,
      onKey: onKey,
      builder: (context, state) => Container(
        decoration: BoxDecoration(
          color: Color.alphaBlend(stateLayer(c, state), c.surfaceRaised),
          border: Border.all(
            color: lifted ? c.ink : c.rule,
            width: lifted ? TapishStroke.emphasis : TapishStroke.hairline,
          ),
          borderRadius: BorderRadius.circular(TapishRadius.md),
          boxShadow: lifted ? context.elevation : null,
        ),
        padding: const EdgeInsetsDirectional.only(
          start: TapishSpace.s3,
          bottom: TapishSpace.s3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: TapishSpace.s3),
                    child: Text(
                      lead.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TapishType.headingSm.copyWith(color: c.ink),
                    ),
                  ),
                ),
                TapishIconButton(
                  icon: TapishIcons.more,
                  label: s.moreFor(lead.title),
                  onPressed: () => _menu(context, ref),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: TapishSpace.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s1,
                children: [
                  Text(who.isEmpty ? s.noClientName : who, style: small),
                  Wrap(
                    spacing: TapishSpace.s3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TabularText(
                        value == null ? s.noValue : f.money(value),
                        style: TapishType.body.copyWith(
                          color: value == null ? c.ink3 : c.ink,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: TapishSpace.s1,
                        children: [
                          TabularText('${deal.score}', style: small),
                          Flexible(child: BandWord(HeatBand.of(deal.score))),
                        ],
                      ),
                    ],
                  ),
                  if (open)
                    Text(
                      step == null
                          ? s.noNextStep
                          : [
                              step.title,
                              // The flag below says how late it is.
                              if (!step.isOverdue(now)) ?due,
                            ].join(' · '),
                      style: small.copyWith(
                        color: step == null ? c.ink3 : null,
                      ),
                    ),
                  if (lead.stage == LeadStage.lost && lead.lostReason != null)
                    Text(lostReasonWords(s, lead.lostReason!), style: small),
                  Wrap(
                    spacing: TapishSpace.s2,
                    runSpacing: TapishSpace.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        s.daysInStage(deal.daysInStage(now)),
                        style: TapishType.caption.copyWith(color: c.ink3),
                      ),
                      if (step != null && step.isOverdue(now))
                        OverdueFlag(overdueWords(s, step, now)),
                      if (quiet != null)
                        ReasonTag(s.quietFor(quiet), sign: ReasonSign.minus),
                      if (deal.isSnoozed(now))
                        Text(
                          s.snoozedUntil(
                            momentWords(
                              s,
                              f,
                              lead.snoozedUntil!.toLocal(),
                              now,
                            ),
                          ),
                          style: TapishType.caption.copyWith(color: c.ink2),
                        ),
                      if (lead.marketplace case final name?)
                        Text(
                          s.onMarketplace(name),
                          style: TapishType.caption.copyWith(color: c.ink2),
                        ),
                      if (lead.waiting) const WaitingTag(),
                    ],
                  ),
                  if (step != null)
                    TapishButton(
                      label: s.markDone,
                      icon: TapishIcons.check,
                      kind: ButtonKind.secondary,
                      onPressed: () => finishTask(context, ref, step),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
