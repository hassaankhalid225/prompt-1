import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/data/local_store.dart';

/// Where an email or a noted message is. The names are the ones of the
/// database.
enum MailStatus {
  draft,

  /// A text of a sequence that waits for a yes.
  review,
  queued,
  sending,
  sent,
  delivered,
  delayed,
  bounced,
  complained,
  notSent,
  cancelled,
  received,
  logged,
}

enum Channel { email, marketplace, whatsapp, phone, person, other }

/// Why somebody may be written to for the first time (Rule M17).
enum WriteReason { asked, worked, business }

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value) : null;

@immutable
class Message {
  const Message(this.id, this.fields, {this.waiting = false});

  factory Message.of(LocalRecord record) =>
      Message(record.id, record.fields, waiting: record.waiting);

  final String id;
  final Map<String, Object?> fields;
  final bool waiting;

  String? get leadId => fields['lead_id'] as String?;
  String? get clientId => fields['client_id'] as String?;

  /// From the other person, by email or noted by hand.
  bool get isTheirs =>
      fields['direction'] == 'in' || fields['direction'] == 'loggedIn';
  MailStatus get status =>
      MailStatus.values.asNameMap()[fields['status']] ?? MailStatus.draft;
  String get email => fields['other_email'] as String? ?? '';
  String get name => fields['other_name'] as String? ?? '';
  String get who => name.isEmpty ? email : name;
  String get subject => fields['subject'] as String? ?? '';
  String get body => fields['body'] as String? ?? '';
  Channel? get channel => Channel.values.asNameMap()[fields['channel']];
  DateTime get at =>
      _time(fields['happened_at']) ??
      _time(fields['created_at']) ??
      DateTime.now();
  DateTime? get sendAt => _time(fields['send_at']);
  String? get enrolmentId => fields['enrolment_id'] as String?;
  String? get sequenceName => fields['sequence_name'] as String?;
  int? get step => fields['step'] as int?;

  /// Why a step of a sequence asks first.
  String? get asks => fields['asks'] as String?;
  String? get held => fields['held'] as String?;
  bool get simulated => fields['simulated'] == true;
  bool get automaticReply => fields['automatic_reply'] == true;
  bool get junk => fields['junk'] == true;
  bool get newAddress => fields['new_address'] == true;

  /// Nothing vouched for the address of the sender.
  bool get unproven => fields['unproven'] == true;
  bool get isAutomatic => fields['how'] == 'sequence';

  /// Can still be written.
  bool get isOpen => switch (status) {
    MailStatus.draft || MailStatus.review || MailStatus.notSent => true,
    _ => false,
  };
}

/// Drafts and what waits first, then the newest.
List<Message> sortMessages(Iterable<Message> messages) =>
    messages.toList()..sort((a, b) {
      int rank(Message m) => m.isOpen || m.status == MailStatus.queued ? 0 : 1;
      final first = rank(a) - rank(b);
      return first != 0 ? first : b.at.compareTo(a.at);
    });

/// An address that is not written to.
@immutable
class Suppression {
  const Suppression(this.id, this.fields);

  factory Suppression.of(LocalRecord record) =>
      Suppression(record.id, record.fields);

  final String id;
  final Map<String, Object?> fields;

  String get email => fields['email'] as String? ?? '';
  String get reason => fields['reason'] as String? ?? 'doNotContact';
  String get note => fields['note'] as String? ?? '';
}

enum StepKind { wait, email, task }

@immutable
class SequenceStep {
  const SequenceStep(this.json);

  final Map<String, Object?> json;

  String get id => json['id']! as String;
  StepKind get kind => StepKind.values.byName(json['kind']! as String);
  int get days => json['days'] as int? ?? 0;
  String get subject => json['subject'] as String? ?? '';
  String get body => json['body'] as String? ?? '';

  /// Sends by itself. Off: it asks first.
  bool get auto => json['auto'] == true;
  String get title => json['title'] as String? ?? '';

  /// What stops the sequence from being switched on.
  bool get isComplete => switch (kind) {
    StepKind.wait => days >= 1,
    StepKind.email => subject.trim().isNotEmpty && body.trim().isNotEmpty,
    StepKind.task => title.trim().isNotEmpty,
  };

  /// These never go by themselves (Rule S3).
  static bool mustAsk(String subject, String body) =>
      RegExp(r'\[\[|\{\{\s*lead\.title').hasMatch('$subject $body');

  SequenceStep copyWith(Map<String, Object?> changes) =>
      SequenceStep({...json, ...changes});
}

@immutable
class Sequence {
  const Sequence(this.id, this.fields);

  factory Sequence.of(LocalRecord record) => Sequence(record.id, record.fields);

  final String id;
  final Map<String, Object?> fields;

  String get name => fields['name'] as String? ?? '';
  bool get forLeads => fields['target'] != 'clients';
  bool get isOn => fields['is_on'] == true;

  /// "10:00".
  String get sendAt =>
      (fields['send_at'] as String? ?? '10:00').substring(0, 5);
  List<SequenceStep> get steps => [
    for (final step
        in (fields['steps'] as List<Object?>? ?? const [])
            .cast<Map<String, Object?>>())
      SequenceStep(step),
  ];
}

enum EnrolmentState { running, review, paused, finished, stopped }

/// A lead or a client in a sequence.
@immutable
class Enrolment {
  const Enrolment(this.id, this.fields);

