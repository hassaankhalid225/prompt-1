import 'package:tapish/core/design/components/status.dart' show LeadStage;
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/assistant/data/desk.dart';
import 'package:tapish/features/assistant/data/look_up.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/automation/domain/automation.dart'
    show ActionKind, ConditionField, StartKind;
import 'package:tapish/features/automation/presentation/automation_words.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/crm/domain/task.dart' show dayText;
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Where a record is in the app. Null when it is not here any more.
String? placeOf(About about, Desk desk) => switch (about.kind) {
  'report' => about.id.startsWith(Routes.analytics) ? about.id : null,
  'activity' => Routes.activity,
  'approval' => Routes.today,
  'lead' => desk.deal(about.id) == null ? null : Routes.myLead(about.id),
  'client' => desk.client(about.id) == null ? null : Routes.client(about.id),
  'project' => desk.project(about.id) == null ? null : Routes.project(about.id),
  'paper' => switch (desk.paper(about.id)) {
    final paper? => Routes.paper(paper),
    _ => null,
  },
  'task' => switch (desk.tasks.where((t) => t.id == about.id).firstOrNull) {
    null => null,
    final t when t.leadId != null => Routes.myLead(t.leadId!),
    final t when t.clientId != null => Routes.client(t.clientId!),
    final t when t.projectId != null => Routes.project(t.projectId!),
    _ => Routes.tasks,
  },
  'message' => switch (desk.messages
      .where((m) => m.id == about.id)
      .firstOrNull) {
    null => null,
    final m when m.leadId != null => Routes.myLead(m.leadId!),
    final m when m.clientId != null => Routes.client(m.clientId!),
    _ => Routes.today,
  },
  'automation' => switch (desk.automations
      .where((a) => a.id == about.id)
      .firstOrNull) {
    null => null,
    final a when a.builtIn != null => Routes.automations,
    final a => Routes.automation(a.id),
  },
  'sequence' =>
    desk.sequences.any((q) => q.id == about.id)
        ? Routes.sequence(about.id)
        : null,
  _ => null,
};

/// The record a screen opened the assistant from.
About? aboutFrom(String? kind, String? id, Desk desk) {
  if (kind == null || id == null) return null;
  final records = LookUp(desk).record(About(kind, id, ''))['records']! as List;
  return records.isEmpty ? null : About.of(records.first);
}

String usedWords(Strings s, List<About> used) {
  final counts = <String, int>{};
  for (final about in used) {
    counts[about.kind] = (counts[about.kind] ?? 0) + 1;
  }
  return s.astUsed(
    [
      for (final MapEntry(:key, value: n) in counts.entries)
        switch (key) {
          'lead' => s.astLeads(n),
          'client' => s.astClients(n),
          'paper' => s.astPapers(n),
          'task' => s.astTasks(n),
          'project' => s.astProjects(n),
          'report' => s.astReports(n),
          _ => s.astEntries(n),
        },
    ].join(', '),
  );
}

String groupName(Strings s, String kind) => switch (kind) {
  'lead' => s.leads,
  'client' => s.clients,
  'paper' => s.documentsPlace,
  'task' => s.tasks,
  'project' => s.projectsPlace,
  'report' => s.astReportsName,
  'automation' || 'sequence' => s.automations,
  _ => s.doneForYou,
};

TapishIconData kindIcon(String kind) => switch (kind) {
  'lead' => TapishIcons.leads,
  'client' => TapishIcons.clients,
  'paper' => TapishIcons.contracts,
  'task' => TapishIcons.check,
  'project' => TapishIcons.projects,
  'report' => TapishIcons.analytics,
  'message' => TapishIcons.mail,
  _ => TapishIcons.automations,
};

String lookingWords(Strings s, String? lookup) => switch (lookup) {
  'find_leads' => s.astLookLeads,
  'find_clients' => s.astLookClients,
  'find_documents' => s.astLookPapers,
  'find_invoices' => s.astLookInvoices,
  'find_tasks' => s.astLookTasks,
  'find_projects' => s.astLookProjects,
  'get_numbers' => s.astLookNumbers,
  'find_activity' || 'find_waiting' || 'find_automations' => s.astLookActivity,
  _ => s.astLookRecord,
};

/// The questions of an empty conversation.
List<String> firstPrompts(Strings s, About? about) => [
  switch (about?.kind) {
    'lead' => s.astAskLead,
    'client' => s.astAskClient,
    'paper' => s.astAskPaper,
    'project' => s.astAskProject,
    'activity' || 'approval' || 'message' => s.astAskWhy,
    _ => s.astAskFollow,
  },
  s.astAskSources,
  s.astAskReminder,
  s.astAskHot,
  s.astAskOwed,
  s.astAskDone,
];

