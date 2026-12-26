import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/features/studio/data/demo_studio.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

/// Which studio: of a lead of the signed-in person or of the demo.
typedef StudioId = ({String lead, bool demo});

/// What the studio needs to know of a lead, whichever part of the app it is
/// from.
@immutable
class StudioLead {
  const StudioLead({
    required this.id,
    required this.title,
    required this.words,
    required this.score,
    required this.stage,
    this.source,
    this.clientName,
    this.company,
    this.marketplace,
    this.link,
    this.skills = const [],
    this.budget,
    this.deadline,
    this.noAi = false,
    this.noAiFound = false,
    this.aiMayRead = true,
    this.version = 0,
  });

  final String id;
  final String title;

  /// What the client wrote.
  final String words;
  final int score;
  final LeadStage stage;
  final String? source;
  final String? clientName;
  final String? company;
  final String? marketplace;
  final String? link;
  final List<String> skills;
  final Budget? budget;
  final DateTime? deadline;

  /// The client asked for a reply without AI.
  final bool noAi;

  /// The app found that in the lead's text; no person said it.
  final bool noAiFound;
  final bool aiMayRead;
  final int version;

  bool get closed => switch (stage) {
    LeadStage.won || LeadStage.lost || LeadStage.dismissed => true,
    _ => false,
  };
}

/// Everything the studio shows, as it is now.
@immutable
class StudioData {
  const StudioData({
    required this.lead,
    required this.draft,
    required this.versions,
    required this.texts,
    required this.facts,
    required this.fields,
    required this.demo,
    this.hasSample = false,
    this.online = true,
    this.ai,
    this.aiAllowed = true,
    this.accountId,
  });

  final StudioLead lead;

  /// Null before the first word.
  final Draft? draft;

  /// Newest first.
  final List<DraftVersion> versions;
  final List<ReusableText> texts;
  final List<Fact> facts;

  /// The values of the fields in a reusable text.
  final Map<String, String?> fields;
  final bool demo;

  /// The profile has a writing sample.
  final bool hasSample;
  final bool online;

  /// Null until the server said it.
  final AiState? ai;

  /// The person and the workspace have AI help on.
  final bool aiAllowed;
  final String? accountId;

  DraftLength get usualLength =>
      lead.marketplace == null ? DraftLength.standard : DraftLength.short;

  /// Drafts are built from a pattern: in the demo and on a server without a
  /// key for the AI.
  bool get sample => demo || (ai?.sample ?? false);

  bool get hasSkills =>
      facts.any((f) => f.kind == FactKind.skill || f.kind == FactKind.service);
}

/// What can be done in the studio. The demo does it in memory.
abstract interface class StudioActions {
  /// Stores fields of the draft, and makes the draft when there is none.
  Future<void> save(Map<String, Object?> fields);

  Future<void> addVersion(
    Made made,
    List<DraftParagraph> paragraphs,
    Brief brief, {
    int? fromNumber,
  });

  Future<void> pin(String versionId, {required bool on});

  Future<void> setNoAi({required bool on});

  /// Records that the person submitted the draft by hand, or takes it back.
  Future<void> setSubmitted({required LeadStage stage, required bool on});

  Stream<AiEvent> write(Brief brief);
  Stream<AiEvent> change(AiChange change, {bool useDraft = false});
  Future<void> stop();

  /// Checks what the stored draft says about its writer.
  Future<AiEvent> check();

  /// Adds an entry to the profile and returns its id.
  Future<String> addFact(FactKind kind, Map<String, Object?> fields);

  Future<void> report({
    required String reason,
    required String note,
    int? version,
    Map<String, Object?>? texts,
  });
}

/// Null while it loads or when the lead is not there.
final ProviderFamily<StudioData?, StudioId> studioProvider = Provider
    .autoDispose
    .family<StudioData?, StudioId>(
      (ref, id) => id.demo
          ? ref.watch(demoStudioDataProvider(id.lead))
          : ref.watch(myStudioProvider(id.lead)),
    );

/// Null until the workspace is open.
final ProviderFamily<StudioActions?, StudioId> studioActionsProvider = Provider
    .autoDispose
    .family<StudioActions?, StudioId>(
      (ref, id) => id.demo
          ? DemoStudioActions(ref.watch(demoStudioProvider.notifier), id.lead)
          : ref.watch(myStudioActionsProvider(id.lead)),
    );
