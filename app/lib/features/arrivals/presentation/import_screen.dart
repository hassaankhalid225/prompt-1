import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/domain/spreadsheet.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/arrivals/presentation/hooks_screen.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/settings/data/export.dart';
import 'package:tapish/features/settings/presentation/data_screen.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';
import 'package:uuid/uuid.dart';

String columnWord(Strings s, LeadColumn column) => switch (column) {
  LeadColumn.skip => s.columnSkip,
  LeadColumn.title => s.columnTitle,
  LeadColumn.description => s.columnDescription,
  LeadColumn.clientName => s.columnClient,
  LeadColumn.company => s.company,
  LeadColumn.email => s.email,
  LeadColumn.phone => s.askPhone,
  LeadColumn.country => s.country,
  LeadColumn.link => s.linkField,
  LeadColumn.budget => s.askBudget,
  LeadColumn.currency => s.currency,
  LeadColumn.skills => s.columnSkills,
  LeadColumn.tags => s.tags,
  LeadColumn.deadline => s.columnDeadline,
};

String rowProblem(Strings s, RowProblem problem) => switch (problem) {
  RowProblem.noTitle => s.rowNoTitle,
  RowProblem.email => s.rowEmail,
  RowProblem.budget => s.rowBudget,
  RowProblem.deadline => s.rowDeadline,
  RowProblem.repeated => s.rowRepeated,
  RowProblem.have => s.rowHave,
};

enum _Step { file, columns, check, running, done }

