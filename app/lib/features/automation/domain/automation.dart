import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/data/local_store.dart';

typedef Json = Map<String, Object?>;

/// What starts an automation. The names are the ones of the database.
enum StartKind {
  leadCaptured,
  bandReached,
  belowLine,
  stageChanged,
  noReply,
  replied,
  booked,
  taskOverdue,
  proposalAccepted,
  contractSigned,
  invoiceSent,
  invoicePaid,
  invoiceOverdue;

  bool get hasDays => this == noReply || this == taskOverdue;

  /// The one with the line belongs to an automation that ships with the app.
  static List<StartKind> get choices => [
    for (final kind in values)
      if (kind != belowLine) kind,
  ];
}

enum ActionKind {
  wait,
  task,
  notify,
  tag,
  stage,
  sequence,
  webhook,
  onlyIf,
  dismiss;

  static List<ActionKind> get choices => [
    for (final kind in values)
      if (kind != dismiss) kind,
  ];
}

/// "Only if": a field that must have one of the given values.
enum ConditionField {
  direct(['yes', 'no']),
  client(['new', 'returning']),
  band(['cold', 'mild', 'warm', 'hot']),
  stage(['fresh', 'contacted', 'proposalSent', 'negotiating']),
  tag(null);

  const ConditionField(this.options);

  /// Null: the person writes them.
  final List<String>? options;
}

@immutable
class Automation {
  const Automation(this.id, this.fields);

  factory Automation.of(LocalRecord record) =>
      Automation(record.id, record.fields);

  final String id;
  final Json fields;

  String get name => fields['name'] as String? ?? '';

  /// The key of one that ships with the app.
  String? get builtIn => fields['built_in'] as String?;
  bool get isOn => fields['is_on'] == true;
  Json get trigger => (fields['trigger'] as Map?)?.cast() ?? const {};
  StartKind? get start => StartKind.values.asNameMap()[trigger['kind']];
  List<Json> _list(String field) => [
    for (final item in fields[field] as List? ?? const [])
      (item as Map).cast<String, Object?>(),
  ];
  List<Json> get conditions => _list('conditions');
  List<Json> get steps => _list('steps');
  DateTime? get lastRunAt => switch (fields['last_run_at']) {
    final String at => DateTime.parse(at).toLocal(),
    _ => null,
  };

  /// It failed five times in a row and was switched off.
  bool get failing => fields['paused_for'] == 'failing';
}

/// Something the app prepared that waits for a yes.
@immutable
class Approval {
  const Approval(this.id, this.fields);

  factory Approval.of(LocalRecord record) => Approval(record.id, record.fields);

  final String id;
  final Json fields;

  String get kind => fields['kind'] as String? ?? '';
  String? get leadId => fields['lead_id'] as String?;
  String? get clientId => fields['client_id'] as String?;
  String? get subjectId => fields['subject_id'] as String?;
  String get title => fields['title'] as String? ?? '';
  String get madeBy => fields['made_by'] as String? ?? '';
  String get state => fields['state'] as String? ?? 'waiting';
  bool get waits => state == 'waiting';
  DateTime get askedAt => DateTime.parse('${fields['created_at']}');

  /// When somebody decided, or when it ended by itself.
  DateTime? get answeredAt => waits
      ? null
      : switch (fields['updated_at']) {
          final String at => DateTime.parse(at),
          _ => null,
        };
}

/// One thing the app did by itself.
@immutable
class Done {
  const Done(this.id, this.fields);

  factory Done.of(LocalRecord record) => Done(record.id, record.fields);

  final String id;
  final Json fields;

  String get what => fields['what'] as String? ?? '';
  String fact(String name) =>
      '${(fields['facts'] as Map?)?[name] ?? ''}'; // Names, never messages.
  String get by => fields['by_name'] as String? ?? '';
  String? get leadId => fields['lead_id'] as String?;
  String? get clientId => fields['client_id'] as String?;
  bool get canUndo => fields['undo'] != null && !undone;
  bool get undone => fields['undone_at'] != null;
  DateTime? get undoneAt => switch (fields['undone_at']) {
    final String at => DateTime.parse(at),
    _ => null,
  };
  DateTime get at => DateTime.parse('${fields['created_at']}').toLocal();
}

@immutable
class Notice {
  const Notice(this.id, this.fields);

  factory Notice.of(LocalRecord record) => Notice(record.id, record.fields);

  final String id;
  final Json fields;

  String get kind => fields['kind'] as String? ?? '';
  String get words => fields['words'] as String? ?? '';
  String? get leadId => fields['lead_id'] as String?;
  String? get clientId => fields['client_id'] as String?;
  bool get read => fields['read_at'] != null;
  DateTime get at => DateTime.parse('${fields['created_at']}').toLocal();
}

/// The part of the server that no table reaches.
// Tests and the demo put a server in memory here.
abstract interface class AutomationServer {
  /// Tells the scores this device worked out: id, score and band.
  Future<void> noteScores(String workspaceId, List<Json> scores);

  /// False: somebody changed it since.
  Future<bool> undo(String doneId);
}
