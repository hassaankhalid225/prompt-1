import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/domain/starter_texts.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/domain/workspace.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/data/studio.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/domain/sample_drafter.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

/// What the visitor of the demo wrote. It is in memory only.
@immutable
class DemoStudioState {
  const DemoStudioState({
    this.drafts = const {},
    this.versions = const {},
    this.noAi = const {},
    this.facts = const [],
  });

  /// By the id of the lead.
  final Map<String, Map<String, Object?>> drafts;
  final Map<String, List<DraftVersion>> versions;
  final Map<String, bool> noAi;

  /// Added to the sample profile.
  final List<Fact> facts;
}

class DemoStudio extends Notifier<DemoStudioState> {
  int _next = 0;

  String newId() => 'demo-${_next++}';

  @override
  DemoStudioState build() => const DemoStudioState();

  void reset() => state = const DemoStudioState();

  Workspace? get _workspace => ref.read(workspaceProvider).value;
  List<Fact> get _facts => [...?_workspace?.facts, ...state.facts];

  void _put({
    Map<String, Map<String, Object?>>? drafts,
    Map<String, List<DraftVersion>>? versions,
    Map<String, bool>? noAi,
    List<Fact>? facts,
  }) {
    // A visit to the studio stores its last words after the screen is gone.
    if (!ref.mounted) return;
    state = DemoStudioState(
      drafts: {...state.drafts, ...?drafts},
      versions: {...state.versions, ...?versions},
      noAi: {...state.noAi, ...?noAi},
      facts: facts ?? state.facts,
    );
  }

  void save(String lead, Map<String, Object?> fields) {
    if (!ref.mounted) return;
    _put(
      drafts: {
        lead: {...?state.drafts[lead], ...fields},
      },
    );
  }

  void addVersion(String lead, Map<String, Object?> fields) {
    if (!ref.mounted) return;
    final held = state.versions[lead] ?? const [];
    _put(
      versions: {
        lead: [
          DraftVersion(newId(), {
            'draft_id': lead,
            'number': held.length + 1,
            'made_at': DateTime.now().toUtc().toIso8601String(),
            ...fields,
          }),
          ...held,
        ],
      },
    );
  }

  void pin(String lead, String id, {required bool on}) => _put(
    versions: {
      lead: [
        for (final v in state.versions[lead] ?? const <DraftVersion>[])
          if (v.id == id) DraftVersion(id, {...v.fields, 'pinned': on}) else v,
      ],
    },
  );

  void setNoAi(String lead, {required bool on}) => _put(noAi: {lead: on});

  String addFact(FactKind kind, Map<String, Object?> fields) {
    final id = newId();
    _put(facts: [...state.facts, Fact(id, kind, fields)]);
    return id;
  }

