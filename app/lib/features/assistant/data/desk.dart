import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/analytics/data/analytics.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Everything the assistant may look at, as it is on the device: what the
/// signed-in person can open, and nothing else.
@immutable
class Desk {
  const Desk({
    required this.s,
    required this.f,
    required this.books,
    required this.deals,
    required this.scores,
    required this.rules,
    required this.contacts,
    required this.tasks,
    required this.notes,
    required this.messages,
    required this.enrolments,
    required this.sequences,
    required this.automations,
    required this.approvals,
    required this.people,
    required this.autopilot,
    required this.me,
    required this.quietDays,
  });

  final Strings s;
  final Formats f;

  /// Leads, clients, papers, payments, projects, times and what was done.
  final Books books;
  final List<Deal> deals;
  final Map<String, LeadScore> scores;
  final ScoringRules rules;
  final List<Contact> contacts;
  final List<Task> tasks;
  final List<LeadNote> notes;
  final List<Message> messages;
  final List<Enrolment> enrolments;
  final List<Sequence> sequences;
  final List<Automation> automations;

  /// Those that wait.
  final List<Approval> approvals;

  /// Names of the team by account.
  final Map<String, String> people;

  /// Null without a connection.
  final MailSetup? autopilot;
  final String? me;
  final int quietDays;

  DateTime get now => books.now;
  DateTime get today => books.today;

  Deal? deal(String? id) => deals.where((d) => d.lead.id == id).firstOrNull;
  Client? client(String? id) =>
      books.clients.where((c) => c.id == id).firstOrNull;
  Paper? paper(String? id) => books.papers.where((p) => p.id == id).firstOrNull;
  Project? project(String? id) =>
      books.projects.where((p) => p.id == id).firstOrNull;
}

/// Whether the AI must not see a lead: its client asked for that, or its
/// board forbids it. The server checks it again.
bool closedToAi(MyLead lead) =>
    !lead.aiMayRead ||
    (lead.noAi ??
        SimpleReader.asksForNoAi(
          '${lead.title}\n${lead.captured ?? ''}\n${lead.description ?? ''}',
        ));

/// Null until everything is there.
final Provider<Desk?> deskProvider = Provider.autoDispose<Desk?>((ref) {
  final books = ref.watch(booksProvider).value;
  final workspace = ref.watch(myWorkspaceProvider).value;
  final contacts = ref.watch(contactsProvider);
  final tasks = ref.watch(tasksProvider);
  final notes = ref.watch(notesProvider);
  final messages = ref.watch(messagesProvider);
  final enrolments = ref.watch(enrolmentsProvider);
  final sequences = ref.watch(sequencesProvider);
  final automations = ref.watch(automationsProvider);
  final deals = ref.watch(dealsProvider);
  final scores = ref.watch(scoresProvider);
  final rules = ref.watch(scoreBasisProvider).rules;
  final approvals = ref.watch(questionsProvider);
  final team = ref.watch(teammatesProvider);
  final autopilot = ref.watch(mailSetupProvider).value;
  final me = ref.watch(meProvider);
  final lists = <AsyncValue<Object?>>[
    contacts, tasks, notes, messages, enrolments, sequences, automations, //
  ];
  if (books == null || workspace == null || lists.any((l) => !l.hasValue)) {
    return null;
  }
  return Desk(
    s: lookupStrings(const Locale('en')),
    f: ref.watch(myFormatsProvider),
    books: books,
    deals: deals,
    scores: scores,
    rules: rules,
    contacts: contacts.requireValue,
    tasks: tasks.requireValue,
    notes: notes.requireValue,
    messages: messages.requireValue,
    enrolments: enrolments.requireValue,
    sequences: sequences.requireValue,
    automations: automations.requireValue,
    approvals: approvals,
    people: {for (final p in team) p.id: p.name},
    autopilot: autopilot,
    me: me,
    quietDays: workspace.quietDays,
  );
});
