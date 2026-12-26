import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart'
    show Paper, PaperStatus;
import 'package:tapish/features/sync/presentation/device.dart';

/// Null in a build without a server. Set in main().
final automationServerProvider = Provider<AutomationServer?>((ref) => null);

StreamProvider<List<T>> _all<T>(
  SyncTable table,
  T Function(LocalRecord record) of,
) => StreamProvider.autoDispose<List<T>>((ref) {
  final device = ref.watch(deviceProvider);
  return device == null
      ? const Stream.empty()
      : device.store
            .watch(device.workspaceId, table)
            .map((records) => records.map(of).toList());
});

final StreamProvider<List<Automation>> automationsProvider = _all(
  SyncTable.automations,
  Automation.of,
);
final StreamProvider<List<Approval>> allApprovalsProvider = _all(
  SyncTable.approvals,
  Approval.of,
);
final StreamProvider<List<Done>> doneProvider = _all(
  SyncTable.activity,
  Done.of,
);
final StreamProvider<List<Notice>> noticesProvider = _all(
  SyncTable.notices,
  Notice.of,
);

/// What the app prepared and asks about, besides the emails.
final Provider<List<Approval>> questionsProvider =
    Provider.autoDispose<List<Approval>>(
      (ref) => [
        for (final a
            in ref.watch(allApprovalsProvider).value ?? const <Approval>[])
          if (a.waits) a,
      ],
    );

/// Emails, questions and contracts that wait for a yes.
final Provider<int> waitingForYesProvider = Provider.autoDispose<int>(
  (ref) =>
      ref.watch(approvalsProvider).length +
      ref.watch(questionsProvider).length +
      ref.watch(waitingCardsProvider).length +
      (ref.watch(papersProvider).value ?? const <Paper>[])
          .where((p) => p.status == PaperStatus.signed)
          .length,
);

final Provider<int> unreadNoticesProvider = Provider.autoDispose<int>(
  (ref) => (ref.watch(noticesProvider).value ?? const <Notice>[])
      .where((n) => !n.read)
      .length,
);

class AutomationChanges {
  AutomationChanges(this._device, this._server);

  final Device _device;
  final AutomationServer _server;

  Future<String> add(Json fields) => _device.change(
    (store) =>
        store.insertRecord(_device.workspaceId, SyncTable.automations, fields),
  );
  Future<void> edit(String id, Json fields) => _device.change(
    (store) => store.updateRecord(SyncTable.automations, id, fields),
  );
  Future<void> remove(String id) =>
      _device.change((store) => store.deleteRecord(SyncTable.automations, id));

  Future<void> decide(String approvalId, String state) => _device.change(
    (store) =>
        store.updateRecord(SyncTable.approvals, approvalId, {'state': state}),
  );

  Future<void> markRead(Iterable<Notice> notices) => _device.change((
    store,
  ) async {
    final now = DateTime.now().toUtc().toIso8601String();
    for (final notice in notices) {
      if (notice.read) continue;
      await store.updateRecord(SyncTable.notices, notice.id, {'read_at': now});
    }
  });

  Future<bool> undo(String doneId) async {
    try {
      return await _server.undo(doneId);
    } finally {
      await _device.engine.sync();
    }
  }
}

/// Null until the workspace is open.
final Provider<AutomationChanges?> automationChangesProvider =
    Provider.autoDispose<AutomationChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      final server = ref.watch(automationServerProvider);
      return device == null || server == null
          ? null
          : AutomationChanges(device, server);
    });

/// Tells the server the scores of open leads, so that automations can start
/// from them. Watched by the shell. A score that could not be told is told
/// after the next change or start.
final Provider<void> scoreReporterProvider = Provider.autoDispose<void>((ref) {
  final device = ref.watch(deviceProvider);
  final server = ref.watch(automationServerProvider);
  final online = ref.watch(onlineProvider).value ?? true;
  if (device == null || server == null || !online) return;
  final told = <String, int>{};
  Timer? later;
  Future<void> tell() async {
    final news = [
      for (final deal in ref.read(dealsProvider))
        if ((deal.lead.isNew || deal.lead.stage.isOpen) &&
            !deal.lead.waiting &&
            deal.score != deal.lead.notedScore &&
            deal.score != told[deal.lead.id])
          deal,
    ].take(500).toList();
    if (news.isEmpty) return;
    for (final deal in news) {
      told[deal.lead.id] = deal.score;
    }
    try {
      await server.noteScores(device.workspaceId, [
        for (final deal in news)
          {
            'id': deal.lead.id,
            'score': deal.score,
            'band': HeatBand.of(deal.score).name,
          },
      ]);
      await device.engine.sync();
    } on SyncFailure {
      // Someone who may only read has nothing to tell.
    }
  }

  ref
    ..onDispose(() => later?.cancel())
    ..listen(dealsProvider, fireImmediately: true, (_, _) {
      later?.cancel();
      later = Timer(const Duration(seconds: 2), () => unawaited(tell()));
    });
});
