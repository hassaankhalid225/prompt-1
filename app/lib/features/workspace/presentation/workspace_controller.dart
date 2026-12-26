import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/workspace/data/workspace_copy.dart';
import 'package:tapish/features/workspace/data/workspace_repository.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

/// Null in a build without a server. Set in main().
final rowServerProvider = Provider<RowServer?>((ref) => null);

/// The name of the time zone of this device.
Future<String> deviceZone() async {
  try {
    return (await FlutterTimezone.getLocalTimezone()).identifier;
  } on PlatformException {
    return 'UTC';
  } on MissingPluginException {
    return 'UTC';
  }
}

/// The zone in which this device shows times.
final deviceZoneProvider = FutureProvider<String>((ref) => deviceZone());

final devicePlaceProvider = FutureProvider<DevicePlace>((ref) async {
  final country = PlatformDispatcher.instance.locale.countryCode;
  final zone = await deviceZone();
  return (
    timeZone: zone,
    country: country != null && RegExp(r'^[A-Z]{2}$').hasMatch(country)
        ? country
        : null,
  );
});

/// Whether a screen of the signed-in app has asked for the workspace. What
/// stands around every screen must not be the first to ask: opening makes a
/// workspace for a new person, and an invited one is to have none before they
/// answered.
class WorkspaceWantedNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(accountProvider);
    return false;
  }

  void wanted() => state = true;
}

final workspaceWantedProvider = NotifierProvider<WorkspaceWantedNotifier, bool>(
  WorkspaceWantedNotifier.new,
);

/// The workspace that was closed to the person while it was open.
class LostWorkspaceNotifier extends Notifier<({String id, String name})?> {
  @override
  ({String id, String name})? build() => null;

  void say(MyWorkspace workspace) =>
      state = (id: workspace.id, name: workspace.name);
}

final lostWorkspaceProvider =
    NotifierProvider<LostWorkspaceNotifier, ({String id, String name})?>(
      LostWorkspaceNotifier.new,
    );

/// The open workspace. Each change is stored on the server first and shown
/// then; a change that fails throws its SyncFailure and changes nothing.
class MyWorkspaceNotifier extends AsyncNotifier<MyWorkspace> {
  Future<void> _last = Future.value();
  late WorkspaceCopy _copy;

  /// The one the person chose. Null until the device or the server says.
  String? _wanted;

  WorkspaceRepository get _repository =>
      WorkspaceRepository(ref.read(rowServerProvider)!);

  @override
  Future<MyWorkspace> build() async {
    final account = ref.watch(accountProvider);
    if (account == null) throw const SignInNeeded();
    // Not while this provider is being built.
    scheduleMicrotask(() {
      if (ref.mounted) ref.read(workspaceWantedProvider.notifier).wanted();
    });
    final place = await ref.watch(devicePlaceProvider.future);
    final copy = _copy = WorkspaceCopy(
      ref.read(preferencesProvider),
      account.id,
    );
    _wanted = null;
    listenSelf((_, next) {
      if (next case AsyncData(:final value)) copy.keep(value);
    });
    final kept = copy.read();
    if (kept == null) return await _repository.open(account, place);
    // The app opens at once with what the device kept, with or without a
    // connection. The server's answer takes its place.
    ref.listen(onlineProvider, (before, now) {
      if ((now.value ?? false) && before?.value == false) {
        unawaited(_refresh(account, place));
      }
    });
    unawaited(_refresh(account, place));
    return kept;
  }

  /// Opens another workspace of the person. Without a connection only one that
  /// this device has open before; else it throws [NoConnection].
  Future<void> switchTo(String id) => _change((now) async {
    if (now.id == id) return (now, null);
    final account = ref.read(accountProvider)!;
    final place = await ref.read(devicePlaceProvider.future);
    MyWorkspace next;
    try {
      next = await _repository.open(account, place, wanted: id);
    } on NoConnection {
      final kept = _copy.read(id);
      if (kept == null) rethrow;
      next = kept;
    }
    if (next.id != id) throw const AccessEnded();
    _wanted = id;
    return (next, null);
  });

  /// Makes one more workspace and opens it.
  Future<void> create(
    String name, {
    required String currency,
    required bool team,
  }) async {
    final id = await _repository.create(
      ref.read(accountProvider)!,
      await ref.read(devicePlaceProvider.future),
      name,
      currency: currency,
      team: team,
    );
    await switchTo(id);
  }

