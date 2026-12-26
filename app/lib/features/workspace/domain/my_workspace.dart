import 'package:flutter/foundation.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/team/domain/team.dart';

/// The groups of the profile. The names are the ones of the database.
enum FactKind {
  role('yes'),
  skill('yes', most: 50, longest: 40),
  service('yes', most: 20, longest: 60),
  experience('yes'),
  result('yes', most: 100, longest: 120),
  client('yes', most: 100),
  sampleWork('yes', most: 30, longest: 500),
  hourlyRate('ask'),
  minimumProject('ask'),
  capacity('private');

  const FactKind(this.useInProposals, {this.most = 1, this.longest = 80});

  /// Where "Use in proposals" starts.
  final String useInProposals;

  /// How many a workspace can hold.
  final int most;

  /// Characters in its name, or in its address.
  final int longest;
}

/// One entry of the profile.
@immutable
class Fact {
  const Fact(this.id, this.kind, this.fields);

  final String id;
  final FactKind kind;
  final Map<String, Object?> fields;

  String get name => fields['name'] as String? ?? '';
  String _text(String field) => fields[field] as String? ?? '';
  String? get url => switch (_text('url')) {
    '' => null,
    final url => url,
  };

  /// The numbers of a past result, such as ("Missed appointments", "-32%").
  List<(String, String)> get numbers => [
    for (final entry in fields['numbers'] as List<Object?>? ?? const [])
      if (entry case {'label': final String label, 'value': final String value})
        (label, value),
  ];

  /// The fact in one plain line, as a draft may use it. Amounts have a format
  /// of their own, so they are not in it.
  String get words => switch (kind) {
    FactKind.experience => '${fields['years']}',
    FactKind.client =>
      fields['permission'] == 'name' ? name : _text('description'),
    FactKind.sampleWork => [
      _text('title'),
      _text('url'),
    ].where((part) => part.isNotEmpty).join('. '),
    FactKind.result => [
      _text('title'),
      _text('text'),
      numbers.map((n) => '${n.$1}: ${n.$2}').join('; '),
      if (fields['year'] != null) 'Year: ${fields['year']}',
      _text('url'),
    ].where((part) => part.isNotEmpty).join('. '),
    FactKind.hourlyRate || FactKind.minimumProject || FactKind.capacity => '',
    FactKind.role || FactKind.skill || FactKind.service => name,
  };
  Money get amount =>
      Money(fields['minor']! as int, fields['currency']! as String);
}

enum SetupStep {
  aboutYou('about_you'),
  rates('rates'),
  origins('origins');

  const SetupStep(this.column);

  final String column;
}

/// The workspace of the signed-in person with its profile, as the server has
/// it.
@immutable
class MyWorkspace {
  const MyWorkspace({
    required this.person,
    required this.workspace,
    required this.trialEndsAt,
    required this.setup,
    required this.goals,
    required this.facts,
    required this.sample,
    this.savedRules,
    this.rulesVersion = 0,
    this.role = MemberRole.owner,
  });

  factory MyWorkspace.fromJson(Map<String, Object?> json) => MyWorkspace(
    // A copy from an older version of the app has the name only.
    person:
        json['person'] as Map<String, Object?>? ??
        {'name': json['accountName']},
    workspace: json['workspace']! as Map<String, Object?>,
    trialEndsAt: DateTime.parse(json['trialEndsAt']! as String),
    setup: json['setup']! as Map<String, Object?>,
    goals: json['goals']! as Map<String, Object?>,
    facts: [
      for (final fact
          in (json['facts']! as List<Object?>).cast<List<Object?>>())
        Fact(
          fact[0]! as String,
          FactKind.values.byName(fact[1]! as String),
          fact[2]! as Map<String, Object?>,
        ),
    ],
    sample: switch (json['sample']) {
      [final String id, final String body] => (id: id, body: body),
      _ => null,
    },
    savedRules: json['rules'] as Map<String, Object?>?,
    rulesVersion: json['rulesVersion'] as int? ?? 0,
    // A copy from before there were teams is the person's own.
    role: MemberRole.parse(json['role'] ?? 'owner'),
  );

  Map<String, Object?> toJson() => {
    'rules': savedRules,
    'rulesVersion': rulesVersion,
    'role': role.name,
    'person': person,
    'workspace': workspace,
    'trialEndsAt': trialEndsAt.toUtc().toIso8601String(),
    'setup': setup,
    'goals': goals,
    'facts': [
      for (final fact in facts) [fact.id, fact.kind.name, fact.fields],
    ],
    'sample': sample == null ? null : [sample!.id, sample!.body],
  };

  /// The row of the person's account.
  final Map<String, Object?> person;
  final Map<String, Object?> workspace;
  final DateTime trialEndsAt;
  final Map<String, Object?> setup;
  final Map<String, Object?> goals;

  /// In the order of the profile.
  final List<Fact> facts;

  /// The writing sample that drafts use by default.
  final ({String id, String body})? sample;

  /// The scoring rules as they were saved last. Null until the first time.
  final Map<String, Object?>? savedRules;
  final int rulesVersion;

  /// What the signed-in person is here.
  final MemberRole role;
  bool get manages => role.manages;

