import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The third pane, from 1600 wide: what the app did by itself, for the open
/// lead or for the whole workspace.
class SidePane extends ConsumerWidget {
  const SidePane({super.key, this.leadId});

  final String? leadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = Strings.of(context);
    final open = ref.watch(demoSettingsProvider.select((d) => d.sidePaneOpen));
    final settings = ref.read(demoSettingsProvider.notifier);
    final edge = BoxDecoration(
      color: c.bg2,
      border: BorderDirectional(start: BorderSide(color: c.rule)),
    );
    if (!open) {
      return Container(
        decoration: edge,
        padding: const EdgeInsets.all(TapishSpace.s1),
        alignment: Alignment.topCenter,
        width: TapishSize.touch + TapishSpace.s2,
        child: TapishIconButton(
          icon: TapishIcons.chevronStart,
          label: s.openSidePane,
          onPressed: () => settings.showSidePane(open: true),
        ),
      );
    }
    final entries = [
      ...?ref
          .watch(workspaceProvider)
          .value
          ?.activity
          .where((a) => leadId == null || a.leadId == leadId),
    ];
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            settings.showSidePane(open: false),
      },
      child: Container(
        width: TapishLayout.thirdPaneWidth,
        decoration: edge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                TapishSpace.s5,
                TapishSpace.s4,
                TapishSpace.s2,
                TapishSpace.s2,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        s.activity,
                        style: TapishType.titleSm.copyWith(color: c.ink),
                      ),
                    ),
                  ),
                  TapishIconButton(
                    icon: TapishIcons.close,
                    label: s.closeSidePane,
                    onPressed: () => settings.showSidePane(open: false),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s5),
                children: [
                  Text(
                    '${s.doneForYou} · ${s.sample}',
                    style: TapishType.caption.copyWith(color: c.ink3),
                  ),
                  for (final a in entries)
                    DoneRow(
                      what: a.what,
                      why: '${a.why} · ${Formats.of(context).age(s, a.age)}',
                    ),
                  if (entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: TapishSpace.s3),
                      child: Text(
                        s.noActivity,
                        style: TapishType.body.copyWith(color: c.ink2),
                      ),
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
