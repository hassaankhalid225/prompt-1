import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/client_form.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/task_tile.dart';
import 'package:tapish/features/crm/presentation/whatsapp_button.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/mail/presentation/messages_panel.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/lead_notes.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/features/papers/presentation/papers_screen.dart';
import 'package:tapish/features/papers/presentation/portal_panel.dart';
import 'package:tapish/features/projects/presentation/projects_screen.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

List<Widget> clientMarks(Strings s, Client client) => [
  if (client.marketplace case final name?)
    ReasonTag(s.onMarketplace(name), sign: ReasonSign.minus),
  if (client.doNotContactAt != null)
    ReasonTag(s.doNotContact, sign: ReasonSign.flag),
  if (client.archivedAt != null) ReasonTag(s.archived, sign: ReasonSign.minus),
];

enum _Action { stopContact, archive, delete }

/// CLI-02 on one page: what is open first, then who and how, then the past.
class ClientDetail extends ConsumerWidget {
  const ClientDetail(this.client, {super.key, this.onBack});

  final Client client;
  final VoidCallback? onBack;

  Future<void> _more(
    BuildContext context,
    CrmChanges changes, {
    required bool hasLeads,
  }) async {
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    final action = await showTapishDialog<_Action>(
      context,
      (context) => TapishDialog(
        title: client.name,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Column(
          children: [
            if (client.doNotContactAt == null)
              MenuRow(
                label: s.doNotContact,
                icon: TapishIcons.stop,
                onPressed: () => Navigator.pop(context, _Action.stopContact),
              ),
            if (client.archivedAt == null)
              MenuRow(
                label: s.archive,
                icon: TapishIcons.archive,
                onPressed: () => Navigator.pop(context, _Action.archive),
              ),
            MenuRow(
              label: s.deleteClient,
              icon: TapishIcons.trash,
              detail: hasLeads ? s.clientInUse : null,
              onPressed: hasLeads
                  ? null
                  : () => Navigator.pop(context, _Action.delete),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _Action.stopContact:
        final yes = await showTapishDialog<bool>(
          context,
          (context) => TapishDialog(
            title: s.stopContactTitle(client.name),
            text: s.stopContactText,
            actions: [
              TapishButton(
                label: s.cancel,
                kind: ButtonKind.ghost,
                onPressed: () => Navigator.pop(context, false),
              ),
              TapishButton(
                label: s.doNotContact,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        );
        if (!(yes ?? false)) return;
        await changes.stopContact(client.id, on: true);
        if (!context.mounted) return;
        showTapishSnack(
          context,
          s.contactStopped(client.name),
          action: s.undo,
          onAction: () => changes.stopContact(client.id, on: false),
        );
      case _Action.archive:
        await changes.archiveClient(client.id, on: true);
        if (!context.mounted) return;
        showTapishSnack(
          context,
          s.clientArchived,
          action: s.undo,
          onAction: () => changes.archiveClient(client.id, on: false),
        );
      case _Action.delete:
        await changes.removeClient(client.id);
        if (context.mounted) {
          showTapishSnack(
            context,
            s.clientDeleted,
            action: s.undo,
            onAction: () async {
              await changes.bringClientBack(client.id);
              router.go(Routes.client(client.id));
            },
          );
        }
        router.go(Routes.clients);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final changes = ref.watch(crmChangesProvider);
    final leads = [
      for (final lead in ref.watch(myLeadsProvider).value ?? const <MyLead>[])
        if (lead.clientId == client.id) lead,
    ];
    final open = leads.where((l) => l.isNew || l.stage.isOpen).toList();
    final won = leads.where((l) => l.stage == LeadStage.won).toList();
    final lost = leads.where((l) => l.stage == LeadStage.lost).length;
    final people = ref.watch(contactsOfProvider(client.id));
    final body = TapishType.body.copyWith(color: c.ink);
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    String ago(DateTime time) => f.age(s, now.difference(time));
    final events = <(DateTime, String)>[
      (client.addedAt, s.eventClient),
      for (final lead in leads) ...[
        (lead.addedAt, s.eventLead(lead.title)),
        if (lead.stage == LeadStage.won) (lead.stageAt, s.eventWon(lead.title)),
        if (lead.stage == LeadStage.lost)
          (lead.stageAt, s.eventLost(lead.title)),
      ],
      for (final task in ref.watch(tasksProvider).value ?? const <Task>[])
        if (task.doneAt case final at?
            when !task.cancelled &&
                (task.clientId == client.id ||
                    leads.any((l) => l.id == task.leadId)))
          (at, s.eventTask(task.title)),
      for (final note in ref.watch(notesProvider).value ?? const <LeadNote>[])
        if (note.clientId == client.id || leads.any((l) => l.id == note.leadId))
          (note.addedAt, s.eventNote),
      for (final m in ref.watch(messagesProvider).value ?? const <Message>[])
        if (m.clientId == client.id || leads.any((l) => l.id == m.leadId))
          if (m.isTheirs)
            (m.at, s.eventReply(m.who))
          else if (const {
            MailStatus.sent, MailStatus.delivered, MailStatus.logged, //
          }.contains(m.status))
            (m.at, s.eventMail(m.who)),
    ]..sort((a, b) => b.$1.compareTo(a.$1));

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(
        top: TapishSpace.s6,
        bottom: TapishSpace.s2,
      ),
      child: Semantics(header: true, child: Overline(text, color: c.ink)),
    );
    Widget detail(String name, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s1),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s3,
          children: [
            SizedBox(width: 128, child: Text(name, style: small)),
            Expanded(child: Text(value, style: body)),
          ],
        ),
      ),
    );
    final from = leads.where((l) => l.id == client.wonFrom).firstOrNull;
    final sums = totals(won.map((l) => l.wonValue ?? l.value));
    return ColoredBox(
      color: c.bg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s1),
            child: Row(
              children: [
                if (onBack != null)
                  TapishIconButton(
                    icon: TapishIcons.chevronStart,
                    label: s.backToClients,
                    onPressed: onBack,
                  ),
                const Spacer(),
                if (ref.watch(featureProvider(Feature.assistant)))
                  TapishIconButton(
                    icon: TapishIcons.assistant,
                    label: s.astAsk,
                    onPressed: () =>
                        context.go(Routes.askAbout('client', client.id)),
                  ),
                TapishIconButton(
                  icon: TapishIcons.edit,
                  label: s.changeClientTitle,
                  onPressed: () => context.go(Routes.editClient(client.id)),
                ),
                TapishIconButton(
                  icon: TapishIcons.more,
                  label: s.moreFor(client.name),
                  onPressed: changes == null
                      ? null
                      : () =>
                            _more(context, changes, hasLeads: leads.isNotEmpty),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                TapishSpace.s4,
                TapishSpace.s2,
                TapishSpace.s4,
                MediaQuery.paddingOf(context).bottom + TapishSpace.s8,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: TapishLayout.readingWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          client.name,
                          style: TapishType.title.copyWith(color: c.ink),
                        ),
                      ),
                      if (client.company case final company?)
                        Text(company, style: body),
                      const SizedBox(height: TapishSpace.s2),
                      Wrap(
                        spacing: TapishSpace.s2,
                        runSpacing: TapishSpace.s1,
                        children: [
                          ...clientMarks(s, client),
                          for (final tag in client.tags)
                            Text(tag, style: small),
                          if (client.waiting) const WaitingTag(),
                        ],
                      ),
                      const SizedBox(height: TapishSpace.s3),
                      if (client.archivedAt != null)
                        TapishBanner(
                          icon: TapishIcons.archive,
                          title: s.clientIsArchived,
                          action: TapishButton(
                            label: s.restore,
                            kind: ButtonKind.secondary,
                            onPressed: changes == null
                                ? null
                                : () => changes.archiveClient(
                                    client.id,
                                    on: false,
                                  ),
                          ),
                        ),
                      if (client.doNotContactAt case final at?)
                        TapishBanner(
                          kind: BannerKind.warning,
                          title: s.doNotContact,
                          text: s.noContactText(f.day(at.toLocal())),
                          action: TapishButton(
                            label: s.allowContact,
                            kind: ButtonKind.secondary,
                            onPressed: changes == null
                                ? null
                                : () =>
                                      changes.stopContact(client.id, on: false),
                          ),
                        ),
                      if (client.marketplace case final name?)
                        TapishBanner(
                          icon: TapishIcons.lock,
                          title: s.clientFrom(name),
                          text: s.clientFromText(name),
                        ),
                      heading(s.openNow),
                      if (open.isEmpty) Text(s.openLeads(0), style: small),
                      for (final lead in open)
                        _LeadLine(
                          lead,
                          line: [
                            lead.stage.word(s),
                            if (lead.value case final value?) f.money(value),
                          ].join(' · '),
                        ),
                      const SizedBox(height: TapishSpace.s6),
                      if (client.marketplace == null) ...[
                        PapersPanel(clientId: client.id),
                        const SizedBox(height: TapishSpace.s6),
                      ],
                      ProjectsPanel(clientId: client.id),
                      const SizedBox(height: TapishSpace.s6),
                      TasksPanel(clientId: client.id),
                      const SizedBox(height: TapishSpace.s6),
                      MessagesPanel(
                        name: client.name,
                        clientId: client.id,
                        canEmail:
                            client.marketplace == null &&
                            client.doNotContactAt == null,
                        canFollowUp: client.archivedAt == null,
                      ),
                      heading(s.people),
                      if (people.isEmpty) Text(s.noPeople, style: small),
                      for (final person in people)
                        _PersonLine(
                          person,
                          onEdit: changes == null
                              ? null
                              : () => showTapishDialog<void>(
                                  context,
                                  (_) => ContactDialog(
                                    clientId: client.id,
                                    contact: person,
                                  ),
                                ),
                        ),
                      const SizedBox(height: TapishSpace.s2),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TapishButton(
                          label: s.addPerson,
                          icon: TapishIcons.plus,
                          kind: ButtonKind.secondary,
                          onPressed: changes == null
                              ? null
                              : () => showTapishDialog<void>(
                                  context,
                                  (_) => ContactDialog(clientId: client.id),
                                ),
                        ),
                      ),
                      heading(s.detailsTitle),
                      if (regions[client.country] case (final name, _)?)
                        detail(s.country, name),
                      if (client.timeZone case final zone?)
                        detail(s.timeZone, zone.replaceAll('_', ' ')),
                      if (client.currency case final code?)
                        detail(s.currency, code),
                      if (client.payMethod != null ||
                          client.paymentDays != null)
                        detail(
                          s.howTheyPay,
                          [
                            ?client.payMethod?.word(s),
                            if (client.paymentDays case final days?)
                              s.paymentTermsIs(days),
                          ].join(' · '),
                        ),
                      if (client.paymentNotes case final notes?)
                        detail(s.paymentNotes, notes),
                      if (client.hourly case final rate?)
                        detail(s.clientRate, f.money(rate)),
                      if (client.address case final address?)
                        detail(s.billingAddress, address),
                      if (client.taxId case final id?) detail(s.taxId, id),
                      detail(s.howWeWork, switch (client.marketplace) {
                        final name? => s.onMarketplace(name),
                        null => s.workDirect,
                      }),
                      if (won.isNotEmpty || lost > 0) ...[
                        heading(s.trackRecord),
                        Text(
                          [
                            if (won.isNotEmpty) s.leadsWon(won.length),
                            ...sums.map(f.money),
                            if (lost > 0) s.leadsLost(lost),
                          ].join(' · '),
                          style: body,
                        ),
                        if (from != null)
                          Text(
                            s.wonFromLead(from.title, ago(from.stageAt)),
                            style: small,
                          ),
                      ],
                      const SizedBox(height: TapishSpace.s6),
                      if (client.marketplace == null) ...[
                        PortalPanel(client.id),
                        const SizedBox(height: TapishSpace.s6),
                      ],
                      LeadNotes(clientId: client.id),
                      heading(s.history),
                      if (events.length == 1) Text(s.noHistory, style: small),
                      for (final (at, what) in events.take(30))
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: TapishSpace.s1,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: TapishSpace.s3,
                            children: [
                              Expanded(child: Text(what, style: body)),
                              Text(ago(at), style: small),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeadLine extends StatelessWidget {
  const _LeadLine(this.lead, {required this.line});

  final MyLead lead;
  final String line;

  @override
  Widget build(BuildContext context) => MenuRow(
    label: lead.title,
    detail: line,
    icon: lead.stage.glyph,
    onPressed: () => context.go(Routes.myLead(lead.id)),
  );
}

class _PersonLine extends StatelessWidget {
  const _PersonLine(this.person, {required this.onEdit});

  final Contact person;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.rule)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [person.name, ?person.role].join(' · '),
                  style: TapishType.body.copyWith(color: c.ink),
                ),
                for (final text in [?person.email, ?person.phone])
                  SelectableText(text, style: small),
                if (whatsAppChat(person.phone) case final chat?)
                  WhatsAppButton(chat, who: person.name),
                if (person.primary || person.getsInvoices)
                  Text(
                    [
                      if (person.primary) s.primaryContact,
                      if (person.getsInvoices) s.invoicesHere,
                    ].join(' · '),
                    style: TapishType.caption.copyWith(color: c.ink3),
                  ),
                if (person.waiting) const WaitingTag(),
              ],
            ),
          ),
          TapishIconButton(
            icon: TapishIcons.edit,
            label: '${s.editPerson}: ${person.name}',
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}
