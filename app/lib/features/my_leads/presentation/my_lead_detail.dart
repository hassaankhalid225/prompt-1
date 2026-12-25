import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/lead_notes.dart';
import 'package:tapish/features/sync/presentation/conflicts.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// "Waiting to sync", on a record that has not been sent.
class WaitingTag extends StatelessWidget {
  const WaitingTag({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: TapishSpace.s1,
      children: [
        TapishIcon(
          TapishIcons.hourglass,
          size: TapishSize.iconSm,
          color: c.ink3,
        ),
        Flexible(
          child: Text(
            Strings.of(context).waitsToSync,
            style: TapishType.caption.copyWith(color: c.ink2),
          ),
        ),
      ],
    );
  }
}

/// One lead of the signed-in person. Its score and next step join in Phase 3.
class MyLeadDetail extends ConsumerWidget {
  const MyLeadDetail({required this.lead, super.key, this.onBack});

  final MyLead lead;
  final VoidCallback? onBack;

  /// The stages that need nothing more than a tap. Won and Lost ask questions
  /// that come with the pipeline.
  static const List<LeadStage> _open = [
    LeadStage.fresh,
    LeadStage.contacted,
    LeadStage.proposalSent,
    LeadStage.negotiating,
  ];

  Future<void> _setStage(BuildContext context, LeadChanges changes) async {
    final s = Strings.of(context);
    final stage = await showTapishDialog<LeadStage>(
      context,
      (context) => TapishDialog(
        title: s.setStage,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Column(
          children: [
            for (final stage in _open)
              MenuRow(
                label: stage.word(s),
                icon: stage == lead.stage ? TapishIcons.check : stage.glyph,
                onPressed: () => Navigator.pop(context, stage),
              ),
          ],
        ),
      ),
    );
    if (stage == null || stage == lead.stage) return;
    await changes.setStage(lead.id, stage);
    if (!context.mounted) return;
    showTapishSnack(
      context,
      s.movedTo(stage.word(s)),
      action: s.undo,
      onAction: () => changes.setStage(lead.id, lead.stage),
    );
  }

  Future<void> _delete(BuildContext context, LeadChanges changes) async {
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    await changes.remove(lead.id);
    if (!context.mounted) return;
    showTapishSnack(
      context,
      s.leadDeleted,
      action: s.undo,
      onAction: () async {
        await changes.bringBack(lead.id);
        router.go(Routes.myLead(lead.id));
      },
    );
    router.go(Routes.myLeads);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = Strings.of(context);
    final f = Formats.of(context);
    final changes = ref.watch(leadChangesProvider);
    final age = f.age(s, DateTime.now().difference(lead.addedAt));
    final details = [
      if (lead.deadline case final day?) (s.deadline, f.day(day)),
      if (lead.company case final company?) (s.company, company),
      if (lead.email case final email?) (s.email, email),
      if (lead.phone case final phone?) (s.phone, phone),
      if (lead.link case final link?) (s.linkField, link),
    ];
    return ColoredBox(
      color: c.bg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s1),
            child: Row(
              children: [
                if (onBack != null)
                  TapishIconButton(
                    icon: TapishIcons.chevronStart,
                    label: s.backToLeads,
                    onPressed: onBack,
                  ),
                const Spacer(),
                TapishIconButton(
                  icon: TapishIcons.edit,
                  label: s.editLead,
                  onPressed: () => context.go(Routes.editLead(lead.id)),
                ),
                TapishIconButton(
                  icon: TapishIcons.trash,
                  label: s.deleteLead,
                  onPressed: changes == null
                      ? null
                      : () => _delete(context, changes),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                TapishSpace.s4,
                TapishSpace.s2,
                TapishSpace.s4,
                MediaQuery.paddingOf(context).bottom + TapishSpace.s8,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: TapishLayout.readingWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        [?lead.clientName, age].join(' · '),
                        style: TapishType.bodySm.copyWith(color: c.ink2),
                      ),
                      Semantics(
                        header: true,
                        child: Text(
                          lead.title,
                          style: TapishType.title.copyWith(color: c.ink),
                        ),
                      ),
                      TabularText(
                        lead.value == null
                            ? s.valueUnknown
                            : f.money(lead.value!),
                        style: TapishType.headingSm.copyWith(
                          color: lead.value == null ? c.ink3 : c.ink,
                        ),
                      ),
                      if (lead.waiting) ...[
                        const SizedBox(height: TapishSpace.s1),
                        const WaitingTag(),
                      ],
                      const SizedBox(height: TapishSpace.s5),
                      ConflictBanner(leadId: lead.id),
                      if (lead.marketplace case final name?) ...[
                        TapishBanner(
                          icon: TapishIcons.lock,
                          title: s.marketplaceTitle,
                          text: s.marketplaceText(name),
                        ),
                        const SizedBox(height: TapishSpace.s5),
                      ],
                      StageStepper(lead.stage),
                      const SizedBox(height: TapishSpace.s3),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TapishButton(
                          label: s.setStage,
                          kind: ButtonKind.secondary,
                          onPressed: changes == null
                              ? null
                              : () => _setStage(context, changes),
                        ),
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: TapishSpace.s6),
                        for (final (name, value) in details)
                          _Detail(name: name, value: value),
                      ],
                      if (lead.description case final text?) ...[
                        const SizedBox(height: TapishSpace.s6),
                        Semantics(
                          header: true,
                          child: Overline(s.aboutLead, color: c.ink),
                        ),
                        const SizedBox(height: TapishSpace.s2),
                        SelectableText(
                          text,
                          style: TapishType.bodyLg.copyWith(color: c.ink),
                        ),
                      ],
                      const SizedBox(height: TapishSpace.s8),
                      LeadNotes(leadId: lead.id),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.name, required this.value});

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s1),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.rule)),
      ),
      child: Row(
        spacing: TapishSpace.s3,
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: TapishType.caption.copyWith(color: c.ink2)),
                  Text(value, style: TapishType.body.copyWith(color: c.ink)),
                ],
              ),
            ),
          ),
          TapishIconButton(
            icon: TapishIcons.copy,
            label: s.copyItem(name),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: value));
              if (context.mounted) showTapishSnack(context, s.copied);
            },
          ),
        ],
      ),
    );
  }
}