  /// Asks the server again: a role changed, or access ended. Opens another
  /// workspace when this one is closed to the person.
  Future<void> again() async => await _refresh(
    ref.read(accountProvider)!,
    await ref.read(devicePlaceProvider.future),
  );

  Future<void> _refresh(Account account, DevicePlace place) async {
    try {
      await future;
      final lost = await _change((now) async {
        final fresh = await _repository.open(
          account,
          place,
          wanted: _wanted ?? now.id,
        );
        final same = ref.read(accountProvider)?.id == account.id;
        if (!same) return (now, null);
        return (fresh, fresh.id == now.id ? null : now);
      });
      if (lost == null) return;
      // Said once the other workspace is open: what is left of this one is
      // then removed from the device.
      _wanted = null;
      await _copy.forget(lost.id);
      ref.read(lostWorkspaceProvider.notifier).say(lost);
    } on SyncFailure catch (failure, stack) {
      if (failure is NoConnection || failure is ServerTrouble) return;
      if (ref.read(accountProvider)?.id != account.id) return;
      state = AsyncError(failure, stack);
    }
  }

  /// One change after the other, so that two quick saves of one field cannot
  /// arrive in the wrong order or make two entries.
  Future<T> _change<T>(
    Future<(MyWorkspace, T)> Function(MyWorkspace now) change,
  ) {
    final done = Completer<T>();
    _last = _last.then((_) async {
      try {
        final (changed, result) = await change(state.requireValue);
        state = AsyncData(changed);
        done.complete(result);
      } on Object catch (failure, stack) {
        done.completeError(failure, stack);
      }
    });
    return done.future;
  }

  Future<void> setAccountName(String name) => _change((now) async {
    final account = ref.read(accountProvider)!;
    await _repository.saveAccount(account.id, {'name': name});
    var next = now.copyWith(person: {'name': name});
    // The workspace of someone on their own carries their name, until it was
    // given another one.
    final given = WorkspaceName.startingFrom(now.accountName, account.email);
    if (now.role == MemberRole.owner && !now.withTeam && now.name == given) {
      final fields = {'name': WorkspaceName.startingFrom(name, account.email)};
      await _repository.saveWorkspace(now.id, fields);
      next = next.copyWith(workspace: fields);
    }
    return (next, null);
  });

  Future<void> setPerson(Map<String, Object?> fields) => _change((now) async {
    await _repository.saveAccount(ref.read(accountProvider)!.id, fields);
    return (now.copyWith(person: fields), null);
  });

  Future<void> setWorkspace(Map<String, Object?> fields) =>
      _change((now) async {
        await _repository.saveWorkspace(now.id, fields);
        return (now.copyWith(workspace: fields), null);
      });

  /// The chance to win of one stage. The other stages keep theirs.
  Future<void> setChance(String stage, int? percent) => _change((now) async {
    final chances = {...now.stageChances};
    percent == null ? chances.remove(stage) : chances[stage] = percent;
    await _repository.saveWorkspace(now.id, {'stage_chances': chances});
    return (now.copyWith(workspace: {'stage_chances': chances}), null);
  });

  /// Saves new scoring rules as the next version. When somebody saved one in
  /// the meantime it throws [ValueRefused] and takes theirs over.
  Future<void> setRules(ScoringRules rules) => _change((now) async {
    final version = now.rulesVersion + 1;
    final row = rules.toJson();
    await _repository.saveRules(now.id, version, row);
    return (now.copyWith(savedRules: row, rulesVersion: version), null);
  });

  Future<void> takeRules() => _change((now) async {
    final latest = (await _repository.rulesHistory(now.id)).firstOrNull;
    if (latest == null) return (now, null);
    return (
      now.copyWith(
        savedRules: latest['rules']! as Map<String, Object?>,
        rulesVersion: latest['version']! as int,
      ),
      null,
    );
  });

  Future<List<Map<String, Object?>>> rulesHistory() =>
      _repository.rulesHistory(state.requireValue.id);

  Future<void> setGoals(Map<String, Object?> fields) => _change((now) async {
    await _repository.saveGoals(now.id, fields);
    return (now.copyWith(goals: fields), null);
  });