/// Why there is no answer, and whether asking again can help.
(String, bool) noAnswer(Strings s, String problem) => switch (problem) {
  'timed_out' => (s.astTimedOut, true),
  'lost' => (s.astLost, true),
  'refused' => (s.astRefused, false),
  'cancelled' => (s.astCancelled, true),
  'busy' => (s.astBusy, true),
  'too_fast' => (s.astTooFast, true),
  'full' => (s.astFull, false),
  'no_permission' => (s.astNoAccess, false),
  'too_long' => (s.astShorten, false),
  'off_workspace' || 'off_person' => (s.astNeedsAi, false),
  _ => (s.astUnavailable, true),
};

/// Why nothing can be asked this month or now.
String? askingStops(Strings s, Formats f, AiState ai) => switch (ai.blocked) {
  'paused' => s.aiPaused,
  'budget' => s.aiBudget(f.day(ai.resets.toLocal())),
  'product_budget' => s.aiProductBudget,
  'outage' => s.aiOutage,
  _ => null,
};

String limitCard(
  Strings s,
  Formats f,
  AiState ai,
  int most, {
  required bool manages,
}) {
  final day = f.day(ai.resets.toLocal());
  final n = f.integer(most);
  return switch (PlanName.parse(ai.plan)) {
    PlanName.team =>
      manages ? s.astLimitTeam(n, day) : s.astLimitMember(n, day),
    PlanName.pro => s.astLimitPro(n, day),
    _ => s.astLimitFree(n, day),
  };
}

// Cards ------------------------------------------------------------------------

String stageName(Strings s, Object? stage) =>
    LeadStage.values.asNameMap()[stage]?.word(s) ?? '';

String cardTitle(Strings s, Formats f, ChatCard card) => switch (card.kind) {
  CardKind.task => s.cardTask,
  CardKind.editTask => s.cardEditTask,
  CardKind.note => s.cardNote,
  CardKind.stage => s.cardStage(stageName(s, card.values['stage'])),
  CardKind.snooze => s.cardSnooze(dayOf(f, card.values['until'])),
  CardKind.email => s.cardEmail,
  CardKind.copy => s.cardCopy,
  CardKind.proposal => s.cardProposal,
  CardKind.invoice => s.cardInvoice,
  CardKind.sequence => s.cardSequence,
  CardKind.automation => s.cardAutomation,
  null => '',
};

String cardButton(Strings s, CardKind kind) => switch (kind) {
  CardKind.task => s.cardTaskDo,
  CardKind.editTask => s.cardEditTaskDo,
  CardKind.note => s.cardNoteDo,
  CardKind.stage => s.cardStageDo,
  CardKind.snooze => s.cardSnoozeDo,
  CardKind.email => s.cardEmailDo,
  CardKind.copy => s.cardCopyDo,
  CardKind.proposal => s.cardProposalDo,
  CardKind.invoice => s.cardInvoiceDo,
  CardKind.sequence => s.cardSequenceDo,
  CardKind.automation => s.cardAutomationDo,
};

String cardDone(Strings s, CardKind kind) => switch (kind) {
  CardKind.email => s.cardEmailDone,
  CardKind.copy => s.copied,
  CardKind.proposal => s.cardProposalDone,
  CardKind.invoice => s.cardInvoiceDone,
  CardKind.sequence => s.cardSequenceDone,
  CardKind.automation => s.cardAutomationDone,
  _ => s.cardChanged,
};

String dayOf(Formats f, Object? day) => switch (DateTime.tryParse('$day')) {
  final day? => f.day(day),
  _ => '',
};

typedef CardLine = ({String name, String? before, String now});