  /// The rules that score leads. The minimums are the rates of the profile, so
  /// that they are entered in one place.
  ScoringRules get scoringRules {
    int? amount(FactKind kind) => switch (fact(kind)?.amount) {
      Money(currency: final held, :final minor) when held == currency => minor,
      _ => null,
    };
    final rules = ScoringRules.fromJson({...?savedRules, 'currency': currency})
        .copyWith(
          minimumFixed: () => amount(FactKind.minimumProject),
          minimumHourly: () => amount(FactKind.hourlyRate),
        );
    // Targets in the currency from before say nothing in this one.
    return savedRules?['currency'] == currency
        ? rules
        : rules.copyWith(targetFixed: () => null, targetHourly: () => null);
  }

  String get accountName => person['name']! as String;
  Formats get formats => Formats.fromRow(person);
  String? get region => person['region'] as String?;

  /// Which version of the notice about marketplaces this person accepted.
  int get noticeAccepted => person['marketplace_notice_version'] as int? ?? 0;

  String get id => workspace['id']! as String;
  String get name => workspace['name']! as String;
  bool get withTeam => workspace['works_with_team']! as bool;
  String get currency => workspace['currency']! as String;
  String? get country => workspace['country'] as String?;
  String get timeZone => workspace['time_zone']! as String;
  List<String> get origins =>
      (workspace['lead_origins']! as List<Object?>).cast<String>();

  /// A lead is quiet after so many days without activity.
  int get quietDays => workspace['quiet_days'] as int? ?? 7;

  /// The chance to win for each stage, in percent, where one was set.
  Map<String, int> get stageChances =>
      (workspace['stage_chances'] as Map<String, Object?>? ?? const {})
          .cast<String, int>();

  /// Reasons for a lost lead in the workspace's own words.
  List<String> get lostReasons =>
      (workspace['lost_reasons'] as List<Object?>? ?? const []).cast<String>();

  /// Null until the person was asked.
  bool? get aiHelpMine => person['ai_help'] as bool?;
  bool get aiHelpHere => workspace['ai_help'] as bool? ?? false;

  /// Both switches are on, so this person can ask the AI for something.
  bool get aiHelp => aiHelpHere && (aiHelpMine ?? false);

  Fact? fact(FactKind kind) => facts.where((f) => f.kind == kind).firstOrNull;
  List<Fact> all(FactKind kind) => [
    for (final fact in facts)
      if (fact.kind == kind) fact,
  ];

  Money? get incomeGoal {
    final minor = goals['income_minor'] as int?;
    return minor == null
        ? null
        : Money(minor, goals['income_currency']! as String);
  }

  int? get projectsGoal => goals['projects_per_month'] as int?;

  /// Whole days, counting the one that has begun. Zero when it has ended.
  int trialDaysLeft(DateTime now) {
    final left = trialEndsAt.difference(now);
    return left.isNegative
        ? 0
        : (left.inSeconds / Duration.secondsPerDay).ceil();
  }

  /// Done when the data says so, whichever screen it was entered on.
  bool isDone(SetupStep step) => switch (step) {
    SetupStep.aboutYou =>
      fact(FactKind.role) != null && all(FactKind.skill).length >= 3,
    SetupStep.rates =>
      fact(FactKind.minimumProject) != null ||
          fact(FactKind.hourlyRate) != null,
    SetupStep.origins => origins.isNotEmpty,
  };

  /// The step the person has reached, or null when setup does not open by
  /// itself any more.
  SetupStep? get openStep {
    if (!manages ||
        setup['setup_skipped_at'] != null ||
        setup['finished_at'] != null) {
      return null;
    }
    return SetupStep.values
        .where((step) => setup[step.column] == 'waiting')
        .firstOrNull;
  }

  /// The first step with something still to fill in.
  SetupStep? get unfinishedStep => manages
      ? SetupStep.values.where((step) => !isDone(step)).firstOrNull
      : null;

  MyWorkspace copyWith({
    Map<String, Object?>? person,
    Map<String, Object?>? workspace,
    Map<String, Object?>? setup,
    Map<String, Object?>? goals,
    List<Fact>? facts,
    ({String id, String body})? Function()? sample,
    Map<String, Object?>? savedRules,
    int? rulesVersion,
  }) => MyWorkspace(
    person: {...this.person, ...?person},
    workspace: {...this.workspace, ...?workspace},
    trialEndsAt: trialEndsAt,
    setup: {...this.setup, ...?setup},
    goals: {...this.goals, ...?goals},
    facts: facts ?? this.facts,
    sample: sample == null ? this.sample : sample(),
    savedRules: savedRules ?? this.savedRules,
    rulesVersion: rulesVersion ?? this.rulesVersion,
    role: role,
  );
}

/// The rules for the name of a workspace.
abstract final class WorkspaceName {
  static const longest = 80;
  static final _refused = RegExp(r"[^\p{L}\p{N}\s.,&'()\-]", unicode: true);

  static bool isAllowed(String name) =>
      name.length >= 2 && name.length <= longest && !_refused.hasMatch(name);

  /// The name a new workspace starts with: the person's name, or the part of
  /// their email before the "@", without the signs a name cannot have.
  static String startingFrom(String accountName, String email) {
    for (final source in [accountName, email.split('@').first]) {
      final clean = source
          .replaceAll(_refused, ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (clean.length >= 2) {
        return clean.length <= longest
            ? clean
            : clean.substring(0, longest).trim();
      }
    }
    return 'My workspace';
  }
}
