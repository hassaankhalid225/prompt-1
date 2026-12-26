import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/studio/data/studio.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final aiServerProvider = Provider<AiServer?>((ref) => null);

/// The use of this month. Asked again after each request.
final FutureProvider<AiState?> aiStateProvider =
    FutureProvider.autoDispose<AiState?>((ref) async {
      final server = ref.watch(aiServerProvider);
      final workspace = ref.watch(
        myWorkspaceProvider.select((w) => w.value?.id),
      );
      final online = ref.watch(onlineProvider).value ?? true;
      if (server == null || workspace == null || !online) return null;
      return await server.state(workspace);
    });

/// The draft of a lead, inside a list so that "none" is not "not yet".
final StreamProviderFamily<List<Draft>, String> _draftProvider = StreamProvider
    .autoDispose
    .family<List<Draft>, String>((ref, leadId) {
      final device = ref.watch(deviceProvider);
      if (device == null) return const Stream.empty();
      return device.store
          .watch(device.workspaceId, SyncTable.drafts)
          .map(
            (all) => [
              for (final record in all)
                if (record.id == leadId) Draft.of(record),
            ],
          );
    });

final StreamProviderFamily<List<DraftVersion>, String> _versionsProvider =
    StreamProvider.autoDispose.family<List<DraftVersion>, String>((
      ref,
      leadId,
    ) {
      final device = ref.watch(deviceProvider);
      if (device == null) return const Stream.empty();
      return device.store
          .watch(device.workspaceId, SyncTable.draftVersions)
          .map(
            (all) => sortVersions([
              for (final record in all)
                if (record.fields['draft_id'] == leadId)
                  DraftVersion.of(record),
            ]),
          );
    });

/// Newest first. One that waits to be sent has no number yet and is the
/// newest.
List<DraftVersion> sortVersions(List<DraftVersion> versions) =>
    versions..sort((a, b) {
      final (x, y) = (a.number ?? 1 << 40, b.number ?? 1 << 40);
      return x != y ? y - x : b.madeAt.compareTo(a.madeAt);
    });

/// Reply templates and snippets, by name.
final StreamProvider<List<ReusableText>> textsProvider =
    StreamProvider.autoDispose<List<ReusableText>>((ref) {
      final device = ref.watch(deviceProvider);
      if (device == null) return const Stream.empty();
      return device.store
          .watch(device.workspaceId, SyncTable.templates)
          .map((all) => sortTexts(all.map(ReusableText.of).toList()));
    });

/// The reply templates by length, then everything by name.
List<ReusableText> sortTexts(List<ReusableText> texts) => texts
  ..sort((a, b) {
    if (a.isSnippet != b.isSnippet) return a.isSnippet ? 1 : -1;
    final length = a.isSnippet ? 0 : a.length.index - b.length.index;
    return length != 0
        ? length
        : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });

/// What a text says about its writer.
final Provider<({String name, String business})> studioNamesProvider =
    Provider.autoDispose<({String name, String business})>((ref) {
      final workspace = ref.watch(myWorkspaceProvider).value;
      return (
        name: workspace?.accountName ?? '',
        business: workspace?.name ?? '',
      );
    });

/// Null while it loads or when the lead is not there.
final ProviderFamily<StudioData?, String> studioProvider = Provider.autoDispose
    .family<StudioData?, String>((ref, id) {
      final lead = ref
          .watch(myLeadsProvider)
          .value
          ?.where((l) => l.id == id)
          .firstOrNull;
      final workspace = ref.watch(myWorkspaceProvider).value;
      final drafts = ref.watch(_draftProvider(id)).value;
      if (lead == null || workspace == null || drafts == null) return null;
      final words = lead.captured ?? lead.description ?? '';
      final found =
          lead.noAi == null &&
          SimpleReader.asksForNoAi(
            '${lead.title}\n${lead.captured ?? ''}\n${lead.description ?? ''}',
          );
      final score =
          ref.watch(scoresProvider.select((all) => all[id])) ??
          ref.watch(scoreBasisProvider).score(lead);
      final formats = ref.watch(myFormatsProvider);
      return StudioData(
        lead: StudioLead(
          id: id,
          title: lead.title,
          words: words,
          score: score.score,
          stage: lead.stage,
          clientName: lead.clientName,
          company: lead.company,
          marketplace: lead.marketplace,
          link: lead.link,
          skills: lead.skills,
          budget: lead.budget,
          deadline: lead.deadline,
          noAi: lead.noAi ?? found,
          noAiFound: found,
          aiMayRead: lead.aiMayRead,
          version: lead.wordsVersion,
        ),
        draft: drafts.firstOrNull,
        versions: ref.watch(_versionsProvider(id)).value ?? const [],
        texts: [
          for (final text
              in ref.watch(textsProvider).value ?? const <ReusableText>[])
            if (!text.isEmail) text,
        ],
        facts: workspace.facts,
        fields: {
          'my.name': workspace.accountName,
          'my.business_name': workspace.name,
          'client.name': lead.clientName,
          'client.first_name': lead.clientName?.split(' ').first,
          'client.company': lead.company,
          'lead.title': lead.title,
          'today': formats.day(DateTime.now()),
        },
        demo: ref.watch(demoProvider),
        hasSample: workspace.sample != null,
        online: ref.watch(onlineProvider).value ?? true,
        ai: ref.watch(aiStateProvider).value,
        aiAllowed: workspace.aiHelp,
        accountId: ref.watch(accountProvider)?.id,
      );
    });