/// What a card would write, with the value now where it changes one.
List<CardLine> cardLines(Strings s, Formats f, ChatCard card, Desk? desk) {
  final (values, before) = (card.values, card.before);
  CardLine line(String name, Object? now, {Object? was, bool changes = false}) {
    String said(Object? value) =>
        value == null || value == '' ? s.cardNothing : '$value';
    return (name: name, before: changes ? said(was) : null, now: said(now));
  }

  String? day(Object? value) => value == null ? null : dayOf(f, value);
  String yes(Object? value) => value == true ? s.cardYes : s.cardNo;
  return switch (card.kind) {
    CardKind.task => [
      line(s.cardTaskField, values['title']),
      if (values['due_on'] != null) line(s.dueDate, day(values['due_on'])),
      if (values['notes'] case final notes?) line(s.notes, notes),
    ],
    CardKind.editTask => [
      if (values.containsKey('title'))
        line(
          s.cardTaskField,
          values['title'],
          was: before['title'],
          changes: true,
        ),
      if (values.containsKey('due_on'))
        line(
          s.dueDate,
          day(values['due_on']),
          was: day(before['due_on']),
          changes: true,
        ),
      if (values.containsKey('done'))
        line(
          s.cardDoneField,
          yes(values['done']),
          was: yes(before['done']),
          changes: true,
        ),
    ],
    CardKind.note => [line(s.cardNoteField, values['body'])],
    CardKind.stage => [
      line(
        s.cardStageField,
        stageName(s, values['stage']),
        was: stageName(s, before['stage']),
        changes: true,
      ),
    ],
    CardKind.snooze => [line(s.cardBack, day(values['until']))],
    CardKind.email => [
      line(s.cardSubjectField, values['subject']),
      line(s.cardText, values['body']),
    ],
    CardKind.copy => [line(s.cardText, values['body'])],
    CardKind.proposal => [
      line(
        s.cardPoints,
        (values['points'] as List? ?? const []).map((p) => '· $p').join('\n'),
      ),
    ],
    CardKind.invoice => [
      for (final item in (values['lines'] as List? ?? const []).cast<Json>())
        line(
          '${item['name']}',
          s.cardLine(
            _quantity(item['qty'], f),
            f.money(
              Money((item['price']! as num).toInt(), '${values['currency']}'),
            ),
          ),
        ),
    ],
    CardKind.sequence => [line(s.cardSequenceField, values['name'])],
    CardKind.automation => [
      line(s.nameWord, values['name']),
      line(s.autoWhen, _start(s, values['trigger'])),
      line(s.cardOnlyIf, switch (values['conditions']) {
        final List<Object?> all when all.isNotEmpty =>
          all.map((c) => _condition(s, c! as Json)).join('\n'),
        _ => s.cardAlways,
      }),
      line(
        s.cardThen,
        [
          for (final (i, step)
              in (values['steps'] as List? ?? const []).cast<Json>().indexed)
            '${i + 1}. ${_step(s, step, desk)}',
        ].join('\n'),
      ),
    ],
    null => const [],
  };
}

String _quantity(Object? thousandths, Formats f) {
  final n = (thousandths as num?)?.toInt() ?? 0;
  final rest = '${n % 1000}'.padLeft(3, '0').replaceFirst(RegExp(r'0+$'), '');
  return '${f.integer(n ~/ 1000)}'
      '${rest.isEmpty ? '' : '${f.number.point}$rest'}';
}

String _start(Strings s, Object? trigger) {
  final json = trigger as Json? ?? const {};
  return [
    StartKind.values.asNameMap()[json['kind']]?.word(s) ?? '',
    if (json['band'] case final String band) bandWord(s, band),
    if (json['to'] case final String stage) stageName(s, stage),
    if (json['days'] case final num days) s.wholeDays(days.toInt()),
  ].join(', ');
}

String _condition(Strings s, Json condition) {
  final field = ConditionField.values.asNameMap()[condition['field']];
  return field == null
      ? ''
      : '${field.word(s)}: '
            '${[for (final v in condition['in'] as List? ?? const []) //
            field.valueWord(s, '$v')].join(', ')}';
}

String _step(Strings s, Json step, Desk? desk) {
  final name = ActionKind.values.asNameMap()[step['kind']]?.word(s) ?? '';
  final more = switch (step['kind']) {
    'wait' => s.wholeDays((step['days'] as num?)?.toInt() ?? 0),
    'stage' => stageName(s, step['to']),
    'onlyIf' => stageName(s, step['stage']),
    'sequence' =>
      desk?.sequences
              .where((q) => q.id == step['sequence'])
              .firstOrNull
              ?.name ??
          '',
    _ => '${step['title'] ?? step['text'] ?? step['tag'] ?? ''}',
  };
  return more.isEmpty ? name : '$name: $more';
}

/// Effects that are known before.
List<String> cardAlso(Strings s, ChatCard card, Desk? desk) =>
    switch (card.kind) {
      CardKind.stage => [
        for (final a in desk?.automations ?? const <Never>[])
          if (a.isOn &&
              a.start == StartKind.stageChanged &&
              a.trigger['to'] == card.values['stage'])
            s.alsoRuns(builtInWords(s, a).$1),
      ],
      CardKind.email => [s.alsoEmail],
      CardKind.copy => [s.alsoCopy],
      CardKind.proposal => [s.alsoProposal],
      CardKind.invoice => [s.alsoInvoice],
      CardKind.sequence => [s.alsoSequence],
      CardKind.automation => [s.alsoAutomation, s.alsoAutomationSafe],
      _ => const [],
    };

/// The record changed after the card was made.
bool isOutdated(ChatCard card, Desk desk) {
  final about = card.about;
  switch (card.kind) {
    case CardKind.stage:
      return desk.deal(about?.id)?.lead.stage.name != card.before['stage'];
    case CardKind.editTask:
      final task = desk.tasks.where((t) => t.id == about?.id).firstOrNull;
      if (task == null) return true;
      final now = {
        'title': task.title,
        'due_on': task.day == null ? null : dayText(task.day!),
        'done': !task.open,
      };
      return card.before.entries.any((e) => now[e.key] != e.value);
    case CardKind.sequence:
      return !desk.sequences.any((q) => q.id == card.values['sequence_id']) ||
          placeOf(about!, desk) == null;
    case _:
      return about != null && placeOf(about, desk) == null;
  }
}
