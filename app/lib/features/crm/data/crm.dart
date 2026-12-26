import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:tapish/core/design/components/status.dart' show LeadStage;
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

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

final StreamProvider<List<Client>> clientsProvider = _all(
  SyncTable.clients,
  Client.of,
);
final StreamProvider<List<Contact>> contactsProvider = _all(
  SyncTable.contacts,
  Contact.of,
);
final StreamProvider<List<Task>> tasksProvider = _all(SyncTable.tasks, Task.of);
final StreamProvider<List<LeadNote>> notesProvider = _all(
  SyncTable.notes,
  LeadNote.of,
);

/// Every lead with its score, its next step and its last activity.
final Provider<List<Deal>> dealsProvider = Provider.autoDispose<List<Deal>>((
  ref,
) {
  final leads = ref.watch(myLeadsProvider).value ?? const [];
  final scores = ref.watch(scoresProvider);
  final basis = ref.watch(scoreBasisProvider);
  final tasks = <String, List<Task>>{};
  for (final task in ref.watch(tasksProvider).value ?? const <Task>[]) {
    if (task.leadId case final lead?) (tasks[lead] ??= []).add(task);
  }
  final notes = <String, List<LeadNote>>{};
  for (final note in ref.watch(notesProvider).value ?? const <LeadNote>[]) {
    if (note.leadId case final lead?) (notes[lead] ??= []).add(note);
  }
  return [
    for (final lead in leads)
      Deal(
        lead: lead,
        score: (scores[lead.id] ?? basis.score(lead)).score,
        nextStep: nextStepOf(tasks[lead.id] ?? const []),
        activeAt: activityOf(
          lead,
          tasks[lead.id] ?? const [],
          notes[lead.id] ?? const [],
        ),
      ),
  ];
});

final ProviderFamily<List<Contact>, String> contactsOfProvider = Provider
    .autoDispose
    .family<List<Contact>, String>(
      (ref, client) => sortContacts([
        for (final contact
            in ref.watch(contactsProvider).value ?? const <Contact>[])
          if (contact.clientId == client) contact,
      ]),
    );

/// What a finished task leaves to do.
@immutable
class Finished {
  const Finished({required this.undo, this.next, this.asks = false});

  final Future<void> Function() undo;

  /// The task that is the lead's next step now.
  final Task? next;

  /// The lead has nothing planned any more, so the person is asked.
  final bool asks;
}

/// Changes to clients, people, tasks and the end of leads. All of them are
/// stored on the device first, so they work without a connection.
@immutable
class CrmChanges {
  const CrmChanges(
    this._device, {
    required this.timeZone,
    this.now = DateTime.now,
  });

  final Device _device;
  final DateTime Function() now;

  /// Of the workspace. A task with a time is meant there.
  final String timeZone;

  Map<String, Object?> _inZone(Map<String, Object?> task) => {
    ...task,
    if (task['due_at'] != null) 'time_zone': timeZone,
  };

  String get _time => now().toUtc().toIso8601String();

  Future<T> _do<T>(Future<T> Function(LocalStore store) work) =>
      _device.change(work);

  Future<List<Task>> _tasks(LocalStore store) async =>
      (await store.watch(_device.workspaceId, SyncTable.tasks).first)
          .map(Task.of)
          .toList();

  // Clients ------------------------------------------------------------------

  Future<String> addClient(
    Map<String, Object?> client, [
    Map<String, Object?>? contact,
  ]) => _do((store) async {
    final id = await store.insertRecord(
      _device.workspaceId,
      SyncTable.clients,
      client,
    );
    if (contact != null) {
      await store.insertRecord(_device.workspaceId, SyncTable.contacts, {
        ...contact,
        'client_id': id,
      });
    }
    return id;
  });

  Future<void> editClient(String id, Map<String, Object?> fields) =>
      _do((store) => store.updateRecord(SyncTable.clients, id, fields));

  Future<void> archiveClient(String id, {required bool on}) =>
      editClient(id, {'archived_at': on ? _time : null});

  Future<void> stopContact(String id, {required bool on}) =>
      editClient(id, {'do_not_contact_at': on ? _time : null});

  Future<void> removeClient(String id) =>
      _do((store) => store.deleteRecord(SyncTable.clients, id));

  Future<void> bringClientBack(String id) =>
      editClient(id, {'deleted_at': null});

