import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

enum SyncPhase { idle, syncing, offline, trouble, signInNeeded, accessEnded }

class SyncStatus {
  const SyncStatus(this.phase, {this.lastSyncedAt});

  final SyncPhase phase;

  /// When the device last had everything.
  final DateTime? lastSyncedAt;
}

/// Sends the outbox of one workspace and fetches what others changed.
class SyncEngine {
  SyncEngine({
    required this.workspaceId,
    required this._store,
    required this._server,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// The wait after each failed round. The last one repeats.
  static const waits = [
    Duration(seconds: 5),
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
    Duration(minutes: 30),
  ];
  static const _interval = Duration(minutes: 5);

  final String workspaceId;
  final LocalStore _store;
  final SyncServer _server;
  final DateTime Function() _now;

  final ValueNotifier<SyncStatus> _status = ValueNotifier(
    const SyncStatus(SyncPhase.idle),
  );
  ValueListenable<SyncStatus> get status => _status;

  Timer? _next;
  Future<void>? _running;
  bool _again = false;
  bool _closed = false;
  int _failedRounds = 0;

  /// Syncs now: on opening the app, after a change, when the connection comes
  /// back, and from "Sync now". Calls during a round lead to one more round.
  Future<void> sync() {
    if (_closed) return Future.value();
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _rounds().whenComplete(() => _running = null);
  }

  /// Stops, and waits for a call that is under way. Can be called twice.
  Future<void> close() async {
    _closed = true;
    _next?.cancel();
    await _running;
  }

  Future<void> _rounds() async {
    do {
      _again = false;
      _next?.cancel();
      await _round();
    } while (_again && !_closed);
  }

  Future<void> _round() async {
    _set(SyncPhase.syncing);
    try {
      final allSent = await _send();
      await _fetch();
      if (allSent) {
        _failedRounds = 0;
        _set(SyncPhase.idle, synced: true);
        _schedule(_interval);
      } else {
        _fail();
      }
    } on NoConnection {
      _set(SyncPhase.offline);
      _schedule(_interval);
    } on SignInNeeded {
      _set(SyncPhase.signInNeeded);
    } on AccessEnded {
      _set(SyncPhase.accessEnded);
    } on ServerTrouble {
      _fail();
    }
  }

  void _fail() {
    _set(SyncPhase.trouble);
    _schedule(waits[_failedRounds.clamp(0, waits.length - 1)]);
    _failedRounds++;
  }

  /// Returns false when some changes could not be sent.
  Future<bool> _send() async {
    // After a failed round, changes go one by one, so that one that breaks the
    // server cannot hold back the others.
    final size = _failedRounds == 0 ? 50 : 1;
    final failed = <int>{};
    while (!_closed) {
      final batch = await _store.takeBatch(
        workspaceId,
        size: size,
        except: failed,
      );
      if (batch.isEmpty) break;
      try {
        final answers = await _server.push([
          for (final entry in batch) entry.toChange(),
        ]);
        final byKey = {for (final answer in answers) answer.key: answer};
        // An incomplete answer is a failed try, never a guess.
        if (batch.any((entry) => !byKey.containsKey(entry.key))) {
          throw const ServerTrouble();
        }
        for (final entry in batch) {
          await _store.takeAnswer(entry, byKey[entry.key]!);
        }
      } on ServerTrouble {
        await _store.countFailedTry(batch);
        failed.addAll([for (final entry in batch) entry.seq]);
      }
    }
    return failed.isEmpty;
  }

  Future<void> _fetch() async {
    for (final table in SyncTable.values) {
      var more = true;
      while (more && !_closed) {
        final position = await _store.position(workspaceId, table);
        final page = await _server.pull(workspaceId, table, position);
        if (page.until < position.since) {
          // The server moved to another database and its numbers started
          // again.
          await _store.forgetPosition(workspaceId, table);
          continue;
        }
        await _store.takePage(workspaceId, table, position, page);
        more = page.more;
      }
    }
  }

  void _schedule(Duration wait) {
    if (_closed) return;
    _next = Timer(wait, () => unawaited(sync()));
  }

  void _set(SyncPhase phase, {bool synced = false}) {
    if (_closed) return;
    _status.value = SyncStatus(
      phase,
      lastSyncedAt: synced ? _now() : _status.value.lastSyncedAt,
    );
  }
}
