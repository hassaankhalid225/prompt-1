import 'package:flutter/foundation.dart';
import 'package:tapish/features/studio/domain/draft.dart';

enum AiStage { reading, writing, checking, sample }

/// What the server says while it writes.
sealed class AiEvent {
  const AiEvent();
}

class AiProgress extends AiEvent {
  const AiProgress(this.stage);

  final AiStage stage;
}

/// The paragraphs so far.
class AiText extends AiEvent {
  const AiText(this.paragraphs);

  final List<String> paragraphs;
}

/// The result is stored; sync brings it.
class AiDone extends AiEvent {
  const AiDone();
}

/// The request was not started, for a [reason] of public.ai_start. Nothing was
/// counted.
class AiRefused extends AiEvent {
  const AiRefused(this.reason, {this.left});

  final String reason;

  /// How many drafts of the month are left, when the changes of this draft are
  /// used up.
  final int? left;
}

/// It was started and did not work. Nothing was counted.
class AiFailed extends AiEvent {
  const AiFailed(this.reason);

  final String reason;
}

/// A change to a draft by the AI.
@immutable
class AiChange {
  const AiChange._(this.json);

  AiChange.paragraph(String paragraph)
    : this._({'kind': 'paragraph', 'paragraph': paragraph});

  AiChange.claim(String paragraph, String words)
    : this._({'kind': 'claim', 'paragraph': paragraph, 'words': words});

  /// Without a [paragraph] it changes the whole draft.
  AiChange.ask(String text, {String? paragraph})
    : this._({'kind': 'ask', 'text': text, 'paragraph': ?paragraph});

  AiChange.angle(Angle angle) : this._({'kind': 'angle', 'angle': angle.name});

  final Map<String, Object?> json;
}

/// How much of the month is used, and whether something stands in the way.
@immutable
class AiState {
  const AiState({
    required this.plan,
    required this.sample,
    required this.resets,
    required this.limits,
    required this.used,
    this.blocked,
    this.byGrok = false,
  });

  factory AiState.fromJson(
    Map<String, Object?> json, {
    required bool sample,
    bool byGrok = false,
  }) => AiState(
    byGrok: byGrok,
    plan: json['plan']! as String,
    sample: sample,
    resets: DateTime.parse(json['resets']! as String),
    limits: (json['limits']! as Map<String, Object?>).cast<String, int>(),
    used: (json['used'] as Map<String, Object?>? ?? const {})
        .cast<String, int>(),
    blocked: json['blocked'] as String?,
  );

  final String plan;

  /// The server has no key for the AI: drafts are built from a pattern.
  final bool sample;

  /// A test server that asks Grok by xAI instead of Claude.
  final bool byGrok;
  final DateTime resets;
  final Map<String, int> limits;
  final Map<String, int> used;

  /// paused, budget, product_budget or outage.
  final String? blocked;

  int get draftLimit => limits['drafts'] ?? 0;
  int get draftsLeft =>
      (draftLimit - (used['drafts'] ?? 0)).clamp(0, draftLimit);
}

/// The AI of the server. The app never talks to the provider and has no key.
/// Calls throw a SyncFailure when they do not reach the server.
abstract interface class AiServer {
  Future<AiState> state(String workspaceId);

  Stream<AiEvent> draft(String leadId, Brief brief);

  /// [useDraft] pays with one draft of the month when the changes of this
  /// draft are used up.
  Stream<AiEvent> change(
    String leadId,
    AiChange change, {
    bool useDraft = false,
  });

  /// Ends the writing. What arrived so far is kept.
  Future<void> stop(String leadId);

  /// Checks the claims of the draft as the server has it.
  Future<AiEvent> check(String leadId);

  /// Fills what the lead's text says and nobody has filled in.
  Future<AiEvent> read(String leadId);

  Future<void> restoreStarters(String workspaceId);
}