  /// Exactly one person of a client is the primary one.
  Future<void> saveContact(
    String clientId,
    String? id,
    Map<String, Object?> fields,
    List<Contact> others,
  ) => _do((store) async {
    final rest = others.where((p) => p.id != id).toList();
    final primary = (fields['is_primary'] as bool? ?? false) || rest.isEmpty;
    if (primary) {
      for (final person in rest.where((p) => p.primary)) {
        await store.updateRecord(SyncTable.contacts, person.id, {
          'is_primary': false,
        });
      }
    }
    final all = {...fields, 'is_primary': primary};
    if (id == null) {
      await store.insertRecord(_device.workspaceId, SyncTable.contacts, {
        ...all,
        'client_id': clientId,
      });
    } else {
      await store.updateRecord(SyncTable.contacts, id, all);
    }
    if (!primary && !rest.any((p) => p.primary)) {
      await store.updateRecord(SyncTable.contacts, rest.first.id, {
        'is_primary': true,
      });
    }
  });

  Future<Future<void> Function()> removeContact(
    Contact contact,
    List<Contact> others,
  ) => _do((store) async {
    await store.deleteRecord(SyncTable.contacts, contact.id);
    final next = contact.primary
        ? others.where((p) => p.id != contact.id).firstOrNull
        : null;
    if (next != null) {
      await store.updateRecord(SyncTable.contacts, next.id, {
        'is_primary': true,
      });
    }
    return () => _do((store) async {
      await store.updateRecord(SyncTable.contacts, contact.id, {
        'deleted_at': null,
      });
      if (next != null) {
        await store.updateRecord(SyncTable.contacts, next.id, {
          'is_primary': false,
        });
      }
    });
  });

  // Tasks --------------------------------------------------------------------

  /// Puts the mark "Next step" on one open task of a lead and takes it off the
  /// others (Rule T2). Returns the task that has it now.
  Future<Task?> _mark(LocalStore store, String? lead, [String? wanted]) async {
    if (lead == null) return null;
    final open = [
      for (final task in await _tasks(store))
        if (task.leadId == lead && task.open) task,
    ];
    final chosen =
        open.where((t) => t.id == wanted).firstOrNull ?? nextStepOf(open);
    for (final task in open) {
      if (task.marked != (task.id == chosen?.id)) {
        await store.updateRecord(SyncTable.tasks, task.id, {
          'next_step': task.id == chosen?.id,
        });
      }
    }
    return chosen;
  }

  Future<String> addTask(Map<String, Object?> fields) => _do((store) async {
    final marked = fields['next_step'] as bool? ?? false;
    final id = await store.insertRecord(_device.workspaceId, SyncTable.tasks, {
      ..._inZone(fields),
      'next_step': false,
    });
    await _mark(store, fields['lead_id'] as String?, marked ? id : null);
    return id;
  });

  Future<void> editTask(Task task, Map<String, Object?> fields) =>
      _do((store) async {
        final marked = fields['next_step'];
        await store.updateRecord(SyncTable.tasks, task.id, {
          ..._inZone(fields),
          if (fields.containsKey('lead_id') && fields['lead_id'] != task.leadId)
            'next_step': false,
        });
        await _mark(
          store,
          fields.containsKey('lead_id')
              ? fields['lead_id'] as String?
              : task.leadId,
          marked == true ? task.id : null,
        );
        if (task.leadId != null &&
            fields.containsKey('lead_id') &&
            fields['lead_id'] != task.leadId) {
          await _mark(store, task.leadId);
        }
      });

  /// Marks a task done, makes the next one of its series, and moves the mark
  /// of the lead on.
  Future<Finished> finishTask(Task task, {bool leadIsOpen = true}) => _do((
    store,
  ) async {
    await store.updateRecord(SyncTable.tasks, task.id, {
      'done_at': _time,
      'next_step': false,
    });
    String? again;
    if (task.nextDay(now()) case final day?) {
      again = await store.insertRecord(_device.workspaceId, SyncTable.tasks, {
        for (final field in const [
          'title', 'notes', 'lead_id', 'client_id', 'due_at', //
          'time_zone', 'repeats', 'repeat_until', 'series_start', 'assigned_to',
        ])
          if (task.fields[field] != null) field: task.fields[field],
        'due_on': dayText(day),
        'next_step': false,
      });
    }
    final next = await _mark(store, task.leadId, task.marked ? again : null);
    return Finished(
      next: task.marked && again == null ? next : null,
      asks: task.leadId != null && next == null && leadIsOpen,
      undo: () => _do((store) async {
        if (again != null) {
          await store.deleteRecord(SyncTable.tasks, again);
        }
        await store.updateRecord(SyncTable.tasks, task.id, {'done_at': null});
        await _mark(store, task.leadId, task.marked ? task.id : null);
      }),
    );
  });

  Future<Future<void> Function()> removeTask(Task task) => _do((store) async {
    await store.deleteRecord(SyncTable.tasks, task.id);
    await _mark(store, task.leadId);
    return () => _do((store) async {
      await store.updateRecord(SyncTable.tasks, task.id, {'deleted_at': null});
      await _mark(store, task.leadId, task.marked ? task.id : null);
    });
  });

