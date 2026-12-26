import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/projects/presentation/projects_screen.dart';
import 'package:tapish/features/search/domain/search.dart';
import 'package:tapish/features/support/domain/articles.g.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Commands that are not an address.
abstract final class Command {
  static const newLead = ':lead';
  static const theme = ':theme';
  static const keys = ':keys';
  static const workspaces = ':workspaces';
}

/// What the person may see and open.
typedef Rights = ({
  bool manages,
  bool demo,
  bool assistant,
  bool helped,
  bool moreWorkspaces,
});

String foundWord(Strings s, FoundKind kind) => switch (kind) {
  FoundKind.command => s.commandsWord,
  FoundKind.lead => s.leads,
  FoundKind.client => s.clients,
  FoundKind.proposal => s.proposalsTab,
  FoundKind.contract => s.contractsTab,
  FoundKind.invoice => s.invoicesTab,
  FoundKind.project => s.projectsPlace,
  FoundKind.note => s.notes,
  FoundKind.article => s.foundArticles,
  FoundKind.setting => s.settings,
};

TapishIconData foundIcon(FoundKind kind) => switch (kind) {
  FoundKind.command => TapishIcons.arrowEnd,
  FoundKind.lead => TapishIcons.leads,
  FoundKind.client => TapishIcons.clients,
  FoundKind.proposal => TapishIcons.proposals,
  FoundKind.contract => TapishIcons.contracts,
  FoundKind.invoice => TapishIcons.receipt,
  FoundKind.project => TapishIcons.projects,
  FoundKind.note => TapishIcons.edit,
  FoundKind.article => TapishIcons.help,
  FoundKind.setting => TapishIcons.settings,
};

/// The commands and places of SRCH-01. None sends, deletes or changes a
/// record.
List<Entry> commandEntries(Strings s, Rights may) {
  Entry command(String title, String path, [List<String> names = const []]) =>
      Entry(kind: FoundKind.command, title: title, path: path, names: names);
  Entry place(String name, String path) => command(s.goTo(name), path, [name]);
  return [
    command(s.commandLead, Command.newLead),
    command(s.pasteLead, Routes.pasteLead),
    command(s.typeLead, Routes.newLead),
    command(s.commandInvoice, Routes.newPaper(PaperKind.invoice)),
    command(s.commandProposal, Routes.newPaper(PaperKind.proposal)),
    command(s.commandProject, Routes.newProject()),
    command(s.commandImport, Routes.importLeads),
    command(s.commandTheme, Command.theme, [s.themeDark, s.themeLight]),
    command(s.keysTitle, Command.keys),
    if (may.moreWorkspaces) command(s.commandWorkspace, Command.workspaces),
    place(s.today, Routes.today),
    place(s.leads, Routes.myLeads),
    place(s.pipeline, Routes.pipeline),
    place(s.moneyPlace, Routes.money),
    place(s.clients, Routes.clients),
    place(s.documentsPlace, Routes.documents),
    place(s.projectsPlace, Routes.projects),
    place(s.timePlace, Routes.time),
    place(s.tasks, Routes.tasks),
    place(s.calendar, Routes.calendar),
    place(s.analytics, Routes.analytics),
    if (may.assistant) place(s.assistant, Routes.assistant),
    place(s.automations, Routes.automations),
    place(s.notifications, Routes.notices),
    place(s.settings, Routes.settings),
  ];
}