  Future<void> setIncomeGoal(Money? goal) => setGoals({
    'income_minor': goal?.minor,
    'income_currency': goal?.currency,
  });

  /// Sets the only entry of a group, or empties the group.
  Future<void> setFact(FactKind kind, Map<String, Object?>? fields) =>
      _change((now) async {
        final held = now.fact(kind);
        if (held == null) {
          if (fields == null) return (now, null);
          final fact = await _repository.addFact(now.id, kind, fields, 0);
          return (now.copyWith(facts: [...now.facts, fact]), null);
        }
        if (fields == null) {
          await _repository.removeFact(held.id, removed: true);
          return (_without(now, held), null);
        }
        final all = {...held.fields, ...fields};
        await _repository.saveFact(held.id, all);
        final facts = [
          for (final fact in now.facts)
            if (fact.id == held.id) Fact(held.id, kind, all) else fact,
        ];
        return (now.copyWith(facts: facts), null);
      });

  /// Returns the id of the entry.
  Future<String> addFact(FactKind kind, Map<String, Object?> fields) =>
      _change((now) async {
        final fact = await _repository.addFact(
          now.id,
          kind,
          fields,
          now.all(kind).length,
        );
        return (now.copyWith(facts: [...now.facts, fact]), fact.id);
      });

  Future<void> editFact(Fact fact, Map<String, Object?> fields) => _change((
    now,
  ) async {
    await _repository.saveFact(fact.id, fields);
    return (
      now.copyWith(
        facts: [
          for (final held in now.facts)
            if (held.id == fact.id) Fact(fact.id, fact.kind, fields) else held,
        ],
      ),
      null,
    );
  });

  /// Removes an entry and returns what puts it back in its place.
  Future<Future<void> Function()> removeFact(Fact fact) => _change((now) async {
    final at = now.facts.indexWhere((f) => f.id == fact.id);
    await _repository.removeFact(fact.id, removed: true);
    Future<void> undo() => _change((now) async {
      await _repository.removeFact(fact.id, removed: false);
      final facts = [...now.facts]..insert(at.clamp(0, now.facts.length), fact);
      return (now.copyWith(facts: facts), null);
    });
    return (_without(now, fact), undo);
  });

  static MyWorkspace _without(MyWorkspace now, Fact fact) => now.copyWith(
    facts: [
      for (final f in now.facts)
        if (f.id != fact.id) f,
    ],
  );

  Future<void> setSample(String name, String? body) => _change((now) async {
    final held = now.sample;
    if (held == null) {
      if (body == null) return (now, null);
      final sample = await _repository.addSample(now.id, name, body);
      return (now.copyWith(sample: () => sample), null);
    }
    await _repository.saveSample(held.id, body);
    final next = body == null ? null : (id: held.id, body: body);
    return (now.copyWith(sample: () => next), null);
  });

  /// Marks a step as passed. The last one ends the setup.
  Future<void> passStep(SetupStep step) => _change((now) async {
    final fields = {
      step.column: now.isDone(step) ? 'done' : 'skipped',
      if (step == SetupStep.values.last && now.setup['finished_at'] == null)
        'finished_at': _now(),
    };
    await _repository.saveSetup(now.id, fields);
    return (now.copyWith(setup: fields), null);
  });

  /// Leaves the setup. That always works; when it cannot be stored, the steps
  /// are offered once more at the next start.
  Future<void> skipSetup() async {
    final now = state.value;
    if (now == null) return;
    final fields = {'setup_skipped_at': _now()};
    state = AsyncData(now.copyWith(setup: fields));
    try {
      await _change((now) async {
        await _repository.saveSetup(now.id, fields);
        return (now, null);
      });
    } on SyncFailure {
      // Said above.
    }
  }

  static String _now() => DateTime.now().toUtc().toIso8601String();
}

/// How the signed-in person reads dates and numbers.
final myFormatsProvider = Provider<Formats>(
  (ref) =>
      ref.watch(accountProvider) == null || !ref.watch(workspaceWantedProvider)
      ? const Formats()
      : ref.watch(myWorkspaceProvider.select((w) => w.value?.formats)) ??
            const Formats(),
);

final myWorkspaceProvider =
    AsyncNotifierProvider<MyWorkspaceNotifier, MyWorkspace>(
      MyWorkspaceNotifier.new,
    );
