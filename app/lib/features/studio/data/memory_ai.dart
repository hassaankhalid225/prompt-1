import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/starter_texts.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/domain/sample_drafter.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:uuid/uuid.dart';

/// A server without an AI key, in memory: for tests and for a build with
/// sample accounts. It builds drafts from a pattern. In the demo it also has a
/// simple check for numbers and names that the profile lacks.
class MemoryAi implements AiServer {
  MemoryAi(this._backend, this._rows, {this.checks = false});

  final bool checks;

  final MemoryBackend _backend;

  final MemoryRows _rows;

  /// The profile as it is now.
  List<Fact> get _facts => [
    for (final row
        in _rows.tables['profile_facts'] ?? const <Map<String, Object?>>[])
      if (row['deleted_at'] == null)
        Fact(
          row['id']! as String,
          FactKind.values.byName(row['kind']! as String),
          row['fields']! as Map<String, Object?>,
        ),
  ];

  @override
  Future<AiState> state(String workspaceId) async {
    final now = DateTime.now().toUtc();
    return AiState(
      plan: 'pro',
      sample: true,
      resets: DateTime.utc(now.year, now.month + 1),
      limits: const {'readings': 500, 'drafts': 40, 'messages': 80},
      used: const {},
    );
  }

  @override
  Stream<AiEvent> draft(String leadId, Brief brief) async* {
    yield const AiProgress(AiStage.sample);
    final lead = _backend.tables[SyncTable.leads]![leadId]!;
    final draft = sampleDraft(
      title: lead['title']! as String,
      words: '${lead['captured_text'] ?? ''} ${lead['description'] ?? ''}',
      clientName: lead['client_name'] as String?,
      facts: _facts,
      brief: brief,
    );
    final workspace = lead['workspace_id']! as String;
    final paragraphs = [
      for (final (part, text) in draft.paragraphs)
        DraftParagraph(
          id: const Uuid().v4().substring(0, 8),
          part: part,
          text: text,
        ).toJson(),
    ];
    final now = DateTime.now().toUtc().toIso8601String();
    _backend
      ..serverWrites(SyncTable.drafts, leadId, workspace, {
        'lead_id': leadId,
        'paragraphs': paragraphs,
        'made': 'sample',
        'brief': brief.json,
        'brief_used': brief.json,
        'openings': {
          for (final MapEntry(:key, :value) in draft.openings.entries)
            key.name: value,
        },
        'claims': const <Object?>[],
        'checked_text': null,
        'decisions': const <String, Object?>{},
      })
      ..serverWrites(SyncTable.draftVersions, const Uuid().v4(), workspace, {
        'draft_id': leadId,
        'number': _backend.nextNumber(leadId),
        'made': 'sample',
        'paragraphs': paragraphs,
        'brief': brief.json,
        'pinned': false,
        'made_at': now,
      });
    if (checks) await check(leadId);
    yield const AiDone();
  }

  static const _notHere = AiRefused('not_available');

  @override
  Stream<AiEvent> change(
    String leadId,
    AiChange change, {
    bool useDraft = false,
  }) => Stream.value(_notHere);

  @override
  Future<void> stop(String leadId) async {}

  @override
  Future<AiEvent> check(String leadId) async {
    final lead = _backend.tables[SyncTable.leads]![leadId];
    final fields = _backend.tables[SyncTable.drafts]![leadId];
    if (!checks || lead == null || fields == null) return _notHere;
    final draft = Draft(fields);
    _backend.serverWrites(
      SyncTable.drafts,
      leadId,
      lead['workspace_id']! as String,
      {
        'claims': simpleClaims(
          draft,
          _facts,
          [
            for (final field in const [
              'title', 'captured_text', 'description', 'client_name', //
            ])
              ?lead[field],
          ].join(' '),
        ),
        'checked_text': draft.text,
      },
    );
    return const AiDone();
  }

  @override
  Future<AiEvent> read(String leadId) async => _notHere;

  @override
  Future<void> restoreStarters(String workspaceId) async {
    final held = _backend.tables[SyncTable.templates]!.values;
    for (final item in starterTexts) {
      if (held.any(
        (t) =>
            t['workspace_id'] == workspaceId &&
            t['starter'] == item.starter &&
            t['deleted_at'] == null &&
            t['version'] == 1,
      )) {
        continue;
      }
      _backend.serverWrites(
        SyncTable.templates,
        const Uuid().v4(),
        workspaceId,
        {...item.toFields(), 'shared': true},
      );
    }
  }
}