/// IMP-01 to 04: leads from a spreadsheet. The file is read on the device;
/// only the rows that become leads leave it.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  _Step _step = _Step.file;
  String _file = '';
  Spreadsheet? _sheet;
  List<LeadColumn> _columns = [];
  late String _currency;
  bool _dayFirst = true;
  bool _contacted = false;
  bool _addHave = false;
  bool _declared = false;
  final _tag = TextEditingController();
  String? _problem;

  List<SheetRow> _rows = [];
  String _run = '';
  bool _started = false;
  int _sent = 0;

  @override
  void dispose() {
    _tag.dispose();
    super.dispose();
  }

  bool _goes(SheetRow row) =>
      row.fields != null &&
      (_addHave || !row.problems.contains(RowProblem.have));

  Future<void> _pick() async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final PickedFile? picked;
    try {
      picked = await ref.read(pickSheetProvider)();
    } on Object {
      // A file that was moved, or that the browser may not read.
      if (mounted) setState(() => _problem = s.sheetUnread);
      return;
    }
    if (picked == null || !mounted) return;
    final (:name, :bytes) = picked;
    try {
      final sheet = Spreadsheet.read(bytes);
      setState(() {
        _problem = null;
        _file = name;
        _sheet = sheet;
        _columns = sheet.guess();
        _currency = ref.read(myWorkspaceProvider).requireValue.currency;
        _dayFirst = !const {
          DateStyle.monthNameDay,
          DateStyle.monthDaySlash,
        }.contains(f.date);
        _tag.text = s.importTagNew(f.day(DateTime.now()));
        _declared = false;
        _step = _Step.columns;
      });
    } on SheetRefused catch (refused) {
      setState(
        () => _problem = switch (refused.problem) {
          SheetProblem.empty => s.sheetEmpty,
          SheetProblem.noRows => s.sheetNoRows,
          SheetProblem.tooMany => s.sheetTooMany,
          SheetProblem.tooLarge => s.sheetTooLarge,
          SheetProblem.notText => s.sheetNotText,
        },
      );
    }
  }

  void _check() {
    final s = Strings.of(context);
    if (!_columns.contains(LeadColumn.title) &&
        !_columns.contains(LeadColumn.clientName)) {
      setState(() => _problem = s.importNeedsTitle);
      return;
    }
    if (_tag.text.trim().isEmpty) {
      setState(() => _problem = s.importNeedsTag);
      return;
    }
    final reader = SheetReader(
      formats: Formats.of(context),
      currency: _currency,
      columns: _columns,
      dayFirst: _dayFirst,
      have: {
        for (final lead in ref.read(myLeadsProvider).value ?? const <MyLead>[])
          SheetReader.mark(lead.email, lead.title),
      },
    );
    setState(() {
      _problem = null;
      _rows = reader.read(_sheet!);
      _run = const Uuid().v4();
      _started = false;
      _sent = 0;
      _step = _Step.check;
    });
  }

  Future<void> _import() async {
    final s = Strings.of(context);
    final server = ref.read(waysServerProvider)!;
    final workspace = ref.read(myWorkspaceProvider).requireValue.id;
    setState(() {
      _problem = null;
      _step = _Step.running;
    });
    try {
      if (!_started) {
        await server.startImport(
          workspace,
          id: _run,
          file: _file,
          total: _rows.length,
          tag: _tag.text.trim(),
          contacted: _contacted,
          declaration: s.importDeclare,
        );
        _started = true;
      }
      while (_sent < _rows.length) {
        final part = _rows.skip(_sent).take(200).toList();
        await server.importRows(_run, [
          for (final row in part)
            {
              'n': row.number,
              if (_goes(row)) 'fields': row.fields else 'skip': true,
            },
        ]);
        if (!mounted) return;
        setState(() => _sent += part.length);
      }
      ref.invalidate(waysProvider);
      setState(() => _step = _Step.done);
    } on SyncFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _problem = _started
            ? s.importStopped(_sent + 1)
            : wayProblem(s, failure),
      );
    }
  }

  Future<void> _undo(String id) async {
    final s = Strings.of(context);
    final ways = ref.read(waysProvider.notifier);
    ({int removed, int kept})? result;
    final done = await tryWay(
      context,
      ways.undoImport(id).then((found) => result = found),
    );
    if (!done || !mounted) return;
    showTapishSnack(
      context,
      s.importUndone(result!.removed, result!.kept),
      action: s.undo,
      onAction: () => tryWay(context, ways.undoImport(id, again: true)),
    );
  }

  Future<void> _skipped() async {
    final s = Strings.of(context);
    await ref.read(saveFileProvider)(
      'tapish-skipped-rows.csv',
      Uint8List.fromList(
        utf8.encode(
          Export.csv([
            for (final row in _rows)
              if (!_goes(row))
                {
                  for (final (i, name) in _sheet!.names.indexed)
                    (name.isEmpty ? s.columnNamed(i + 1) : name):
                        _sheet!.rows[row.number - 1][i],
                  s.skippedWhy: [for (final p in row.problems) rowProblem(s, p)]
                      .join(' '),
                },
          ]),
        ),
      ),
      'text/csv',
    );
    if (mounted) showTapishSnack(context, s.exportDone);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    // Read before the rows are compared with them.
    ref.watch(myLeadsProvider);
    return switch (_step) {
      _Step.file => WayPage(
        title: s.waysImport,
        text: s.importText,
        backTo: Routes.myLeads,
        backLabel: s.backToLeads,
        builder: _filePart,
      ),
      _ => SettingsPage(
        title: s.waysImport,
        text: _file,
        backTo: Routes.myLeads,
        backLabel: s.backToLeads,
        maxWidth: 720,
        children: switch (_step) {
          _Step.columns => _columnsPart(s),
          _Step.check => _checkPart(s),
          _Step.running => [
            TapishMeter(
              s.importRunning,
              s.importDone(_sent, _rows.length),
              _rows.isEmpty ? 0 : _sent / _rows.length,
            ),
            if (_problem case final problem?) ...[
              TapishBanner(kind: BannerKind.error, title: problem),
              OnlineButton(label: s.importContinue, onPressed: _import),
            ],
          ],
          _ => _donePart(s),
        },
      ),
    };
  }

  List<Widget> _filePart(LeadWays ways) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? true;
    final now = DateTime.now();
    return [
      OnlineButton(label: s.importChoose, onPressed: _pick),
      Text(s.importLimits, style: TapishType.bodySm.copyWith(color: c.ink2)),
      if (_problem case final problem?)
        TapishBanner(kind: BannerKind.error, title: problem),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TapishButton(
          label: s.importExample,
          icon: TapishIcons.download,
          kind: ButtonKind.ghost,
          onPressed: () => ref.read(saveFileProvider)(
            'tapish-example.csv',
            Uint8List.fromList(
              utf8.encode(
                'Title,Client name,Email,Budget,Currency,Deadline\r\n'
                'Shop redesign,Dana,dana@example.com,3500,USD,2027-03-15\r\n',
              ),
            ),
            'text/csv',
          ),
        ),
      ),
      if (ways.imports.isNotEmpty)
        SettingsSection(
          title: s.importPast,
          children: [
            for (final run in ways.imports)
              TapishCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: TapishSpace.s1,
                  children: [
                    Text(
                      run.file,
                      style: TapishType.body.copyWith(color: c.ink),
                    ),
                    Text(
                      [
                        if (run.person.isNotEmpty) run.person,
                        momentWords(s, f, run.at.toLocal(), now),
                        s.importCounts(run.added, run.skipped),
                      ].join(' · '),
                      style: TapishType.bodySm.copyWith(color: c.ink2),
                    ),
                    Text(
                      run.undone
                          ? s.importUndone(run.removed, run.kept)
                          : s.importTagged(run.tag),
                      style: TapishType.bodySm.copyWith(color: c.ink2),
                    ),
                    if (!run.undone &&
                        run.added > 0 &&
                        (manages || run.mine) &&
                        now.difference(run.at).inDays < 30)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TapishButton(
                          label: s.importUndo,
                          icon: TapishIcons.undo,
                          kind: ButtonKind.ghost,
                          onPressed: () => _undo(run.id),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
    ];
  }

  List<Widget> _columnsPart(Strings s) {
    final c = context.colors;
    final sheet = _sheet!;
    return [
      SettingsSection(
        title: s.importMatch,
        text: s.importMatchText(sheet.rows.length),
        children: [
          for (final (i, name) in sheet.names.indexed)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s1,
              children: [
                ChoiceField<LeadColumn>(
                  label: name.isEmpty ? s.columnNamed(i + 1) : name,
                  value: _columns[i],
                  options: {
                    for (final column in LeadColumn.values)
                      if (column == LeadColumn.skip ||
                          column == _columns[i] ||
                          !_columns.contains(column))
                        column: columnWord(s, column),
                  },
                  onPicked: (column) => setState(() {
                    _columns = [..._columns]..[i] = column;
                    _problem = null;
                  }),
                ),
                Text(
                  sheet.rows
                      .map((row) => row[i])
                      .where((cell) => cell.isNotEmpty)
                      .take(3)
                      .join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TapishType.caption.copyWith(color: c.ink3),
                ),
              ],
            ),
        ],
      ),
      if (_columns.contains(LeadColumn.budget))
        ChoiceField<String>(
          label: s.importCurrency,
          value: _currency,
          options: CurrencyDialog.options(s),
          searchLabel: s.searchCurrencies,
          nothing: s.noCurrency,
          onPicked: (code) => setState(() => _currency = code),
        ),
      if (_columns.contains(LeadColumn.deadline))
        ChoiceField<bool>(
          label: s.importDates,
          value: _dayFirst,
          options: {true: s.importDayFirst, false: s.importMonthFirst},
          onPicked: (first) => setState(() => _dayFirst = first),
        ),
      ChoiceField<bool>(
        label: s.importStage,
        value: _contacted,
        options: {false: s.importStageNew, true: s.importStageContacted},
        onPicked: (contacted) => setState(() => _contacted = contacted),
      ),
      TapishField(
        label: s.importTag,
        controller: _tag,
        inputFormatters: [LengthLimitingTextInputFormatter(30)],
      ),
      if (_problem case final problem?)
        TapishBanner(kind: BannerKind.error, title: problem),
      _buttons(
        back: () => setState(() => _step = _Step.file),
        next: TapishButton(label: s.importNext, onPressed: _check),
      ),
    ];
  }

  Widget _buttons({required VoidCallback back, required Widget next}) => Wrap(
    spacing: TapishSpace.s2,
    runSpacing: TapishSpace.s2,
    children: [
      TapishButton(
        label: Strings.of(context).back,
        kind: ButtonKind.ghost,
        onPressed: back,
      ),
      next,
    ],
  );

  List<Widget> _checkPart(Strings s) {
    final f = Formats.of(context);
    final c = context.colors;
    final going = _rows.where(_goes).toList();
    final have = _rows.where((r) => r.problems.contains(RowProblem.have));
    final wrong = [
      for (final row in _rows)
        if (row.problems.any((p) => p != RowProblem.have)) row,
    ];
    return [
      TapishBanner(
        title: s.importWill(going.length),
        text: [
          if (have.isNotEmpty) s.importHave(have.length),
          if (wrong.isNotEmpty) s.importWrong(wrong.length),
        ].join('\n'),
      ),
      if (going.isNotEmpty)
        SettingsSection(
          title: s.importFirst,
          children: [
            for (final row in going.take(10))
              ArrivalLine(
                title: '${row.fields!['title']}',
                text: [
                  ?row.fields!['client_name'] as String?,
                  ?row.fields!['client_email'] as String?,
                  if (row.fields!['value_minor'] case final int minor)
                    f.money(Money(minor, '${row.fields!['value_currency']}')),
                ].join(' · '),
              ),
          ],
        ),
      if (wrong.isNotEmpty)
        SettingsSection(
          title: s.importProblems,
          children: [
            for (final row in wrong.take(20))
              Text(
                s.rowNumbered(
                  row.number,
                  [
                    for (final p in row.problems)
                      if (p != RowProblem.have) rowProblem(s, p),
                  ].join(' '),
                ),
                style: TapishType.bodySm.copyWith(color: c.ink),
              ),
          ],
        ),
      if (have.isNotEmpty)
        TapishCheck(
          label: s.importAddHave,
          value: _addHave,
          onChanged: (on) => setState(() => _addHave = on),
        ),
      if (going.isNotEmpty)
        TapishCheck(
          label: s.importDeclare,
          value: _declared,
          onChanged: (on) => setState(() => _declared = on),
        )
      else
        Text(s.importNothing, style: TapishType.body.copyWith(color: c.ink)),
      _buttons(
        back: () => setState(() => _step = _Step.columns),
        next: TapishButton(
          label: s.importGo(going.length),
          onPressed: _declared && going.isNotEmpty ? _import : null,
        ),
      ),
    ];
  }

  List<Widget> _donePart(Strings s) {
    final added = _rows.where(_goes).length;
    final skipped = _rows.length - added;
    return [
      TapishBanner(
        icon: TapishIcons.success,
        title: s.importCounts(added, skipped),
        text: s.importTagged(_tag.text.trim()),
      ),
      Wrap(
        spacing: TapishSpace.s2,
        runSpacing: TapishSpace.s2,
        children: [
          TapishButton(
            label: _contacted ? s.importSeePipeline : s.importSee,
            onPressed: () =>
                context.go(_contacted ? Routes.pipeline : Routes.myLeads),
          ),
          if (skipped > 0)
            TapishButton(
              label: s.importSkippedFile,
              icon: TapishIcons.download,
              kind: ButtonKind.secondary,
              onPressed: _skipped,
            ),
          TapishButton(
            label: s.importUndo,
            icon: TapishIcons.undo,
            kind: ButtonKind.ghost,
            onPressed: () async {
              await _undo(_run);
              if (mounted) setState(() => _step = _Step.file);
            },
          ),
        ],
      ),
    ];
  }
}