/// Every page of the settings, with words that people type for it.
List<Entry> settingEntries(Strings s, Rights may) {
  Entry page(String title, String path, String words) =>
      Entry(kind: FoundKind.setting, title: title, path: path, short: [words]);
  return [
    if (!may.demo) ...[
      page(s.account, Routes.account, 'name email address delete'),
      page(s.changeEmail, Routes.changeEmail, 'email address new'),
      page(s.security, Routes.security, 'password devices sign out sessions'),
      page(s.twoStep, Routes.security, 'two-step 2fa authenticator recovery'),
      page(s.sync, Routes.sync, 'offline changes'),
    ],
    page(s.regionFormats, Routes.region, 'date time number currency zone week'),
    page(s.appearance, Routes.appearance, 'theme dark light text shortcuts'),
    page(s.notifications, Routes.alerts, 'push email slack telegram quiet'),
    page(s.profile, Routes.profile, 'skills services rates results'),
    page(s.waysTitle, Routes.capture, 'forms webhook email spreadsheet boards'),
    page(s.mailSettings, Routes.mail, 'signature sending autopilot follow-ups'),
    page(s.calendars, Routes.calendars, 'google outlook apple ical busy'),
    page(s.bookingSettings, Routes.bookingPage, 'meetings hours availability'),
    page(s.templates, Routes.templates, 'snippets proposals emails'),
    page(s.aiSettings, Routes.ai, 'ai artificial intelligence'),
    if (may.manages) ...[
      page(s.scoringRules, Routes.scoring, 'score heat budget'),
      page(s.pipelineSettings, Routes.pipelineSettings, 'stages lost reasons'),
      page(s.apiTitle, Routes.api, 'keys zapier make developers'),
      page(s.paperSettings, Routes.paperSettings, 'invoice number tax bank'),
      page(s.workspaceDetails, Routes.workspace, 'business name logo'),
    ],
    if (!may.demo) ...[
      page(s.team, Routes.team, 'members invite people roles'),
      page(s.billing, Routes.billing, 'billing upgrade subscription price'),
      page(s.data, Routes.data, 'export download delete account'),
    ],
    page(s.helpTitle, Routes.help, 'support how questions articles guide'),
    if (may.helped)
      page(s.messagePerson, Routes.helpWrite, 'support contact message help'),
    for (final article in helpArticles)
      Entry(
        kind: FoundKind.article,
        title: article.title,
        path: Routes.article(article.id),
      ),
  ];
}

/// The records of the workspace, as they are on this device.
List<Entry> recordEntries(
  Strings s,
  Formats f, {
  List<MyLead> leads = const [],
  List<Client> clients = const [],
  List<Contact> contacts = const [],
  List<LeadNote> notes = const [],
  List<Paper> papers = const [],
  List<Project> projects = const [],
}) {
  final leadOf = {for (final lead in leads) lead.id: lead};
  final clientOf = {for (final client in clients) client.id: client};
  String line(List<String?> parts) =>
      parts.whereType<String>().where((p) => p.isNotEmpty).join(' · ');
  return [
    for (final lead in leads)
      Entry(
        kind: FoundKind.lead,
        title: lead.title,
        path: Routes.myLead(lead.id),
        line: line([lead.clientName ?? lead.company, lead.stage.word(s)]),
        short: [
          ?lead.clientName,
          ?lead.company,
          ?lead.email,
          ?lead.marketplace,
          ...lead.tags,
          ...lead.skills,
        ],
        long: [?lead.description, ?lead.captured],
        over: !lead.isNew && !lead.stage.isOpen,
        changedAt: lead.stageAt,
      ),
    for (final client in clients)
      Entry(
        kind: FoundKind.client,
        title: client.name,
        path: Routes.client(client.id),
        line: line([client.company, if (client.archivedAt != null) s.archived]),
        short: [
          ?client.company,
          ...client.tags,
          for (final person in contacts)
            if (person.clientId == client.id) ...[
              person.name,
              ?person.email,
              ?person.phone,
            ],
        ],
        over: client.archivedAt != null,
        changedAt: client.addedAt,
      ),
    for (final paper in papers)
      Entry(
        kind: switch (paper.kind) {
          PaperKind.proposal => FoundKind.proposal,
          PaperKind.contract => FoundKind.contract,
          PaperKind.invoice => FoundKind.invoice,
        },
        title: paper.title.isEmpty ? paperName(s, paper) : paper.title,
        names: [?paper.number],
        path: Routes.paper(paper),
        line: line([
          if (paper.title.isNotEmpty) paper.number,
          clientOf[paper.clientId]?.name ?? paper.toName,
          if (paper.kind == PaperKind.invoice) f.money(paper.amount),
          paper.status.word(s),
        ]),
        short: [?clientOf[paper.clientId]?.name, paper.toName],
        over: paper.isOver,
        changedAt: paper.sentAt ?? paper.addedAt,
      ),
    for (final project in projects)
      Entry(
        kind: FoundKind.project,
        title: project.name,
        path: Routes.project(project.id),
        line: line([clientOf[project.clientId]?.name, project.status.word(s)]),
        short: [?clientOf[project.clientId]?.name],
        over: project.status.isOver,
        changedAt: project.addedAt,
      ),
    for (final note in notes)
      if (leadOf[note.leadId]?.title ?? clientOf[note.clientId]?.name
          case final about?)
        Entry(
          kind: FoundKind.note,
          title: note.body.replaceAll(RegExp(r'\s+'), ' ').trim(),
          path: note.leadId != null
              ? Routes.myLead(note.leadId!)
              : Routes.client(note.clientId!),
          line: about,
          changedAt: note.addedAt,
        ),
  ];
}