  Stream<AiEvent> write(String leadId, Brief brief) async* {
    final lead = _workspace?.lead(leadId);
    if (lead == null) return;
    yield const AiProgress(AiStage.sample);
    final sample = sampleDraft(
      title: lead.title,
      words: lead.text,
      clientName: lead.contact,
      facts: _facts,
      brief: brief,
    );
    final texts = <String>[];
    for (final (_, text) in sample.paragraphs) {
      texts.add(text);
      yield AiText([...texts]);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    final paragraphs = [
      for (final (part, text) in sample.paragraphs)
        DraftParagraph(id: newId(), part: part, text: text).toJson(),
    ];
    save(leadId, {
      'paragraphs': paragraphs,
      'made': 'sample',
      'brief': brief.json,
      'brief_used': brief.json,
      'openings': {
        for (final MapEntry(:key, :value) in sample.openings.entries)
          key.name: value,
      },
      'decisions': const <String, Object?>{},
      'submitted_at': null,
    });
    addVersion(leadId, {
      'made': 'sample',
      'paragraphs': paragraphs,
      'brief': brief.json,
    });
    check(leadId);
    yield const AiDone();
  }

  /// The simple check of the demo (section 4.8).
  void check(String leadId) {
    final lead = _workspace?.lead(leadId);
    final fields = state.drafts[leadId];
    if (lead == null || fields == null) return;
    final draft = Draft(fields);
    final text = draft.text;
    final low = text.toLowerCase();
    final claims = [
      for (final fact in _facts)
        if (switch (fact.kind) {
              FactKind.skill || FactKind.service => fact.name,
              FactKind.result => fact.told,
              _ => '',
            }
            case final words
            when words.isNotEmpty && low.contains(words.toLowerCase()))
          {
            'id': 'demo ${fact.id}',
            'words': words,
            'kind': fact.kind == FactKind.result ? 'result' : 'skill',
            'state': draft.brief.isTicked(fact) ? 'traced' : 'notTicked',
            'fact': fact.id,
          },
      for (final claim in sampleCheck(
        text,
        _facts,
        '${lead.title} ${lead.text} ${lead.contact ?? ''}',
      ))
        {
          'id': claim.id,
          'words': claim.words,
          'kind': claim.kind.name,
          'state': claim.state.name,
        },
    ];
    save(leadId, {'claims': claims, 'checked_text': text});
  }
}

final demoStudioProvider = NotifierProvider<DemoStudio, DemoStudioState>(
  DemoStudio.new,
);

final List<ReusableText> _demoTexts = sortTexts([
  for (final item in starterTexts) ReusableText(item.starter, item.toFields()),
]);

final ProviderFamily<StudioData?, String> demoStudioDataProvider = Provider
    .autoDispose
    .family<StudioData?, String>((ref, id) {
      final workspace = ref.watch(workspaceProvider).value;
      final lead = workspace?.lead(id);
      if (workspace == null || lead == null) return null;
      final state = ref.watch(demoStudioProvider);
      final fields = state.drafts[id];
      final found = SimpleReader.asksForNoAi('${lead.title}\n${lead.text}');
      final value = lead.value;
      return StudioData(
        lead: StudioLead(
          id: id,
          title: lead.title,
          words: lead.text,
          score: lead.score,
          stage: lead.stage,
          source: lead.origin,
          clientName: lead.contact,
          marketplace: lead.marketplace,
          budget: value == null ? null : Budget(value.minor, value.currency),
          noAi: state.noAi[id] ?? found,
          noAiFound: found && state.noAi[id] == null,
        ),
        draft: fields == null ? null : Draft(fields),
        versions: state.versions[id] ?? const [],
        texts: _demoTexts,
        facts: [...workspace.facts, ...state.facts],
        fields: {
          'my.name': workspace.person,
          'my.business_name': workspace.name,
          'client.name': lead.contact,
          'client.first_name': lead.contact?.split(' ').first,
          'lead.title': lead.title,
          'today': const Formats().day(DateTime.now()),
        },
        demo: true,
      );
    });

class DemoStudioActions implements StudioActions {
  const DemoStudioActions(this._studio, this._lead);

  final DemoStudio _studio;
  final String _lead;

  @override
  Future<void> save(Map<String, Object?> fields) async =>
      _studio.save(_lead, fields);

  @override
  Future<void> addVersion(
    Made made,
    List<DraftParagraph> paragraphs,
    Brief brief, {
    int? fromNumber,
  }) async => _studio.addVersion(_lead, {
    'made': made.name,
    'paragraphs': [for (final p in paragraphs) p.toJson()],
    'brief': brief.json,
    'from_number': fromNumber,
  });

  @override
  Future<void> pin(String versionId, {required bool on}) async =>
      _studio.pin(_lead, versionId, on: on);

  @override
  Future<void> setNoAi({required bool on}) async =>
      _studio.setNoAi(_lead, on: on);

  @override
  Future<void> setSubmitted({
    required LeadStage stage,
    required bool on,
  }) async => _studio.save(_lead, {
    'submitted_at': on ? DateTime.now().toUtc().toIso8601String() : null,
  });

  @override
  Stream<AiEvent> write(Brief brief) => _studio.write(_lead, brief);

  @override
  Stream<AiEvent> change(AiChange change, {bool useDraft = false}) =>
      Stream.value(const AiRefused('not_available'));

  @override
  Future<void> stop() async {}

  @override
  Future<AiEvent> check() async {
    _studio.check(_lead);
    return const AiDone();
  }

  @override
  Future<String> addFact(FactKind kind, Map<String, Object?> fields) async =>
      _studio.addFact(kind, fields);

  /// The demo sends nothing, so its menu has no report.
  @override
  Future<void> report({
    required String reason,
    required String note,
    int? version,
    Map<String, Object?>? texts,
  }) async {}
}
