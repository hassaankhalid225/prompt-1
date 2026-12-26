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
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PIPE-07: what the open leads are worth. The only estimate in it is the
/// chance a person has set for a stage.
class ForecastScreen extends ConsumerWidget {
  const ForecastScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final loaded = ref.watch(myLeadsProvider);
    final leads = loaded.value ?? const <MyLead>[];
    final chances =
        ref.watch(myWorkspaceProvider).value?.stageChances ?? const {};
    final stages = LeadStage.values.where((stage) => stage.isOpen);
    List<MyLead> at(LeadStage stage) =>
        leads.where((l) => l.stage == stage).toList();
    final open = leads.where((l) => l.stage.isOpen);
    final small = TapishType.bodySm.copyWith(color: c.ink2);

    Widget amounts(List<Money> sums, {String? weighted}) => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final sum in sums)
          TabularText(
            f.money(sum),
            style: TapishType.headingSm.copyWith(color: c.ink),
          ),
        if (sums.isEmpty)
          Text(s.noValue, style: TapishType.body.copyWith(color: c.ink3)),
        if (weighted != null)
          Text(weighted, textAlign: TextAlign.end, style: small),
      ],
    );
    Widget row(
      Widget name,
      Widget amounts, {
      String? note,
      bool strong = false,
    }) => Container(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: strong ? c.ruleInk : c.rule,
            width: strong ? TapishStroke.emphasis : TapishStroke.hairline,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: TapishSpace.s4,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name,
                if (note != null) Text(note, style: small),
              ],
            ),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: amounts,
            ),
          ),
        ],
      ),
    );
    Text title(String text) =>
        Text(text, style: TapishType.headingSm.copyWith(color: c.ink));

    final weightedAll = <Money?>[];
    final rows = <Widget>[];
    for (final stage in stages) {
      final here = at(stage);
      final sums = totals(here.map((l) => l.value));
      final chance = chances[stage.name];
      final weights = [
        if (chance != null)
          for (final sum in sums) weighted(sum, chance),
      ];
      weightedAll.addAll(weights);
      final without = here.where((l) => l.value == null).length;
      rows.add(
        row(
          title(stage.word(s)),
          amounts(
            sums,
            weighted: chances.isEmpty || sums.isEmpty
                ? null
                : chance == null
                ? s.noChance
                : s.weightedIs(weights.map(f.money).join(' · ')),
          ),
          note: [
            s.leadCount(here.length),
            if (without > 0) s.withoutValue(without),
          ].join(' · '),
        ),
      );
    }
    final allWeights = totals(weightedAll);
    final last = DateTime(now.year, now.month - 1);
    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s8,
      ),
      children: [
        ScreenHeader(
          title: s.forecast,
          backLabel: s.backToPipeline,
          onBack: () => context.go(Routes.pipeline),
        ),
        Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: TapishLayout.readingWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!loaded.hasValue)
                    ListSkeleton(label: s.startLoading)
                  else if (!open.any((l) => l.value != null))
                    StateMessage(
                      icon: TapishIcons.analytics,
                      title: s.forecastEmpty,
                      text: s.forecastEmptyText,
                    )
                  else ...[
                    ...rows,
                    row(
                      title(s.totalOpen),
                      amounts(
                        totals(open.map((l) => l.value)),
                        weighted: allWeights.isEmpty
                            ? null
                            : s.weightedIs(allWeights.map(f.money).join(' · ')),
                      ),
                      strong: true,
                    ),
                    if (chances.isNotEmpty) Text(s.weightedNote, style: small),
                  ],
                  const SizedBox(height: TapishSpace.s2),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TapishButton(
                      label: s.setChances,
                      kind: ButtonKind.secondary,
                      onPressed: () => context.go(Routes.pipelineSettings),
                    ),
                  ),
                  const SizedBox(height: TapishSpace.s6),
                  row(title(s.wonThisMonth), amounts(wonIn(leads, now))),
                  row(title(s.wonLastMonth), amounts(wonIn(leads, last))),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