  // The pipeline -------------------------------------------------------------

  static const Set<LeadStage> _ended = {
    LeadStage.won, LeadStage.lost, LeadStage.dismissed, //
  };

  Map<String, Object?> _stage(LeadStage stage, String at) => {
    'stage': stage.name,
    'stage_at': at,
    'closed_at': _ended.contains(stage) ? at : null,
    if (stage != LeadStage.won) ...{'won_minor': null, 'won_currency': null},
    if (stage != LeadStage.lost) 'lost_reason': null,
    if (stage != LeadStage.won && stage != LeadStage.lost) 'close_note': '',
  };

  static Map<String, Object?> _endOf(MyLead lead) => {
    'stage': lead.stage.name,
    'stage_at': lead.stageAt.toUtc().toIso8601String(),
    'closed_at': lead.closedAt?.toUtc().toIso8601String(),
    'won_minor': lead.wonValue?.minor,
    'won_currency': lead.wonValue?.currency,
    'lost_reason': lead.lostReason,
    'close_note': lead.closeNote ?? '',
    'client_id': lead.clientId,
  };

  /// Returns what puts the lead back.
  Future<Future<void> Function()> move(MyLead lead, LeadStage stage) => _do((
    store,
  ) async {
    await store.updateRecord(SyncTable.leads, lead.id, _stage(stage, _time));
    return () => _do(
      (store) => store.updateRecord(SyncTable.leads, lead.id, _endOf(lead)),
    );
  });

  /// Rule P6: open tasks end with the lead, and are not counted as done.
  Future<Future<void> Function()> lose(
    MyLead lead, {
    required String reason,
    required String note,
  }) => _do((store) async {
    final at = _time;
    final open = [
      for (final task in await _tasks(store))
        if (task.leadId == lead.id && task.open) task,
    ];
    for (final task in open) {
      await store.updateRecord(SyncTable.tasks, task.id, {
        'done_at': at,
        'cancelled': 'leadLost',
        'next_step': false,
      });
    }
    await store.updateRecord(SyncTable.leads, lead.id, {
      ..._stage(LeadStage.lost, at),
      'lost_reason': reason,
      'close_note': note,
    });
    return () => _do((store) async {
      await store.updateRecord(SyncTable.leads, lead.id, _endOf(lead));
      for (final task in open) {
        await store.updateRecord(SyncTable.tasks, task.id, {
          'done_at': null,
          'cancelled': null,
        });
      }
      await _mark(store, lead.id, open.where((t) => t.marked).firstOrNull?.id);
    });
  });

  /// Rule P7: a won lead always has a client. Without [clientId] one is made.
  Future<({String clientId, Future<void> Function() undo})> win(
    MyLead lead, {
    required String workspaceCurrency,
    Money? value,
    String note = '',
    String? clientId,
    String? timeZone,
  }) => _do((store) async {
    var client = clientId;
    if (client == null) {
      final made = clientFromLead(
        lead,
        workspaceCurrency: workspaceCurrency,
        value: value,
        timeZone: timeZone,
      );
      client = await store.insertRecord(
        _device.workspaceId,
        SyncTable.clients,
        made.client,
      );
      if (made.contact case final contact?) {
        await store.insertRecord(_device.workspaceId, SyncTable.contacts, {
          ...contact,
          'client_id': client,
        });
      }
    } else {
      // A client that was put aside works with the person again.
      await store.updateRecord(SyncTable.clients, client, {
        'archived_at': null,
      });
    }
    await store.updateRecord(SyncTable.leads, lead.id, {
      ..._stage(LeadStage.won, _time),
      'won_minor': value?.minor,
      'won_currency': value?.currency,
      'close_note': note,
      'client_id': client,
    });
    final made = client;
    return (
      clientId: made,
      undo: () => _do((store) async {
        await store.updateRecord(SyncTable.leads, lead.id, _endOf(lead));
        if (clientId == null) {
          await store.deleteRecord(SyncTable.clients, made);
        }
      }),
    );
  });

  Future<void> snooze(String leadId, DateTime? until) => _do(
    (store) => store.updateRecord(SyncTable.leads, leadId, {
      'snoozed_until': until?.toUtc().toIso8601String(),
    }),
  );
}

/// Null until the workspace is open.
final Provider<CrmChanges?> crmChangesProvider =
    Provider.autoDispose<CrmChanges?>((ref) {
      final device = ref.watch(deviceProvider);
      final zone = ref.watch(
        myWorkspaceProvider.select((w) => w.value?.timeZone),
      );
      return device == null || zone == null
          ? null
          : CrmChanges(device, timeZone: zone);
    });
