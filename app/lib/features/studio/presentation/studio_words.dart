import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/studio/data/studio.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/presentation/studio_session.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension LengthWords on DraftLength {
  String word(Strings s) => switch (this) {
    DraftLength.short => s.lengthShort,
    DraftLength.standard => s.lengthStandard,
    DraftLength.detailed => s.lengthDetailed,
  };
}

extension AngleWords on Angle {
  String word(Strings s) => switch (this) {
    Angle.problem => s.angleProblem,
    Angle.similar => s.angleSimilar,
    Angle.question => s.angleQuestion,
    Angle.plan => s.anglePlan,
  };

  String about(Strings s) => switch (this) {
    Angle.problem => s.angleProblemText,
    Angle.similar => s.angleSimilarText,
    Angle.question => s.angleQuestionText,
    Angle.plan => s.anglePlanText,
  };
}

String toneWord(Strings s, String? tone, {required bool hasSample}) =>
    switch (Tone.values.asNameMap()[tone]) {
      Tone.direct => s.toneDirect,
      Tone.warm => s.toneWarm,
      Tone.formal => s.toneFormal,
      null => hasSample ? s.toneLike(s.myStyle) : s.toneDirect,
    };

extension MadeWords on Made {
  String word(Strings s, DraftVersion version) => switch (this) {
    Made.ai => s.madeAi,
    Made.aiForYou => s.madeAiForYou,
    Made.aiChange => s.madeAiChange,
    Made.person => s.madePerson,
    Made.template => s.madeTemplate,
    Made.opening => s.madeOpening,
    Made.rewritten => s.madeRewritten(version.brief.angle.word(s)),
    Made.restored =>
      version.fromNumber == null
          ? s.madeRestored
          : s.madeRestoredFrom(version.fromNumber!),
    Made.stopped => s.madeStopped,
    Made.sample => s.madeSample,
    Made.kept => s.madeKept,
    Made.submitted => s.madeSubmitted,
  };

  /// The label under the editor.
  String label(Strings s) => switch (this) {
    Made.ai || Made.aiChange || Made.rewritten || Made.stopped => s.labelAi,
    Made.aiForYou => s.labelAiForYou,
    Made.sample => s.madeSample,
    Made.template => s.madeTemplate,
    _ => s.labelPerson,
  };
}

extension ClaimWords on ClaimKind {
  String word(Strings s) => switch (this) {
    ClaimKind.skill => s.claimSkill,
    ClaimKind.experience => s.claimExperience,
    ClaimKind.client => s.claimClient,
    ClaimKind.result => s.claimResult,
    ClaimKind.number => s.claimNumber,
    ClaimKind.qualification => s.claimQualification,
    ClaimKind.rate => s.claimRate,
  };
}

String flagReason(Strings s, ClaimState state) => switch (state) {
  ClaimState.traced => s.fromProfile,
  ClaimState.notInProfile => s.notInProfile,
  ClaimState.notTicked => s.notTicked,
  ClaimState.instruction => s.matchesInstruction,
};

/// A fact in one line, with its amount where it has one.
String factLine(Strings s, Formats f, Fact fact) => switch (fact.kind) {
  FactKind.hourlyRate => s.factHourly(f.money(fact.amount)),
  FactKind.minimumProject => s.factMinimum(f.money(fact.amount)),
  FactKind.experience => s.factYears(fact.fields['years'] as int? ?? 0),
  _ => fact.words,
};

/// Why the AI cannot be asked now, for as long as that is so.
String? aiStop(Strings s, Formats f, StudioData data) {
  final ai = data.ai;
  if (data.lead.closed || data.lead.noAi) return '';
  if (!data.online) return s.aiOffline;
  if (data.demo || ai == null || ai.sample) return null;
  return switch (ai.blocked) {
    'paused' => s.aiPaused,
    'budget' => s.aiBudget(f.day(ai.resets.toLocal())),
    'product_budget' => s.aiProductBudget,
    'outage' => s.aiOutage,
    _ => null,
  };
}

String limitWords(Strings s, Formats f, StudioData data) {
  final ai = data.ai!;
  return s.aiLimit(f.integer(ai.draftLimit), f.day(ai.resets.toLocal()));
}

/// The words for something that went wrong, and what they are about.
(String title, String text) problemWords(
  Strings s,
  Formats f,
  StudioData data,
  StudioProblem problem,
) => switch (problem.reason) {
  'profile' => (s.profileThin, s.profileThinText),
  'lead_short' => (s.leadShort, s.leadShortText),
  'points' => (
    s.boardNoAi(data.lead.marketplace ?? data.lead.source ?? s.thisSite),
    s.boardNoAiText,
  ),
  'too_fast' => (s.tooFast, s.tooFastText),
  'running' => (s.alreadyWriting, s.alreadyWritingText),
  'limit' when data.ai != null => (s.aiLimitTitle, limitWords(s, f, data)),
  'provider_refused' => (s.aiRefused, s.aiRefusedText),
  'lost' => (s.aiLost, s.aiLostText),
  'no_connection' => (s.offlineNow, s.aiOffline),
  'paused' => (s.aiPausedTitle, s.aiPaused),
  'budget' when data.ai != null => (
    s.aiPausedTitle,
    s.aiBudget(f.day(data.ai!.resets.toLocal())),
  ),
  'product_budget' => (s.aiPausedTitle, s.aiProductBudget),
  'outage' => (s.aiPausedTitle, s.aiOutage),
  'not_available' => (s.aiPausedTitle, s.aiNotHere),
  _ => (s.aiFailed, s.aiFailedText),
};
