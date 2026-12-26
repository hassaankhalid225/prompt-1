import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/boards/data/my_boards.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// CAP-07: the ways in which leads come by themselves.
class WaysScreen extends ConsumerWidget {
  const WaysScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? true;
    return WayPage(
      title: s.waysTitle,
      text: s.waysText,
      backTo: Routes.settings,
      builder: (ways) {
        Widget row(
          String label,
          TapishIconData icon,
          String path,
          String detail,
        ) => MenuRow(
          label: label,
          icon: icon,
          detail: detail,
          onPressed: () => context.go(path),
        );
        final live = ways.forms.where((f) => f.state == FormStatus.live).length;
        return [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapishSpace.s1,
            children: [
              row(
                s.waysForms,
                TapishIcons.form,
                Routes.leadForms,
                live == 0 ? s.waysFormsLine : s.formsLive(live),
              ),
              row(
                s.waysMail,
                TapishIcons.mail,
                Routes.mailIn,
                ways.mail.address ?? s.waysMailLine,
              ),
              if (manages)
                row(
                  s.waysHook,
                  TapishIcons.link,
                  Routes.leadHooks,
                  ways.hooks.isEmpty
                      ? s.waysHookLine
                      : s.hookCount(ways.hooks.length),
                ),
              row(
                s.waysImport,
                TapishIcons.download,
                Routes.importLeads,
                s.waysImportLine,
              ),
              if (ref.watch(boardsProvider).value?.boards.isNotEmpty ?? false)
                row(s.boards, TapishIcons.search, Routes.boards, s.boardsLine),
              row(
                s.waysHeld,
                TapishIcons.hourglass,
                Routes.heldItems,
                s.heldCount(ways.held.length),
              ),
              row(
                s.waysHandout,
                TapishIcons.clients,
                Routes.handout,
                switch (ways.handout.mode) {
                  HandoutMode.nobody => s.handoutNobody,
                  HandoutMode.one => s.handoutOne,
                  HandoutMode.turns => s.handoutTurns,
                },
              ),
            ],
          ),
          TapishBanner(title: s.waysPromise, icon: TapishIcons.shieldCheck),
        ];
      },
    );
  }
}