  factory Enrolment.of(LocalRecord record) =>
      Enrolment(record.id, record.fields);

  final String id;
  final Map<String, Object?> fields;

  String get person => fields['person'] as String? ?? '';
  String get name => fields['name'] as String? ?? '';
  String? get sequenceId => fields['sequence_id'] as String?;
  String? get leadId => fields['lead_id'] as String?;
  String? get clientId => fields['client_id'] as String?;
  String get email => fields['email'] as String? ?? '';
  EnrolmentState get state =>
      EnrolmentState.values.asNameMap()[fields['state']] ??
      EnrolmentState.stopped;
  String? get reason => fields['reason'] as String?;
  DateTime? get nextAt => _time(fields['next_at']);
  DateTime get changedAt =>
      _time(fields['updated_at']) ??
      _time(fields['created_at']) ??
      DateTime.now();
  bool get isGoing => switch (state) {
    EnrolmentState.running ||
    EnrolmentState.review ||
    EnrolmentState.paused => true,
    _ => false,
  };
  List<SequenceStep> get _steps => [
    for (final step
        in (fields['steps'] as List<Object?>? ?? const [])
            .cast<Map<String, Object?>>())
      SequenceStep(step),
  ];

  /// Waits are not counted as steps.
  int get count => _steps.where((s) => s.kind != StepKind.wait).length;
  int get done => (fields['results'] as List<Object?>? ?? const []).length;
}

/// What is known of an address before somebody writes to it.
@immutable
class AddressLook {
  const AddressLook(this.json);

  final Map<String, Object?> json;

  bool get known => json['known'] == true;
  bool get wrote => json['wrote'] == true || json['enquiry'] == true;

  /// The first email to somebody who never wrote.
  bool get isFirst => !known && !wrote;
  String? get blocked => json['blocked'] as String?;
  String? get marketplace => json['marketplace'] as String?;
  bool get hasPostal => json['postal'] == true;
  int get today => json['today'] as int? ?? 0;
  int get limit => json['limit'] as int? ?? 0;
  int get firstLimit => json['first_limit'] as int? ?? 0;
  DateTime? get pausedUntil => _time(json['paused_until']);
}

/// The server's answer to "Send" or "Start".
@immutable
class MailAnswer {
  const MailAnswer(this.json);

  MailAnswer.refused(String reason, [Map<String, Object?>? look])
    : this({'refused': reason, 'look': ?look});

  final Map<String, Object?> json;

  /// Null when it was taken.
  String? get refused => json['refused'] as String?;
  AddressLook get look =>
      AddressLook(json['look'] as Map<String, Object?>? ?? const {});
  DateTime? get sendAt => _time(json['send_at']);
}

/// One step of a sequence with its real words and its day.
@immutable
class PlannedStep extends SequenceStep {
  const PlannedStep(super.json);

  /// The day where the client is.
  DateTime? get day => _time(json['day']);
  DateTime? get at => _time(json['at']);
  String? get asks => json['asks'] as String?;
}

@immutable
class SequencePlan extends MailAnswer {
  const SequencePlan(super.json);

  List<PlannedStep> get steps => [
    for (final step
        in (json['plan'] as List<Object?>? ?? const [])
            .cast<Map<String, Object?>>())
      PlannedStep(step),
  ];

  /// Of another sequence that this one would take the place of.
  String? get running => json['running'] as String?;
}

/// What the email settings show.
@immutable
class MailState {
  const MailState(this.json, {required this.simulated});

  final Map<String, Object?> json;

  /// The server has no mail service, so nothing leaves it.
  final bool simulated;

  String get address => json['address'] as String? ?? '';

  /// Null while no sending domain is set up.
  String? get domain => json['domain'] as String?;
  DateTime? get pausedUntil => _time(json['paused_until']);
  String? get pausedFor => json['paused_for'] as String?;
  int get today => json['today'] as int? ?? 0;
  int get limit => json['limit'] as int? ?? 0;
}

/// Sending and sequences. All of it needs a connection. Each call throws a
/// SyncFailure when it fails.
abstract interface class MailServer {
  Future<MailState> state(String workspaceId);

  /// Sends a draft that the server has, or a text that waits for a yes.
  Future<MailAnswer> send(
    String messageId, {
    bool confirmed = false,
    WriteReason? why,
    DateTime? at,
  });

  /// False when it is too late.
  Future<bool> stop(String messageId);
  Future<bool> skip(String messageId);

  Future<SequencePlan> preview(SequenceStart start);
  Future<MailAnswer> start(SequenceStart start);

  /// "pause", "resume" or "remove".
  Future<bool> change(String enrolmentId, String action);
}

@immutable
class SequenceStart {
  const SequenceStart({
    required this.workspaceId,
    required this.sequenceId,
    required this.email,
    required this.name,
    this.leadId,
    this.clientId,
    this.changes = const {},
  });

  final String workspaceId;
  final String sequenceId;
  final String? leadId;
  final String? clientId;
  final String email;
  final String name;

  /// Subjects and texts written for this person, by the id of the step.
  final Map<String, Map<String, String>> changes;

  Map<String, Object?> toJson() => {
    'workspace': workspaceId,
    'sequence': sequenceId,
    'lead': leadId,
    'client': clientId,
    'address': email,
    'person': name,
    'changes': changes,
  };
}
