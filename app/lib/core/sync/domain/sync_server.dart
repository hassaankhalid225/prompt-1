/// Records that are kept on the device. All can be made and edited offline but
/// conflict notices, which come from the server and can only be closed.
enum SyncTable {
  leads('leads'),
  notes('notes'),
  conflicts('conflicts'),

  /// The reply to a lead. It has the id of its lead.
  drafts('drafts'),
  draftVersions('draft_versions'),

  /// Reply templates and snippets.
  templates('templates'),
  clients('clients'),

  /// The people at the clients.
  contacts('contacts'),
  tasks('tasks'),

  /// Emails and messages that were noted by hand.
  messages('messages'),

  /// Addresses that are not written to.
  suppressions('suppressions'),
  sequences('sequences'),

  /// The leads and clients in a sequence. Only the server writes them.
  enrolments('enrolments'),
  automations('automations'),

  /// What the app prepared and asks about.
  approvals('approvals'),

  /// What the app did by itself. Only the server writes it.
  activity('activity'),
  notices('notices'),

  /// Times a person blocked. Only that person has them.
  busyTimes('busy_times'),

  /// Meetings that visitors booked. Only the server writes them.
  bookings('bookings'),
  projects('projects'),

  /// Invoices that are made again and again.
  schedules('schedules'),

  /// Proposals, contracts and invoices.
  papers('papers'),

  /// The history of the papers. Only the server writes it.
  paperEvents('paper_events'),
  payments('payments'),
  timeEntries('time_entries'),

  /// What was spent to find work.
  costs('costs'),

  /// Conversations with the assistant. Only their own person has them.
  chats('chats'),
  chatMessages('chat_messages'),

  /// Changes the assistant prepared.
  chatCards('chat_cards');

  const SyncTable(this.onServer);

  /// Its name on the server.
  final String onServer;
}

/// Whether a change makes a record or edits one.
enum ChangeKind { insert, update }

/// Why the server refused a change.
enum RefusalReason {
  noPermission('no_permission'),
  valueNotAllowed('value_not_allowed'),
  recordDeleted('record_deleted');

  const RefusalReason(this.code);

  final String code;

  static RefusalReason parse(String? code) => values.firstWhere(
    (reason) => reason.code == code,
    orElse: () => RefusalReason.valueNotAllowed,
  );
}

/// One change as it is sent.
class OutgoingChange {
  const OutgoingChange({
    required this.key,
    required this.kind,
    required this.table,
    required this.recordId,
    required this.workspaceId,
    required this.fields,
    required this.seen,
    required this.madeAt,
  });

  /// The server applies a key once, however often it arrives.
  final String key;
  final ChangeKind kind;
  final SyncTable table;
  final String recordId;
  final String workspaceId;
  final Map<String, Object?> fields;

  /// For each field, the version of the value the person had on the screen.
  final Map<String, int> seen;
  final DateTime madeAt;

  Map<String, Object?> toJson() => {
    'key': key,
    'op': kind.name,
    'table': table.onServer,
    'id': recordId,
    'workspace': workspaceId,
    'fields': fields,
    'seen': seen,
    'at': madeAt.toUtc().toIso8601String(),
  };
}

/// The server's answer to one change.
class ChangeAnswer {
  const ChangeAnswer({
    required this.key,
    this.refusal,
    this.record,
    this.conflicts = const [],
  });

  factory ChangeAnswer.fromJson(Map<String, Object?> json) => ChangeAnswer(
    key: json['key']! as String,
    refusal: json['status'] == 'applied'
        ? null
        : RefusalReason.parse(json['reason'] as String?),
    record: json['record'] as Map<String, Object?>?,
    conflicts: [
      for (final field in json['conflicts'] as List<Object?>? ?? const [])
        field! as String,
    ],
  );

  final String key;

  /// Null when the change was applied.
  final RefusalReason? refusal;

  /// The record as the server now holds it.
  final Map<String, Object?>? record;

  /// Fields where this change won over a value the person had not seen.
  final List<String> conflicts;
}

/// Where a device is in fetching one table.
class PullPosition {
  const PullPosition({
    this.since = 0,
    this.until,
    this.afterSync,
    this.afterId,
  });

  /// Everything below this number is on the device.
  final int since;

  /// Set while a fetch is part way: its fixed end and the last row received.
  final int? until;
  final int? afterSync;
  final String? afterId;

  /// How the function "pull_all" takes it.
  Map<String, Object?> toJson(SyncTable table) => {
    'table': table.onServer,
    'since': since,
    'until': until,
    'after_sync': afterSync,
    'after_id': afterId,
  };
}

class PullPage {
  const PullPage({required this.until, required this.rows, required this.more});

  factory PullPage.fromJson(Map<String, Object?> json) => PullPage(
    until: json['until']! as int,
    rows: (json['rows']! as List<Object?>).cast<Map<String, Object?>>(),
    more: json['more']! as bool,
  );

  final int until;
  final List<Map<String, Object?>> rows;
  final bool more;
}

/// The server side of sync. Each call throws a [SyncFailure] when it fails.
abstract interface class SyncServer {
  /// Answers in the order of [changes]. At most 50.
  Future<List<ChangeAnswer>> push(List<OutgoingChange> changes);

  /// What changed in each table since its position, in the same order.
  Future<List<PullPage>> pull(
    String workspaceId,
    Map<SyncTable, PullPosition> wanted,
  );

  /// Says when something in the workspace may have changed, for as long as it
  /// is listened to. Never fails: without a connection it is silent.
  Stream<void> changes(String workspaceId);
}

/// Why a call did not work. Nothing is lost in any of these cases.
sealed class SyncFailure implements Exception {
  const SyncFailure();
}

/// No connection. Not counted as a failed try.
class NoConnection extends SyncFailure {
  const NoConnection();
}

/// The sign-in ran out. Changes wait until the person signs in again.
class SignInNeeded extends SyncFailure {
  const SignInNeeded();
}

/// The person is no longer in this workspace.
class AccessEnded extends SyncFailure {
  const AccessEnded();
}

/// The person asked to delete the account. It can be kept until [on].
class DeletionAsked extends SyncFailure {
  const DeletionAsked(this.on);

  final DateTime on;
}

/// Anything else that went wrong on the server.
class ServerTrouble extends SyncFailure {
  const ServerTrouble();
}

/// The person owns a workspace that other people work in.
class WorkspaceHasPeople extends SyncFailure {
  const WorkspaceHasPeople();
}

/// The server did not take a value. Trying the same again does not help.
class ValueRefused extends ServerTrouble {
  const ValueRefused();
}
