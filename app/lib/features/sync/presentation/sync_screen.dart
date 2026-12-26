import 'dart:convert';

import 'package:flutter/foundation.dart';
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
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/data/sync_engine.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/sync/presentation/conflicts.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/sync/presentation/sync_mark.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SYNC-02: what waits to be sent, and what the server refused.
class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final device = ref.watch(deviceProvider);
    final status = ref.watch(syncStatusProvider);
    final changes = ref.watch(waitingChangesProvider).value ?? const [];
    final online = ref.watch(onlineProvider).value ?? true;
    final problems = changes.where((w) => isProblem(w.entry)).length;
    final last = status.lastSyncedAt;
    final busy = status.phase == SyncPhase.syncing;
    final summary = switch (status.phase) {
      SyncPhase.signInNeeded => s.syncSignIn,
      SyncPhase.accessEnded => s.syncAccessEnded,
      _ when problems > 0 => s.changesNeedYou(problems),
      _ when changes.isNotEmpty && !online => s.changesWaitOffline(
        changes.length,
      ),
      _ when changes.isNotEmpty => s.changesWait(changes.length),
      SyncPhase.trouble => s.syncFailed,
      _ when !online => s.offlineNow,
      SyncPhase.offline => s.noServer,
      _ when last == null => s.syncing,
      _ => s.everythingSynced(
        Formats.of(context).age(s, DateTime.now().difference(last)),
      ),
    };
    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
      ),
      children: [
        ScreenHeader(
          title: s.sync,
          backLabel: s.backToSettings,
          onBack: () => context.go(Routes.settings),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      summary,
                      style: TapishType.bodyLg.copyWith(color: c.ink),
                    ),
                  ),
                  const SizedBox(height: TapishSpace.s4),
                  if (status.phase == SyncPhase.signInNeeded) ...[
                    // Ends the old sign-in and leaves everything here.
                    TapishButton(
                      label: s.signInAgain,
                      onPressed: () => ref.read(authServiceProvider)?.signOut(),
                    ),
                    const SizedBox(height: TapishSpace.s2),
                  ],
                  TapishButton(
                    label: s.syncNow,
                    icon: TapishIcons.sync,
                    kind: ButtonKind.secondary,
                    loading: busy,
                    loadingLabel: s.syncing,
                    onPressed: device != null && online
                        ? device.engine.sync
                        : null,
                  ),
                  const SizedBox(height: TapishSpace.s8),
                  Semantics(
                    header: true,
                    child: Overline(s.unsyncedChanges, color: c.ink),
                  ),
                  const SizedBox(height: TapishSpace.s2),
                  if (changes.isEmpty)
                    Text(
                      s.nothingWaits,
                      style: TapishType.body.copyWith(color: c.ink2),
                    )
                  else
                    for (final change in changes)
                      _ChangeRow(change, device: device!),
                  const RecentConflicts(),
                  if (kIsWeb) ...[
                    const SizedBox(height: TapishSpace.s8),
                    Text(
                      s.browserMayClear,
                      style: TapishType.caption.copyWith(color: c.ink3),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// What a change is, in words.
String changeWords(Strings s, WaitingChange change) {
  final WaitingChange(:entry, :title) = change;
  final fields = jsonDecode(entry.fields) as Map<String, Object?>;
  final isNew = entry.change == ChangeKind.insert;
  final deletes = fields['deleted_at'] != null;
  return switch (entry.kind) {
    SyncTable.leads when isNew => s.changeNewLead(title),
    SyncTable.leads when deletes => s.changeLeadDeleted(title),
    SyncTable.leads when fields.length == 1 && fields['stage'] != null =>
      s.changeStage(
        title,
        LeadStage.values.byName(fields['stage']! as String).word(s),
      ),
    SyncTable.leads => s.changeLead(title),
    SyncTable.notes when deletes => s.changeNoteDeleted(title),
    SyncTable.notes => s.changeNote(title),
    SyncTable.tasks => s.changeTask(title),
    SyncTable.clients => s.changeClient(title),
    SyncTable.contacts => s.changePerson(title),
    SyncTable.messages => s.changeMessage(title),
    SyncTable.suppressions => s.changeBlocked,
    SyncTable.sequences => s.changeSequence,
    SyncTable.automations => s.changeAutomation,
    SyncTable.approvals => s.changeApproval,
    SyncTable.notices => s.changeNotice,
    SyncTable.busyTimes => s.changeBusy,
    // Written by the server only.
    SyncTable.enrolments ||
    SyncTable.activity ||
    SyncTable.bookings ||
    SyncTable.paperEvents => '',
    SyncTable.papers => s.changePaper(title),
    SyncTable.projects => s.changeProject(title),
    SyncTable.schedules => s.changeSchedule(title),
    SyncTable.payments => s.changePayment,
    SyncTable.timeEntries => s.changeTime,
    SyncTable.costs => s.changeCost,
    SyncTable.chats ||
    SyncTable.chatMessages ||
    SyncTable.chatCards => s.changeChat,
    SyncTable.drafts || SyncTable.draftVersions => s.changeDraft(title),
    SyncTable.templates when isNew => s.changeNewText(title),
    SyncTable.templates when deletes => s.changeTextDeleted(title),
    SyncTable.templates => s.changeText(title),
    // Closing a notice is not in the list.
    SyncTable.conflicts => '',
  };
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow(this.change, {required this.device});

  final WaitingChange change;
  final Device device;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final entry = change.entry;
    final fields = jsonDecode(entry.fields) as Map<String, Object?>;
    final text = [
      for (final name in ['title', 'body', 'description'])
        if (fields[name] case final String text when text.isNotEmpty) text,
    ].join('\n\n');
    final problem = isProblem(entry);
    final state = switch (entry.refusal) {
      RefusalReason.noPermission => s.refusedPermission,
      RefusalReason.recordDeleted => s.refusedDeleted,
      RefusalReason.valueNotAllowed => s.refusedValue,
      null when problem => s.triedOften,
      null when entry.sent => s.sending,
      null => s.waiting,
    };
    // A record that was refused or deleted cannot be opened.
    final gone =
        entry.refusal == RefusalReason.recordDeleted ||
        fields['deleted_at'] != null ||
        (entry.refusal != null && entry.change == ChangeKind.insert);
    final lead = entry.kind == SyncTable.leads
        ? entry.recordId
        : fields['lead_id'] as String?;
    final age = Formats.of(context)
        .age(s, DateTime.now().difference(entry.madeAt));
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: TapishSpace.s1,
        children: [
          Text(
            changeWords(s, change),
            style: TapishType.body.copyWith(color: c.ink).weight(600),
          ),
          Text(
            '$age · $state',
            style: TapishType.bodySm.copyWith(
              color: problem ? c.crimson : c.ink2,
            ),
          ),
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              if (lead != null && !gone)
                TapishButton(
                  label: s.open,
                  kind: ButtonKind.secondary,
                  onPressed: () => context.go(Routes.myLead(lead)),
                ),
              if (entry.refusal != null)
                TapishButton(
                  label: s.tryAgain,
                  kind: ButtonKind.secondary,
                  onPressed: () =>
                      device.change((store) => store.tryAgain(entry.seq)),
                ),
              if (problem && text.isNotEmpty)
                TapishButton(
                  label: s.copyText,
                  kind: ButtonKind.secondary,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: text));
                    if (context.mounted) showTapishSnack(context, s.copied);
                  },
                ),
              // A change on its way may be on the server already.
              if (!entry.sent || problem)
                TapishButton(
                  label: s.discard,
                  kind: ButtonKind.ghost,
                  onPressed: () => _discard(context, s),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _discard(BuildContext context, Strings s) async {
    final dropped = await device.store.discard(change.entry.seq);
    if (!context.mounted || dropped.isEmpty) return;
    showTapishSnack(
      context,
      dropped.length == 1
          ? s.changeDiscarded
          : s.leadDiscarded(dropped.length - 1),
      action: s.undo,
      onAction: () => device.change((store) => store.putBack(dropped)),
    );
  }
}
