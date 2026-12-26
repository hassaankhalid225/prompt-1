import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/status.dart' show LeadStage;
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/data/desk.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/assistant/presentation/assistant_words.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/compose.dart';
import 'package:tapish/features/mail/presentation/start_sequence.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/new_paper.dart';
import 'package:tapish/features/papers/domain/paper.dart' hide Json;
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Does what a card says, in the same way as doing it by hand. The person
/// pressed its button. Returns false when it did not work; nothing changed
/// then.
Future<bool> confirmCard(
  BuildContext context,
  WidgetRef ref,
  ChatCard card,
  Desk desk,
) async {
  final chats = ref.read(chatChangesProvider);
  final kind = card.kind;
  if (chats == null || kind == null) return false;
  if (isOutdated(card, desk)) {
    await chats.decide(card.id, CardState.outdated);
    return true;
  }
  final s = Strings.of(context);
  final router = GoRouter.of(context);
  final (values, about) = (card.values, card.about);
  final leadId = about?.kind == 'lead' ? about!.id : null;
  final clientId = about?.kind == 'client' ? about!.id : null;
  final deal = desk.deal(leadId);
  final crm = ref.read(crmChangesProvider);

  Future<void> done([String? result, Future<void> Function()? undo]) async {
    await chats.decide(card.id, CardState.done, result: result);
    if (undo == null || !context.mounted) return;
    showTapishSnack(
      context,
      s.cardChanged,
      action: s.undo,
      onAction: () async {
        await undo();
        await chats.decide(card.id, CardState.cancelled);
      },
    );
  }

  switch (kind) {
    case CardKind.task:
      if (crm == null) return false;
      final fields = {
        'title': values['title'],
        'notes': values['notes'] ?? '',
        'due_on': values['due_on'],
        'lead_id': leadId,
        'client_id': clientId,
        'project_id': ?(about?.kind == 'project' ? about!.id : null),
      };
      final id = await crm.addTask(fields);
      await done(id, () async {
        final task = (ref.read(tasksProvider).value ?? const <Task>[])
            .where((t) => t.id == id)
            .firstOrNull;
        if (task != null) await crm.removeTask(task);
      });
    case CardKind.editTask:
      final task = desk.tasks.firstWhere((t) => t.id == about!.id);
      if (crm == null) return false;
      final change = {
        for (final key in const ['title', 'due_on'])
          if (values.containsKey(key)) key: values[key],
      };
      final before = {for (final key in change.keys) key: task.fields[key]};
      if (change.isNotEmpty) await crm.editTask(task, change);
      Future<void> Function()? open;
      if (values['done'] == true && task.open) {
        open = (await crm.finishTask(task)).undo;
      } else if (values['done'] == false && !task.open) {
        await crm.editTask(task, {'done_at': null});
      }
      await done(null, () async {
        await open?.call();
        if (values['done'] == false) {
          await crm.editTask(task, {'done_at': task.fields['done_at']});
        }
        if (before.isNotEmpty) await crm.editTask(task, before);
      });
    case CardKind.note:
      final leads = ref.read(leadChangesProvider);
      if (leads == null) return false;
      final id = await leads.addNote(
        '${values['body']}',
        lead: leadId,
        client: clientId,
      );
      await done(id, () => leads.removeNote(id));
    case CardKind.stage:
      if (crm == null || deal == null) return false;
      final undo = await crm.move(
        deal.lead,
        LeadStage.values.byName('${values['stage']}'),
      );
      await done(null, undo);
    case CardKind.snooze:
      if (crm == null || deal == null) return false;
      final day = DateTime.parse('${values['until']}');
      await crm.snooze(leadId!, DateTime(day.year, day.month, day.day, 9));
      await done(null, () => crm.snooze(leadId, deal.lead.snoozedUntil));
    case CardKind.copy:
      try {
        await Clipboard.setData(ClipboardData(text: '${values['body']}'));
      } on PlatformException {
        return false;
      }
      await done();
    case CardKind.email:
      final mail = ref.read(mailChangesProvider);
      if (mail == null) return false;
      final (address, name) = _receiver(desk, leadId, clientId);
      final fields = {
        'lead_id': ?leadId,
        'client_id': ?clientId,
        'other_email': address,
        'other_name': name,
        'subject': values['subject'],
        'body': values['body'],
      };
      final id = await mail.add(fields);
      await done(id);
      if (!context.mounted) return true;
      await showCompose(
        context,
        draft: Message(id, {...fields, 'status': 'draft'}),
      );
    case CardKind.proposal:
      final device = ref.read(deviceProvider);
      if (device == null || leadId == null) return false;
      final held =
          (await device.store.watch(device.workspaceId, SyncTable.drafts).first)
            ..retainWhere((d) => d.id == leadId);
      final brief = Brief(
        (held.firstOrNull?.fields['brief'] as Map?)?.cast() ?? const {},
      );
      final points = [
        ...brief.points,
        for (final point in values['points'] as List? ?? const []) '$point',
      ];
      if (!context.mounted) return false;
      await ref.read(studioActionsProvider(leadId))?.save({
        'brief': brief.copyWith({
          'points': points.take(Brief.mostPoints).toList(),
        }).json,
      });
      await done();
      router.go(Routes.proposal(leadId));
    case CardKind.invoice:
      final papers = ref.read(paperChangesProvider);
      final settings = await ref.read(paperSettingsProvider.future);
      if (papers == null || settings == null) return false;
      final currency = '${values['currency']}';
      final id = await papers.add({
        'kind': PaperKind.invoice.name,
        'title': about?.title ?? '',
        'currency': currency,
        'client_id': ?values['client_id'],
        'project_id': ?(about?.kind == 'project' ? about!.id : null),
        'days': settings.days,
        'content': {
          ...startContent(PaperKind.invoice, settings, currency: currency),
          'items': [
            for (final line in (values['lines']! as List).cast<Json>())
              {'id': newId(), ...line, 'details': ''},
          ],
        },
      });
      await done(id);
      router.go(Routes.paperOf(PaperKind.invoice, id));
    case CardKind.sequence:
      await done();
      if (!context.mounted) return true;
      await showStartSequence(
        context,
        name: about!.title,
        leadId: leadId,
        clientId: clientId,
        sequenceId: '${values['sequence_id']}',
      );
    case CardKind.automation:
      final changes = ref.read(automationChangesProvider);
      if (changes == null) return false;
      final id = await changes.add({
        for (final key in const ['name', 'trigger', 'conditions', 'steps'])
          key: values[key],
        'is_on': false,
      });
      await done(id);
  }
  return true;
}

/// A saved contact, never an address from a text.
(String, String) _receiver(Desk desk, String? leadId, String? clientId) {
  final lead = desk.deal(leadId)?.lead;
  if (lead?.email case final email?) return (email, lead!.clientName ?? '');
  final id = clientId ?? lead?.clientId;
  final people = [
    for (final c in desk.contacts)
      if (c.clientId == id && c.email != null) c,
  ]..sort((a, b) => (b.primary ? 1 : 0) - (a.primary ? 1 : 0));
  return people.isEmpty ? ('', '') : (people.first.email!, people.first.name);
}
