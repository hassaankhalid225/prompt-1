import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// CAP-01: how to add a lead.
Future<void> showAddLead(BuildContext context) async {
  final s = Strings.of(context);
  final router = GoRouter.of(context);
  final path = await showTapishDialog<String>(
    context,
    (context) => TapishDialog(
      title: s.addLeadTitle,
      text: s.addLeadText,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        spacing: TapishSpace.s1,
        children: [
          MenuRow(
            label: s.pasteLead,
            detail: s.pasteLeadHelp,
            icon: TapishIcons.copy,
            onPressed: () => Navigator.pop(context, Routes.pasteLead),
          ),
          MenuRow(
            label: s.typeLead,
            detail: s.typeLeadHelp,
            icon: TapishIcons.edit,
            onPressed: () => Navigator.pop(context, Routes.newLead),
          ),
          MenuRow(
            label: s.waysImport,
            detail: s.waysImportLine,
            icon: TapishIcons.download,
            onPressed: () => Navigator.pop(context, Routes.importLeads),
          ),
          MenuRow(
            label: s.waysMenu,
            detail: s.waysLine,
            icon: TapishIcons.capture,
            onPressed: () => Navigator.pop(context, Routes.capture),
          ),
        ],
      ),
    ),
  );
  if (path != null) router.go(path);
}

/// The version of the notice about marketplaces. A new text gets a new number,
/// and everybody reads it once more.
const _noticeVersion = 1;

/// CAP-05. True when the person has accepted the notice, now or before.
Future<bool> acceptsNotice(
  BuildContext context,
  WidgetRef ref,
  String site, {
  required bool marketplace,
}) async {
  final account = ref.read(accountProvider)?.id;
  final store = ref.read(preferencesProvider);
  final key = 'notice.$account';
  final onServer = ref.read(myWorkspaceProvider).value?.noticeAccepted ?? 0;
  final change = ref.read(myWorkspaceProvider.notifier);
  // Without a connection the answer stays on the device and is stored on the
  // server the next time it matters.
  Future<void> keep() async {
    await store.setInt(key, _noticeVersion);
    try {
      await change.setPerson({
        'marketplace_notice_at': DateTime.now().toUtc().toIso8601String(),
        'marketplace_notice_version': _noticeVersion,
      });
    } on SyncFailure {
      // Said above.
    }
  }

  if (onServer >= _noticeVersion) return true;
  if ((store.getInt(key) ?? 0) >= _noticeVersion) {
    unawaited(keep());
    return true;
  }
  final s = Strings.of(context);
  final accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: context.colors.scrim,
    builder: (context) => Center(
      child: Material(
        type: MaterialType.transparency,
        child: TapishDialog(
          title: s.noticeTitle(site),
          text: [
            s.noticePrivate(site),
            s.noticeRisk(site),
            if (marketplace) s.noticeKeep(site),
          ].join('\n\n'),
          actions: [
            TapishButton(
              label: s.noticeRefuse,
              kind: ButtonKind.ghost,
              onPressed: () => Navigator.pop(context, false),
            ),
            TapishButton(
              label: s.noticeAccept,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    ),
  );
  if (!(accepted ?? false)) return false;
  unawaited(keep());
  return true;
}

/// CAP-06. True when the lead is new, or the person says that it is.
Future<bool> isNewLead(
  BuildContext context,
  WidgetRef ref,
  LeadIdentity lead,
) async {
  final alike = [
    for (final held in ref.read(myLeadsProvider).value ?? const <MyLead>[])
      if (Duplicates.alike(lead, held.identity)) held,
  ];
  if (alike.isEmpty) return true;
  final router = GoRouter.of(context);
  final basis = ref.read(scoreBasisProvider);
  final answer = await showTapishDialog<Object>(context, (context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    return TapishDialog(
      title: s.haveLeadTitle,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.saveAsNew,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          for (final held in alike.take(3))
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s2,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: TapishSpace.s3,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            held.title,
                            style: TapishType.headingSm.copyWith(color: c.ink),
                          ),
                          Text(
                            [
                              ?held.clientName,
                              s.haveLeadLine(
                                held.stage.word(s),
                                f.age(
                                  s,
                                  DateTime.now().difference(held.addedAt),
                                ),
                              ),
                            ].join(' · '),
                            style: TapishType.bodySm.copyWith(color: c.ink2),
                          ),
                        ],
                      ),
                    ),
                    ScoreMark(basis.score(held).score),
                  ],
                ),
                TapishButton(
                  label: s.openExisting,
                  onPressed: () => Navigator.pop(context, held.id),
                ),
              ],
            ),
        ],
      ),
    );
  });
  if (answer is String) {
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    router.go(Routes.myLead(answer));
  }
  return answer == true;
}
