import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/clauses.dart';
import 'package:tapish/features/papers/domain/new_paper.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/content_editor.dart';
import 'package:tapish/features/papers/presentation/paper_parts.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PROP-03, CON-02 and INV-02: a new paper or a draft.
class PaperEditor extends ConsumerWidget {
  const PaperEditor({
    super.key,
    this.id,
    this.kind = PaperKind.proposal,
    this.leadId,
    this.clientId,
    this.projectId,
    this.milestoneId,
  });

  /// The draft, or null for a new one of [kind].
  final String? id;
  final PaperKind kind;
  final String? leadId;
  final String? clientId;
  final String? projectId;
  final String? milestoneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final papers = ref.watch(papersProvider);
    final settings = ref.watch(paperSettingsProvider);
    // What a new paper takes over has to be there first.
    final ready =
        papers.hasValue &&
        ref.watch(clientsProvider).hasValue &&
        ref.watch(myLeadsProvider).hasValue &&
        ref.watch(projectsProvider).hasValue &&
        ref.watch(timeProvider).hasValue &&
        ref.watch(myWorkspaceProvider).hasValue &&
        !settings.isLoading;
    if (leadId != null) ref.watch(studioProvider(leadId!));
    if (papers.hasError) {
      return StateMessage(
        icon: TapishIcons.error,
        title: s.couldNotLoad,
        action: s.tryAgain,
        onAction: () => ref.invalidate(papersProvider),
      );
    }
    if (!ready) {
      return SingleChildScrollView(child: ListSkeleton(label: s.startLoading));
    }
    final paper = papers.requireValue.where((p) => p.id == id).firstOrNull;
    if (id != null && (paper == null || !paper.isDraft)) {
      return StateMessage(
        icon: TapishIcons.contracts,
        title: paper == null ? s.paperGone : s.sendAlready,
        action: s.back,
        onAction: () =>
            context.go(paper == null ? Routes.documents : Routes.paper(paper)),
      );
    }
    return _Editor(
      paper: paper,
      kind: paper?.kind ?? kind,
      start: this,
      settings: settings.value ?? const PaperSettings({}),
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({
    required this.paper,
    required this.kind,
    required this.start,
    required this.settings,
  });

  final Paper? paper;
  final PaperKind kind;
  final PaperEditor start;
  final PaperSettings settings;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late final Paper? _paper = widget.paper;
  late final PaperKind _kind = widget.kind;
  late String _title;
  late String _currency;
  late Json _content;
  String? _lead;
  String? _client;
  String? _project;
  DateTime? _ends;
  int? _days;
  final List<String> _time = [];
  bool _changed = false;
  bool _saving = false;
  bool _preview = false;

  /// Changes when the fields have to show a new text.
  final int _round = 0;

  @override
  void initState() {
    super.initState();
    if (_paper case final paper?) {
      _title = paper.title;
      _currency = paper.currency;
      _content = paper.content;
      _lead = paper.leadId;
      _client = paper.clientId;
      _project = paper.projectId;
      _ends = paper.endsOn;
      _days = paper.days;
      // The server leaves the clauses out where the workspace has none of its
      // own.
      if (_kind == PaperKind.contract &&
          jsonList(_content['sections']).isEmpty) {
        _content = {
          ..._content,
          'sections': widget.settings.clauses ?? starterClauses(_country),
        };
        _changed = true;
      }
    } else {
      _begin();
    }
  }

  String? get _country =>
      regions[ref.read(myWorkspaceProvider).value?.workspace['country']]?.$1;

  void _begin() {
    final start = widget.start;
    final workspace = ref.read(myWorkspaceProvider).value!;
    final now = DateTime.now();
    final project = _find(projectsProvider, start.projectId, (p) => p.id);
    final lead = _find(myLeadsProvider, start.leadId, (l) => l.id);
    _project = project?.id;
    _client = start.clientId ?? project?.clientId ?? lead?.clientId;
    _lead = _client == null ? lead?.id : null;
    final client = _find(clientsProvider, _client, (c) => c.id);
    if (lead != null && _kind == PaperKind.proposal) _lead = lead.id;
    _currency =
        project?.currency ??
        lead?.value?.currency ??
        client?.currency ??
        workspace.currency;
    _title = project?.name ?? lead?.title ?? '';
    _content = startContent(
      _kind,
      widget.settings,
      currency: _currency,
      country: _country,
      words: lead == null
          ? null
          : ref.read(studioProvider(lead.id))?.draft?.text,
    );
    final milestone = project?.milestones
        .where((m) => m.id == start.milestoneId)
        .firstOrNull;
    if (milestone != null) {
      _content = {
        ..._content,
        'items': [milestoneItem(project!, milestone)],
      };
    }
    switch (_kind) {
      case PaperKind.proposal:
        _ends = _in(now, widget.settings.validDays);
      case PaperKind.contract:
        _ends = _in(now, 30);
      case PaperKind.invoice:
        _days = client?.paymentDays ?? widget.settings.days;
    }
  }

  static DateTime _in(DateTime now, int days) =>
      DateTime(now.year, now.month, now.day + days);

  T? _find<T>(
    StreamProvider<List<T>> all,
    String? id,
    String Function(T item) idOf,
  ) => ref.read(all).value?.where((item) => idOf(item) == id).firstOrNull;

  void _set(VoidCallback change) => setState(() {
    change();
    _changed = true;
  });

  Json get _fields => {
    'title': _title.trim(),
    'currency': _currency,
    'content': _content,
    'lead_id': _lead,
    'client_id': _client,
    'project_id': _project,
    if (_kind == PaperKind.invoice)
      'days': _days
    else
      'ends_on': _ends == null ? null : dayText(_ends!),
  };

  Future<void> _save({bool send = false}) async {
    final changes = ref.read(paperChangesProvider);
    if (changes == null || _saving) return;
    setState(() => _saving = true);
    final router = GoRouter.of(context);
    final s = Strings.of(context);
    final fields = _fields;
    var id = _paper?.id;
    if (id == null) {
      id = await changes.add({
        'kind': _kind.name,
        for (final MapEntry(:key, :value) in fields.entries) key: ?value,
      }, time: _time);
      final milestone = widget.start.milestoneId;
      final project = _find(projectsProvider, _project, (p) => p.id);
      if (milestone != null && project != null) {
        final m = project.milestones.firstWhere((m) => m.id == milestone);
        await ref.read(projectChangesProvider)?.saveMilestone(project, {
          ...m.json,
          'paper_id': id,
        });
      }
    } else {
      await changes.edit(id, fields, time: _time);
    }
    if (!mounted) return;
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    if (!send) showTapishSnack(context, s.draftKept);
    router.go(Routes.paperOf(_kind, id, send: send));
  }

  Future<void> _addTime(List<TimeEntry> open) async {
    final s = Strings.of(context);
    final projects = {
      for (final p in ref.read(projectsProvider).value ?? const <Project>[])
        p.id: p,
    };
    final client = _find(clientsProvider, _client, (c) => c.id);
    final count = await showTapishDialog<List<TimeEntry>>(
      context,
      (_) => _TimeDialog(open, projects: projects),
    );
    if (count == null || count.isEmpty) return;
    final items = <Json>[];
    for (final project in {for (final e in count) e.projectId}) {
      final rate = switch (projects[project]?.hourly ?? client?.hourly) {
        final money? when money.currency == _currency => money.minor,
        _ => 0,
      };
      for (final line in timeItems(
        count.where((e) => e.projectId == project),
        hourly: rate,
        step: widget.settings.roundMinutes,
        unnamed: projects[project]?.name ?? s.workWord,
      )) {
        items.add(line.item);
        _time.addAll(line.entries);
      }
    }
    _set(
      () => _content = {
        ..._content,
        'items': [...jsonList(_content['items']), ...items],
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final invoice = _kind == PaperKind.invoice;
    final clients = [
      for (final client in ref.watch(clientsProvider).value ?? const <Client>[])
        if (client.id == _client ||
            (client.archivedAt == null && client.marketplace == null))
          client,
    ]..sort((a, b) => a.name.compareTo(b.name));
    final leads = [
      for (final lead in ref.watch(myLeadsProvider).value ?? const <MyLead>[])
        if (lead.id == _lead ||
            (lead.marketplace == null &&
                lead.clientId == null &&
                (lead.isNew || lead.stage.isOpen)))
          lead,
    ];
    final projects = [
      for (final p in ref.watch(projectsProvider).value ?? const <Project>[])
        if (p.clientId == _client && _client != null) p,
    ];
    final open = [
      for (final e in ref.watch(timeProvider).value ?? const <TimeEntry>[])
        if (e.billable &&
            !e.running &&
            e.paperId == null &&
            !_time.contains(e.id) &&
            projects.any(
              (p) =>
                  p.id == e.projectId && (_project == null || p.id == _project),
            ))
          e,
    ];
    final taken = jsonList(_content['deducts']);
    final deposits = [
      for (final p in ref.watch(papersProvider).value ?? const <Paper>[])
        if (invoice &&
            p.id != _paper?.id &&
            p.kind == PaperKind.invoice &&
            p.content['is_deposit'] == true &&
            p.clientId == _client &&
            p.currency == _currency &&
            (_project == null || p.projectId == _project) &&
            p.status == PaperStatus.paid)
          p,
    ];
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final view = PaperView(_view());

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s4,
      children: [
        ChoiceField<String>(
          label: invoice ? s.paperBillTo : s.paperFor,
          value: _client != null
              ? 'c$_client'
              : _lead != null
              ? 'l$_lead'
              : null,
          searchLabel: s.searchClients,
          nothing: s.noClientMatch,
          help: clients.isEmpty ? s.clientsNone : null,
          options: {
            for (final client in clients) 'c${client.id}': client.name,
            if (!invoice)
              for (final lead in leads)
                'l${lead.id}': s.leadAsClient(clientOf(lead), lead.title),
          },
          onPicked: (id) => _set(() {
            final picked = id.substring(1);
            if (id.startsWith('c')) {
              _client = picked;
              if (_paper?.leadId == null && widget.start.leadId == null) {
                _lead = null;
              }
              final client = clients.firstWhere((c) => c.id == picked);
              if (invoice) _days = client.paymentDays ?? _days;
              if (jsonList(_content['items']).isEmpty) {
                _currency = client.currency ?? _currency;
              }
            } else {
              _client = null;
              _lead = picked;
            }
            _project = null;
            _time.clear();
          }),
        ),
        if (projects.isNotEmpty)
          ChoiceField<String>(
            label: s.projectWord,
            value: _project ?? '',
            options: {'': s.noProject, for (final p in projects) p.id: p.name},
            onPicked: (id) => _set(() => _project = id.isEmpty ? null : id),
          ),
        DocField(
          key: ValueKey('title $_round'),
          label: invoice ? s.invoiceTitleLabel : s.docTitleLabel,
          initial: _title,
          onChanged: (text) => _set(() => _title = text),
        ),
        ChoiceField<String>(
          label: s.currency,
          value: _currency,
          options: CurrencyDialog.options(s),
          searchLabel: s.searchCurrencies,
          nothing: s.noCurrency,
          onPicked: (code) => _set(() {
            _currency = code;
            if (invoice && _content['no_pay'] != true) {
              final pay = payFor(widget.settings.pay, code);
              _content = {..._content, 'pay': ?pay};
            }
          }),
        ),
        if (invoice)
          ChoiceField<int>(
            label: s.payWithin,
            value: _days,
            options: {
              for (final days in {0, 7, 14, 21, 30, 45, 60, ?_days})
                days: days == 0 ? s.payAtOnce : s.paymentTermsIs(days),
            },
            onPicked: (days) => _set(() => _days = days),
          )
        else
          DateField(
            label: _kind == PaperKind.proposal ? s.validLabel : s.signByLabel,
            value: _ends,
            onChanged: (day) => _set(() => _ends = day),
          ),
        if (_kind == PaperKind.contract)
          TapishBanner(
            icon: TapishIcons.info,
            title: s.clausesNote,
            text: s.clausesNoteText,
          ),
        ContentEditor(
          kind: _kind,
          content: _content,
          currency: _currency,
          settings: widget.settings,
          onChanged: (content) => _set(() => _content = content),
          belowItems: [
            if (invoice && open.isNotEmpty)
              TapishButton(
                label: s.addTime(open.length),
                icon: TapishIcons.time,
                kind: ButtonKind.secondary,
                onPressed: () => _addTime(open),
              ),
            for (final p in deposits)
              if (!taken.any((t) => t['id'] == p.id))
                TapishButton(
                  label: s.takeOffDeposit(p.number!),
                  icon: TapishIcons.receipt,
                  kind: ButtonKind.secondary,
                  onPressed: () => _set(
                    () => _content = {
                      ..._content,
                      'deducts': [
                        ...taken,
                        {'id': p.id, 'number': p.number, 'minor': p.paidMinor},
                      ],
                    },
                  ),
                )
              else
                TapishButton(
                  label: s.keepDeposit(p.number!),
                  icon: TapishIcons.close,
                  kind: ButtonKind.ghost,
                  onPressed: () => _set(
                    () => _content = {
                      ..._content,
                      'deducts': [
                        for (final t in taken)
                          if (t['id'] != p.id) t,
                      ],
                    },
                  ),
                ),
          ],
        ),
      ],
    );
    final buttons = Wrap(
      spacing: TapishSpace.s2,
      runSpacing: TapishSpace.s2,
      children: [
        TapishButton(
          label: s.checkAndSend,
          icon: TapishIcons.send,
          loading: _saving,
          loadingLabel: s.working,
          onPressed: _saving ? null : () => _save(send: true),
        ),
        TapishButton(
          label: s.saveDraft,
          kind: ButtonKind.secondary,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
    return UnsavedForm(
      changed: _changed,
      child: ColoredBox(
        color: c.bg,
        child: PaperPage(
          title: _paper == null
              ? s.newPaperOf(_kind.word(s))
              : s.changePaperOf(_kind.word(s)),
          back: _paper == null
              ? Routes.papers(_kind)
              : Routes.paperOf(_kind, _paper.id),
          main: [if (_preview && !wide) view else form],
          bottom: buttons,
          actions: [
            if (!wide)
              TapishIconButton(
                icon: _preview ? TapishIcons.edit : TapishIcons.eye,
                label: _preview ? s.backToWriting : s.previewWord,
                onPressed: () => setState(() => _preview = !_preview),
              ),
          ],
          side: wide ? view : null,
        ),
      ),
    );
  }

  Json _view() {
    final workspace = ref.watch(myWorkspaceProvider).value!;
    final client = _find(clientsProvider, _client, (c) => c.id);
    final lead = _find(myLeadsProvider, _lead, (l) => l.id);
    return draftView(
      kind: _kind,
      title: _title,
      number: _paper?.number,
      currency: _currency,
      content: _content,
      ends: _ends,
      workspace: workspace.workspace,
      client: client?.fields,
      leadName: lead == null ? null : clientOf(lead),
    );
  }
}

/// What a draft would look like to the client.
Json draftView({
  required PaperKind kind,
  required String title,
  required String currency,
  required Json content,
  required Json workspace,
  String? number,
  DateTime? ends,
  Json? client,
  String? leadName,
}) {
  String? text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;
  return {
    'kind': kind.name,
    'title': title,
    'number': ?number,
    'mark': 'draft',
    'currency': currency,
    'decimals': Money(0, currency).decimals,
    'paper': workspace['paper_size'] ?? 'a4',
    'date_style': workspace['date_style'] ?? 'dayMonthName',
    'number_style': workspace['number_style'] ?? 'commaPoint',
    'free': false,
    'ends': ?(ends == null ? null : dayText(ends)),
    'from': {
      'name': text(workspace['legal_name']) ?? workspace['name'],
      'address': ?text(workspace['address']),
      'email': ?text(workspace['contact_email']),
      'phone': ?text(workspace['phone']),
      'tax_label': ?text(workspace['tax_id_label']),
      'tax_id': ?text(workspace['tax_id']),
    },
    'to': {
      'name': client?['name'] ?? leadName ?? '',
      'address': ?text(client?['address']),
      'tax_id': ?text(client?['tax_id']),
    },
    'totals': Amounts.of(content).toJson(),
    'content': content,
  };
}

/// A page with its way back and, on wide windows, something beside it.
class PaperPage extends StatelessWidget {
  const PaperPage({
    required this.title,
    required this.back,
    required this.main,
    super.key,
    this.side,
    this.actions = const [],
    this.bottom,
  });

  final String title;
  final String back;
  final List<Widget> main;
  final Widget? side;
  final List<Widget> actions;

  /// The buttons of a form. They stay in sight below it, except where the
  /// window is too low for that.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final edge = EdgeInsets.fromLTRB(
      TapishSpace.s4,
      TapishSpace.s2,
      TapishSpace.s4,
      MediaQuery.paddingOf(context).bottom + TapishSpace.s8,
    );
    final media = MediaQuery.of(context);
    final pinned =
        bottom != null &&
        media.size.height - media.viewInsets.bottom >= 560 &&
        media.textScaler.scale(1) <= 1.4;
    Widget column() => SingleChildScrollView(
      primary: side == null,
      padding: edge,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: TapishLayout.readingWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapishSpace.s4,
            children: [...main, if (!pinned) ?bottom],
          ),
        ),
      ),
    );
    final form = pinned
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: column()),
              Container(
                padding: EdgeInsets.fromLTRB(
                  TapishSpace.s4,
                  TapishSpace.s3,
                  TapishSpace.s4,
                  MediaQuery.paddingOf(context).bottom + TapishSpace.s3,
                ),
                decoration: BoxDecoration(
                  color: c.bg,
                  border: Border(top: BorderSide(color: c.rule)),
                ),
                child: bottom,
              ),
            ],
          )
        : column();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(back);
      },
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TapishSpace.s1,
              TapishSpace.s2,
              TapishSpace.s2,
              TapishSpace.s1,
            ),
            child: Row(
              children: [
                TapishIconButton(
                  icon: TapishIcons.chevronStart,
                  label: s.back,
                  onPressed: () => context.go(back),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (WindowSize.of(context) == WindowSize.phone
                                  ? TapishType.heading
                                  : TapishType.title)
                              .copyWith(color: c.ink),
                    ),
                  ),
                ),
                ...actions,
              ],
            ),
          ),
          Expanded(
            child: side == null
                ? form
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: form),
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.bg2,
                            border: BorderDirectional(
                              start: BorderSide(color: c.rule),
                            ),
                          ),
                          child: SingleChildScrollView(
                            primary: false,
                            padding: const EdgeInsets.all(TapishSpace.s6),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: TapishLayout.sheetWidth,
                                ),
                                child: side,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TimeDialog extends StatefulWidget {
  const _TimeDialog(this.open, {required this.projects});

  final List<TimeEntry> open;
  final Map<String, Project> projects;

  @override
  State<_TimeDialog> createState() => _TimeDialogState();
}

class _TimeDialogState extends State<_TimeDialog> {
  late final Set<String> _picked = {for (final e in widget.open) e.id};

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final now = DateTime.now();
    return TapishDialog(
      title: s.addTimeTitle,
      text: s.addTimeText,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.addItems,
          onPressed: _picked.isEmpty
              ? null
              : () => Navigator.pop(context, [
                  for (final e in widget.open)
                    if (_picked.contains(e.id)) e,
                ]),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final e in widget.open)
            TapishCheck(
              label: [
                hoursText(e.length(now)),
                f.day(e.day),
                widget.projects[e.projectId]!.name,
                if (e.note.isNotEmpty) e.note,
              ].join(' · '),
              value: _picked.contains(e.id),
              onChanged: (on) =>
                  setState(() => on ? _picked.add(e.id) : _picked.remove(e.id)),
            ),
        ],
      ),
    );
  }
}
