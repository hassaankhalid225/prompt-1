import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/presentation/with_workspace.dart';
import 'package:tapish/features/leads/domain/lead.dart';
import 'package:tapish/features/leads/presentation/lead_row.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String greeting(Strings s, String name, int hour) => switch (hour) {
  >= 5 && < 12 => s.greetingMorning(name),
  >= 12 && < 17 => s.greetingAfternoon(name),
  _ => s.greetingEvening(name),
};

/// What needs the person now, and what the app did by itself.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final settings = ref.watch(demoSettingsProvider);
    return WithWorkspace(
      builder: (context, workspace) {
        final hot = [
          for (final l in filterLeads(workspace.leads))
            if (l.band == HeatBand.hot && l.stage == LeadStage.fresh) l,
        ];
        final due = [
          for (final l in filterLeads(workspace.leads))
            if (l.due != null) l,
        ];
        final done = [
          for (final a in workspace.activity)
            if (a.age.inDays < 1) a,
        ];
        Widget row(Lead l) => LeadRow(
          lead: l,
          note: l.due,
          showReasons: l.due == null,
          onPressed: () => context.go(Routes.lead(l.id)),
        );
        final groups = [
          _Group(title: s.hotLeads, count: hot.length, rows: [...hot.map(row)]),
          _Group(
            title: s.followUpsDue,
            count: due.length,
            rows: [...due.map(row)],
          ),
        ];
        final doneGroup = _Group(
          title: s.doneForYou,
          count: done.length,
          note: s.sample,
          padded: true,
          rows: [
            for (final a in done)
              DoneRow(
                what: a.what,
                why: '${a.why} · ${Formats.of(context).age(s, a.age)}',
              ),
          ],
        );
        return LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 760;
            return ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s6,
              ),
              children: [
                ScreenHeader(
                  title: greeting(s, workspace.firstName, DateTime.now().hour),
                  subtitle: s.needsYou(hot.length + due.length),
                ),
                if (!settings.introSeen)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TapishSpace.s4,
                    ),
                    child: TapishBanner(
                      title: s.demoIntroTitle,
                      text: s.demoIntro,
                      action: TapishButton(
                        label: s.gotIt,
                        kind: ButtonKind.secondary,
                        onPressed: ref
                            .read(demoSettingsProvider.notifier)
                            .closeIntro,
                      ),
                    ),
                  ),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: Column(children: groups)),
                      Expanded(flex: 2, child: doneGroup),
                    ],
                  )
                else ...[
                  ...groups,
                  doneGroup,
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.count,
    required this.rows,
    this.note,
    this.padded = false,
  });

  final String title;
  final int count;
  final String? note;
  final bool padded;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    // A group with nothing in it is not shown.
    if (rows.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    const inset = EdgeInsets.symmetric(horizontal: TapishSpace.s4);
    return Padding(
      padding: const EdgeInsets.only(top: TapishSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: inset,
            child: Semantics(
              header: true,
              child: Row(
                spacing: TapishSpace.s2,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: TapishType.heading.copyWith(color: c.ink),
                    ),
                  ),
                  CountBadge(count),
                  if (note != null)
                    Text(
                      note!,
                      style: TapishType.caption.copyWith(color: c.ink3),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: TapishSpace.s2),
          Container(
            height: TapishStroke.emphasis,
            margin: inset,
            color: c.ruleInk,
          ),
          if (padded)
            Padding(
              padding: inset,
              child: Column(children: rows),
            )
          else
            ...rows,
        ],
      ),
    );
  }
}
