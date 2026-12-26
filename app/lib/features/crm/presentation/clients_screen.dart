import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/presentation/client_detail.dart';
import 'package:tapish/features/crm/presentation/client_form.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum ClientTask { read, edit, add }

/// CLI-01, with the open client beside the list or in its place.
class ClientsScreen extends ConsumerStatefulWidget {
  const ClientsScreen({super.key, this.openId, this.task = ClientTask.read});

  final String? openId;
  final ClientTask task;

  @override
  ConsumerState<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends ConsumerState<ClientsScreen> {
  final _search = TextEditingController();
  final GlobalKey _listKey = GlobalKey();
  bool _archived = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final loaded = ref.watch(clientsProvider);
    if (loaded.hasError) {
      return StateMessage(
        icon: TapishIcons.error,
        title: s.couldNotLoad,
        action: s.tryAgain,
        onAction: () => ref.invalidate(clientsProvider),
      );
    }
    if (!loaded.hasValue) {
      return SingleChildScrollView(child: ListSkeleton(label: s.startLoading));
    }
    final clients = loaded.requireValue;
    final twoPane = WindowSize.of(context).twoPane;
    final list = KeyedSubtree(key: _listKey, child: _list(s, clients));
    final pane = _pane(s, clients, twoPane: twoPane);
    if (twoPane) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: MediaQuery.sizeOf(context).width < 1000
                ? 360
                : TapishLayout.listPaneWidth,
            decoration: BoxDecoration(
              border: BorderDirectional(
                end: BorderSide(color: context.colors.rule),
              ),
            ),
            child: list,
          ),
          Expanded(child: pane ?? StateMessage(title: s.chooseItem)),
        ],
      );
    }
    return PopScope(
      canPop: pane == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.clients);
      },
      child: Stack(
        children: [
          Offstage(offstage: pane != null, child: list),
          ?pane,
        ],
      ),
    );
  }

  Widget? _pane(Strings s, List<Client> clients, {required bool twoPane}) {
    if (widget.task == ClientTask.add) return const ClientForm();
    final id = widget.openId;
    if (id == null) return null;
    final client = clients.where((c) => c.id == id).firstOrNull;
    if (client == null) {
      return ColoredBox(
        color: context.colors.bg,
        child: StateMessage(
          title: s.clientGone,
          action: s.backToClients,
          onAction: () => context.go(Routes.clients),
        ),
      );
    }
    return widget.task == ClientTask.edit
        ? ClientForm(key: ValueKey('edit $id'), client: client)
        : ClientDetail(
            client,
            key: ValueKey(id),
            onBack: twoPane ? null : () => context.go(Routes.clients),
          );
  }

  Widget _list(Strings s, List<Client> all) {
    final people = <String, List<Contact>>{};
    for (final p in ref.watch(contactsProvider).value ?? const <Contact>[]) {
      (people[p.clientId] ??= []).add(p);
    }
    final going = <String, int>{};
    for (final lead in ref.watch(myLeadsProvider).value ?? const <MyLead>[]) {
      if (lead.clientId case final id? when lead.isNew || lead.stage.isOpen) {
        going[id] = (going[id] ?? 0) + 1;
      }
    }
    final typed = _search.text.trim().toLowerCase();
    bool matches(Client client) => [
      client.name,
      ?client.company,
      ...client.tags,
      for (final p in people[client.id] ?? const <Contact>[]) ...[
        p.name,
        ?p.email,
      ],
    ].any((text) => text.toLowerCase().contains(typed));
    final archived = all.where((c) => c.archivedAt != null).length;
    final shown = [
      for (final client in all)
        if ((_archived || client.archivedAt == null) && matches(client)) client,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    void add() => context.go(Routes.newClient);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ScreenHeader(
            title: s.clients,
            subtitle: all.isEmpty ? null : s.clientCount(all.length - archived),
          ),
        ),
        if (all.isEmpty)
          SliverToBoxAdapter(
            child: StateMessage(
              icon: TapishIcons.clients,
              title: s.noClientsTitle,
              text: s.noClientsText,
              action: s.newClient,
              onAction: add,
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s3,
                children: [
                  TapishButton(
                    label: s.newClient,
                    icon: TapishIcons.plus,
                    onPressed: add,
                  ),
                  TapishField(
                    label: s.searchClients,
                    hint: s.searchClients,
                    showLabel: false,
                    icon: TapishIcons.search,
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                  ),
                  if (archived > 0)
                    PickChip(
                      text: s.showArchived(archived),
                      selected: _archived,
                      onPressed: () => setState(() => _archived = !_archived),
                    ),
                ],
              ),
            ),
          ),
          if (shown.isEmpty)
            SliverToBoxAdapter(
              child: StateMessage(
                title: s.noClientMatch,
                action: s.clearSearch,
                onAction: () => setState(_search.clear),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.only(top: TapishSpace.s3),
            sliver: SliverList.builder(
              itemCount: shown.length,
              itemBuilder: (context, i) => _ClientRow(
                shown[i],
                people: sortContacts([...?people[shown[i].id]]),
                going: going[shown[i].id] ?? 0,
                selected: shown[i].id == widget.openId,
              ),
            ),
          ),
        ],
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
          ),
        ),
      ],
    );
  }
}

class _ClientRow extends StatelessWidget {
  const _ClientRow(
    this.client, {
    required this.people,
    required this.going,
    required this.selected,
  });

  final Client client;
  final List<Contact> people;
  final int going;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final line = [
      ?client.company,
      ?people.firstOrNull?.name,
      ?regions[client.country]?.$1,
    ].join(' · ');
    return Pressable(
      onPressed: () => context.go(Routes.client(client.id)),
      selected: selected,
      minTarget: false,
      insetRing: true,
      builder: (context, state) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(TapishSpace.s4),
        decoration: BoxDecoration(
          color: selected ? c.selectedWash : stateLayer(c, state),
          border: BorderDirectional(
            start: BorderSide(
              color: selected ? c.selectedBar : Colors.transparent,
              width: TapishStroke.selected,
            ),
            bottom: BorderSide(color: c.rule),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s1,
          children: [
            Text(
              client.name,
              style: TapishType.headingSm.copyWith(color: c.ink),
            ),
            if (line.isNotEmpty)
              Text(line, style: TapishType.bodySm.copyWith(color: c.ink2)),
            Wrap(
              spacing: TapishSpace.s2,
              runSpacing: TapishSpace.s1,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  s.openLeads(going),
                  style: TapishType.bodySm.copyWith(
                    color: going == 0 ? c.ink3 : c.ink,
                  ),
                ),
                ...clientMarks(s, client),
                if (client.waiting) const WaitingTag(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
