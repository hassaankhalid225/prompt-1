import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// Parts of the app that staff can switch off when something goes wrong.
enum Feature {
  assistant('assistant'),
  weeklySummary('weekly_summary'),
  purchases('purchases');

  const Feature(this.key);

  final String key;
}

DateTime? _time(Object? at) => at is String ? DateTime.parse(at) : null;
List<Map<String, Object?>> _rows(Object? of) =>
    ((of as List?) ?? const []).cast<Map<String, Object?>>();

/// What the server says about a workspace as a whole.
@immutable
class RoomState {
  const RoomState(this.json);

  /// Before the server answered for the first time everything is on.
  static const open = RoomState({});

  final Map<String, Object?> json;

  bool has(Feature feature) => (json['flags'] as Map?)?[feature.key] != false;

  /// Why staff suspended the workspace. Null when they did not.
  String? get suspended => json['suspended'] as String?;

  /// Until when support may look. Only the owner is told.
  DateTime? get supportUntil => _time(json['support_until']);
}

enum SupportTopic { problem, howto, plan, account, abuse, idea }

@immutable
class SupportReply {
  SupportReply(Map<String, Object?> json)
    : staff = json['staff'] as String?,
      words = json['words']! as String,
      at = _time(json['at'])!;

  /// The first name of who answered. Null for the person's own words.
  final String? staff;
  final String words;
  final DateTime at;
}

/// A message to support with its answers.
@immutable
class SupportTicket {
  SupportTicket(Map<String, Object?> json)
    : id = json['id']! as String,
      ref = json['ref']! as String,
      topic =
          SupportTopic.values.asNameMap()[json['topic']] ??
          SupportTopic.problem,
      words = json['words']! as String,
      closed = json['state'] == 'closed',
      at = _time(json['at'])!,
      replies = [for (final r in _rows(json['replies'])) SupportReply(r)];

  final String id;
  final String ref;
  final SupportTopic topic;
  final String words;
  final bool closed;
  final DateTime at;
  final List<SupportReply> replies;

  bool get answered => replies.lastOrNull?.staff != null;
}

/// Something that support opened.
@immutable
class SupportLook {
  SupportLook(Map<String, Object?> json)
    : at = _time(json['at'])!,
      staff = json['staff']! as String,
      what = json['what']! as String,
      title = json['title'] as String? ?? '';

  final DateTime at;
  final String staff;
  final String what;
  final String title;
}

@immutable
class SupportAccess {
  SupportAccess(Map<String, Object?> json)
    : until = _time(json['until']),
      askedWhy = (json['asked'] as Map?)?['why'] as String?,
      askedAt = _time((json['asked'] as Map?)?['at']),
      looks = [for (final l in _rows(json['looks'])) SupportLook(l)];

  final DateTime? until;
  final String? askedWhy;
  final DateTime? askedAt;
  final List<SupportLook> looks;
}

/// One line of the audit log.
@immutable
class AuditRow {
  AuditRow(this.json)
    : id = json['id']! as int,
      at = _time(json['at'])!,
      person = json['person'] as String?,
      who = json['who'] as String? ?? '',
      byKind = json['by_kind'] as String? ?? 'member',
      what = json['what']! as String,
      kind = json['kind']! as String,
      title = json['title'] as String? ?? '',
      changes = ((json['changes'] as Map?) ?? const {}).cast();

  final Map<String, Object?> json;
  final int id;
  final DateTime at;
  final String? person;
  final String who;

  /// member, system or support.
  final String byKind;

  /// created, changed, deleted, restored, exported or support.
  final String what;

  /// The kind of record, or what support did.
  final String kind;
  final String title;

  /// Fields with their value before and after. Null for a long text.
  final Map<String, Object?> changes;
}

@immutable
class AuditAsk {
  const AuditAsk({this.days = 30, this.person = '', this.words = ''});

  final int days;
  final String person;
  final String words;

  Map<String, Object?> json(DateTime now, {int? before, bool whole = false}) =>
      {
        'from': now.subtract(Duration(days: days)).toUtc().toIso8601String(),
        'person': person,
        'words': words.trim(),
        'before': ?before,
        if (whole) 'export': true,
      };

  @override
  bool operator ==(Object other) =>
      other is AuditAsk &&
      other.days == days &&
      other.person == person &&
      other.words == words;

  @override
  int get hashCode => Object.hash(days, person, words);
}

/// The server said no and why: words, address or too_many.
class SupportRefused extends ServerTrouble {
  const SupportRefused(this.why);

  final String why;
}

/// Help from a person, and what staff may do. Each call throws a [SyncFailure]
/// when it fails.
abstract interface class SupportServer {
  Future<RoomState> room(String workspaceId, String version);

  /// Works without signing in, with an [address]. Returns the number.
  Future<String> ask(
    SupportTopic topic,
    String words, {
    String? address,
    String? workspaceId,
    Map<String, String> about = const {},
  });
  Future<List<SupportTicket>> tickets();
  Future<void> answer(String ticketId, String words);

  Future<SupportAccess> access(String workspaceId);

  /// Null ends it, or says no to a question.
  Future<SupportAccess> allow(String workspaceId, Duration? time);

  Future<List<AuditRow>> audit(String workspaceId, Map<String, Object?> ask);

  /// The whole log for the export of a workspace, for its owner.
  Future<List<Map<String, Object?>>> wholeAudit(String workspaceId);
}
