import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/features/support/domain/support.dart';

/// Support in memory, for tests and for a build with sample accounts. Nobody
/// answers here by itself, and its audit log holds what a test puts in.
class MemorySupport implements SupportServer {
  MemorySupport(this._rows, {this._now = DateTime.now});

  final MemoryRows _rows;
  final DateTime Function() _now;

  Map<String, Object?> state = {};
  final List<Map<String, Object?>> sent = [];
  final List<Map<String, Object?>> log = [];
  Map<String, Object?> _access = {};

  void _start() {
    if (_rows.failure case final failure?) throw failure;
  }

  String get _stamp => _now().toUtc().toIso8601String();

  @override
  Future<RoomState> room(String workspaceId, String version) async {
    _start();
    return RoomState({...state, 'support_until': _access['until']});
  }

  @override
  Future<String> ask(
    SupportTopic topic,
    String words, {
    String? address,
    String? workspaceId,
    Map<String, String> about = const {},
  }) async {
    _start();
    if (words.trim().length < 10) throw const SupportRefused('words');
    if (sent.length >= 5) throw const SupportRefused('too_many');
    final ref = 'T-${1001 + sent.length}';
    sent.insert(0, {
      'id': ref,
      'ref': ref,
      'topic': topic.name,
      'words': words.trim(),
      'state': 'new',
      'at': _stamp,
      'replies': <Map<String, Object?>>[],
      'person': _rows.person(),
      'address': address,
      'about': about,
    });
    return ref;
  }

  @override
  Future<List<SupportTicket>> tickets() async {
    _start();
    return [
      for (final t in sent)
        if (t['person'] == _rows.person()) SupportTicket(t),
    ];
  }

  /// [staff] is null for the person's own words.
  void reply(String ticketId, String words, {String? staff}) {
    final ticket = sent.firstWhere((t) => t['id'] == ticketId);
    ticket['state'] = staff == null ? 'new' : 'answered';
    (ticket['replies']! as List<Map<String, Object?>>).add({
      'staff': staff,
      'words': words,
      'at': _stamp,
    });
  }

  @override
  Future<void> answer(String ticketId, String words) async {
    _start();
    reply(ticketId, words.trim());
  }

  /// Staff ask for access, or open something.
  void support({String? asks, Map<String, Object?>? looks}) => _access = {
    ..._access,
    if (asks != null) 'asked': {'at': _stamp, 'why': asks},
    if (looks != null)
      'looks': [
        {'at': _stamp, ...looks},
        ...?(_access['looks'] as List?)?.cast<Map<String, Object?>>(),
      ],
  };

  @override
  Future<SupportAccess> access(String workspaceId) async {
    _start();
    return SupportAccess(_access);
  }

  @override
  Future<SupportAccess> allow(String workspaceId, Duration? time) async {
    _start();
    _access = {
      'looks': _access['looks'],
      'until': time == null ? null : _now().add(time).toUtc().toIso8601String(),
    };
    return SupportAccess(_access);
  }

  @override
  Future<List<AuditRow>> audit(
    String workspaceId,
    Map<String, Object?> ask,
  ) async {
    _start();
    final before = ask['before'] as int?;
    final words = '${ask['words'] ?? ''}'.toLowerCase();
    final person = '${ask['person'] ?? ''}';
    final found = [
      for (final row in log.map(AuditRow.new))
        if ((before == null || row.id < before) &&
            (person.isEmpty || row.person == person) &&
            row.title.toLowerCase().contains(words))
          row,
    ]..sort((a, b) => b.id.compareTo(a.id));
    return ask['export'] == true ? found : found.take(50).toList();
  }

  @override
  Future<List<Map<String, Object?>>> wholeAudit(String workspaceId) async {
    _start();
    return log;
  }
}
