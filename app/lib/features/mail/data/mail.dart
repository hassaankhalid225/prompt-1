import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final mailServerProvider = Provider<MailServer?>((ref) => null);

StreamProvider<List<T>> _all<T>(
  SyncTable table,
  T Function(LocalRecord record) of,
) => StreamProvider.autoDispose<List<T>>((ref) {
  final device = ref.watch(deviceProvider);
  return device == null
      ? const Stream.empty()
      : device.store
            .watch(device.workspaceId, table)
            .map((records) => records.map(of).toList());
});

final StreamProvider<List<Message>> messagesProvider = _all(
  SyncTable.messages,
  Message.of,
);
final StreamProvider<List<Suppression>> suppressionsProvider = _all(
  SyncTable.suppressions,
  Suppression.of,
);
final StreamProvider<List<Sequence>> sequencesProvider = _all(
  SyncTable.sequences,
  Sequence.of,
);
final StreamProvider<List<Enrolment>> enrolmentsProvider = _all(
  SyncTable.enrolments,
  Enrolment.of,
);

/// Texts of sequences that wait for a yes, the oldest first.
final Provider<List<Message>> approvalsProvider =
    Provider.autoDispose<List<Message>>(
      (ref) => [
        for (final message
            in ref.watch(messagesProvider).value ?? const <Message>[])
          if (message.status == MailStatus.review) message,
      ]..sort((a, b) => a.at.compareTo(b.at)),
    );

/// What the settings of email and automation show.
@immutable
class MailSetup {
  const MailSetup({
    required this.state,
    required this.sender,
    required this.autopilot,
  });

  final MailState state;

  /// Null before the person changed anything.
  final Map<String, Object?>? sender;
  final Map<String, Object?> autopilot;

  bool get withBusiness => sender?['with_business'] as bool? ?? true;
  bool get copyReplies => sender?['copy_replies'] as bool? ?? true;
  String get signature => sender?['signature'] as String? ?? '';

  bool get paused => autopilot['paused_at'] != null;
  static String _clock(Object? value, String usual) =>
      value is String && value.length >= 5 ? value.substring(0, 5) : usual;
  String get opens => _clock(autopilot['opens'], '08:00');
  String get closes => _clock(autopilot['closes'], '18:00');
  Set<int> get days =>
      (autopilot['days'] as List<Object?>? ?? const [1, 2, 3, 4, 5])
          .cast<int>()
          .toSet();
  int get cancelMinutes => autopilot['cancel_minutes'] as int? ?? 10;
}

final FutureProvider<MailSetup?> mailSetupProvider =
    FutureProvider.autoDispose<MailSetup?>((ref) async {
      final server = ref.watch(mailServerProvider);
      final rows = ref.watch(rowServerProvider);
      final person = ref.watch(accountProvider)?.id;
      final workspace = ref.watch(
        myWorkspaceProvider.select((w) => w.value?.id),
      );
      final online = ref.watch(onlineProvider).value ?? true;
      if (server == null ||
          rows == null ||
          person == null ||
          workspace == null ||
          !online) {
        return null;
      }
      final where = {'workspace_id': workspace};
      final (state, senders, autopilot) = await (
        server.state(workspace),
        rows.read('senders', where: {...where, 'account_id': person}),
        rows.read('autopilot', where: where),
      ).wait;
      return MailSetup(
        state: state,
        sender: senders.firstOrNull,
        autopilot: autopilot.firstOrNull ?? const {},
      );
    });

/// Writing, sending and following up. Drafts and noted messages are stored on
/// the device first; what sends needs a connection.
class MailChanges {
  MailChanges(this._device, this._server, this._rows, this._person);

  final Device _device;
  final MailServer _server;
  final RowServer _rows;
  final String _person;

  String get workspaceId => _device.workspaceId;

  Future<T> _do<T>(Future<T> Function(LocalStore store) work) =>
      _device.change(work);

  Future<String> add(Map<String, Object?> fields) => _do(
    (store) => store.insertRecord(workspaceId, SyncTable.messages, {
      'direction': 'out',
      'status': 'draft',
      ...fields,
    }),
  );

  Future<void> edit(String id, Map<String, Object?> fields) =>
      _do((store) => store.updateRecord(SyncTable.messages, id, fields));

  Future<void> remove(String id) =>
      _do((store) => store.deleteRecord(SyncTable.messages, id));

  Future<void> bringBack(String id) => edit(id, {'deleted_at': null});

  /// Asks the server after it has everything that was typed, and brings what
  /// it did back to the device.
  Future<T> _ask<T>(Future<T> Function() call, {String? message}) async {
    if (message != null &&
        await _device.store.isWaiting(SyncTable.messages, message)) {
      await _device.engine.sync();
      if (await _device.store.isWaiting(SyncTable.messages, message)) {
        throw const NoConnection();
      }
    }
    try {
      return await call();
    } finally {
      await _device.engine.sync();
    }
  }

  Future<MailAnswer> send(
    String id, {
    bool confirmed = false,
    WriteReason? why,
    DateTime? at,
  }) => _ask(
    () => _server.send(id, confirmed: confirmed, why: why, at: at),
    message: id,
  );

  Future<bool> stop(String id) => _ask(() => _server.stop(id));
  Future<bool> skip(String id) => _ask(() => _server.skip(id));

  Future<SequencePlan> preview(SequenceStart start) => _server.preview(start);
  Future<MailAnswer> start(SequenceStart start) =>
      _ask(() => _server.start(start));
  Future<bool> change(String enrolmentId, String action) =>
      _ask(() => _server.change(enrolmentId, action));

  // Settings -----------------------------------------------------------------

  Future<void> block(String email, String note) => _do(
    (store) => store.insertRecord(workspaceId, SyncTable.suppressions, {
      'email': email.trim().toLowerCase(),
      if (note.isNotEmpty) 'note': note,
    }),
  );

  Future<void> unblock(String id) =>
      _do((store) => store.deleteRecord(SyncTable.suppressions, id));

  Future<String> addSequence(Map<String, Object?> fields) => _do(
    (store) => store.insertRecord(workspaceId, SyncTable.sequences, fields),
  );

  Future<void> editSequence(String id, Map<String, Object?> fields) =>
      _do((store) => store.updateRecord(SyncTable.sequences, id, fields));

  Future<void> removeSequence(String id) =>
      _do((store) => store.deleteRecord(SyncTable.sequences, id));

  /// The first change makes the row, so a second one at the same moment waits.
  Future<void> _sender = Future.value();

  Future<void> setSender(Map<String, Object?> fields) {
    final where = {'workspace_id': workspaceId, 'account_id': _person};
    final change = _sender.then((_) async {
      final held = await _rows.read('senders', where: where);
      await (held.isEmpty
          ? _rows.insert('senders', {...where, ...fields})
          : _rows.update('senders', where: where, fields: fields));
    });
    _sender = change.then((_) {}, onError: (_) {});
    return change;
  }

  Future<void> setAutopilot(Map<String, Object?> fields) => _rows.update(
    'autopilot',
    where: {'workspace_id': workspaceId},
    fields: fields,
  );
}

/// Null until the workspace is open.
final Provider<MailChanges?> mailChangesProvider =
    Provider.autoDispose<MailChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      final server = ref.watch(mailServerProvider);
      final rows = ref.watch(rowServerProvider);
      final person = ref.watch(accountProvider)?.id;
      return device == null || server == null || rows == null || person == null
          ? null
          : MailChanges(device, server, rows, person);
    });