/// Null until the workspace is open.
final ProviderFamily<StudioActions?, String> studioActionsProvider = Provider
    .autoDispose
    .family<StudioActions?, String>((ref, id) {
      final device = ref.watch(deviceProvider);
      final server = ref.watch(aiServerProvider);
      final rows = ref.watch(rowServerProvider);
      if (device == null || server == null || rows == null) return null;
      return _MyStudioActions(
        id,
        device,
        server,
        rows,
        ref.watch(myWorkspaceProvider.notifier),
      );
    });

class _MyStudioActions implements StudioActions {
  const _MyStudioActions(
    this._id,
    this._device,
    this._server,
    this._rows,
    this._workspace,
  );

  final String _id;
  final Device _device;
  final AiServer _server;
  final RowServer _rows;
  final MyWorkspaceNotifier _workspace;

  @override
  Future<void> save(Map<String, Object?> fields) => _device.change(
    (store) =>
        store.putRecord(_device.workspaceId, SyncTable.drafts, _id, fields),
  );

  @override
  Future<void> addVersion(
    Made made,
    List<DraftParagraph> paragraphs,
    Brief brief, {
    int? fromNumber,
  }) => _device.change(
    (store) =>
        store.insertRecord(_device.workspaceId, SyncTable.draftVersions, {
          'draft_id': _id,
          'made': made.name,
          'paragraphs': [for (final p in paragraphs) p.toJson()],
          'brief': brief.json,
          'from_number': ?fromNumber,
          'made_at': DateTime.now().toUtc().toIso8601String(),
        }),
  );

  @override
  Future<void> pin(String versionId, {required bool on}) => _device.change(
    (store) =>
        store.updateRecord(SyncTable.draftVersions, versionId, {'pinned': on}),
  );

  Future<void> _lead(Map<String, Object?> fields) => _device.change(
    (store) => store.updateRecord(SyncTable.leads, _id, fields),
  );

  @override
  Future<void> setNoAi({required bool on}) => _lead({'no_ai': on});

  @override
  Future<void> setSubmitted({
    required LeadStage stage,
    required bool on,
  }) async {
    await save({
      'submitted_at': on ? DateTime.now().toUtc().toIso8601String() : null,
    });
    await _lead({
      'stage': stage.name,
      'stage_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// The server works with the draft and the lead that it has, so what was
  /// typed here goes first.
  Future<void> _send() async {
    for (var i = 0; i < 2; i++) {
      await _device.engine.sync();
      final waits =
          await _device.store.isWaiting(SyncTable.drafts, _id) ||
          await _device.store.isWaiting(SyncTable.leads, _id);
      if (!waits) return;
    }
    throw const NoConnection();
  }

  Stream<AiEvent> _run(Stream<AiEvent> Function() call) async* {
    await _send();
    await for (final event in call()) {
      if (event is AiDone) await _device.engine.sync();
      yield event;
    }
  }

  @override
  Stream<AiEvent> write(Brief brief) => _run(() => _server.draft(_id, brief));

  @override
  Stream<AiEvent> change(AiChange change, {bool useDraft = false}) =>
      _run(() => _server.change(_id, change, useDraft: useDraft));

  @override
  Future<void> stop() => _server.stop(_id);

  @override
  Future<AiEvent> check() async {
    await _send();
    final answer = await _server.check(_id);
    if (answer is AiDone) await _device.engine.sync();
    return answer;
  }

  @override
  Future<String> addFact(FactKind kind, Map<String, Object?> fields) =>
      _workspace.addFact(kind, fields);

  @override
  Future<void> report({
    required String reason,
    required String note,
    int? version,
    Map<String, Object?>? texts,
  }) => _rows.insert('draft_reports', {
    'workspace_id': _device.workspaceId,
    'draft_id': _id,
    'version_number': version,
    'reason': reason,
    'note': note,
    'texts': texts,
  });
}

/// Changes to reply templates and snippets. They work without a connection,
/// like leads.
class TextChanges {
  const TextChanges(this._device, this._server);

  final Device _device;
  final AiServer _server;

  Future<String> add(Map<String, Object?> fields) => _device.change(
    (store) => store.insertRecord(_device.workspaceId, SyncTable.templates, {
      'shared': true,
      ...fields,
    }),
  );

  Future<void> edit(String id, Map<String, Object?> fields) => _device.change(
    (store) => store.updateRecord(SyncTable.templates, id, fields),
  );

  Future<void> remove(String id) =>
      _device.change((store) => store.deleteRecord(SyncTable.templates, id));

  Future<void> bringBack(String id) => edit(id, {'deleted_at': null});

  /// Needs a connection.
  Future<void> restoreStarters() async {
    await _device.engine.sync();
    await _server.restoreStarters(_device.workspaceId);
    await _device.engine.sync();
  }
}

final Provider<TextChanges?> textChangesProvider =
    Provider.autoDispose<TextChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      final server = ref.watch(aiServerProvider);
      return device == null || server == null
          ? null
          : TextChanges(device, server);
    });
