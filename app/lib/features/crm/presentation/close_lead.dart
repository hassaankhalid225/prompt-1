import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The stages a person can choose, in their order.
const List<LeadStage> pipelineStages = [
  LeadStage.fresh,
  LeadStage.contacted,
  LeadStage.proposalSent,
  LeadStage.negotiating,
  LeadStage.won,
  LeadStage.lost,
];

/// PIPE-04: the way to move a lead without dragging.
Future<void> chooseStage(
  BuildContext context,
  WidgetRef ref,
  MyLead lead,
) async {
  final s = Strings.of(context);
  final stage = await showTapishDialog<LeadStage>(
    context,
    (context) => TapishDialog(
      title: s.moveTitle(lead.title),
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        children: [
          for (final (i, stage) in pipelineStages.indexed)
            MenuRow(
              label: stage == LeadStage.fresh ? s.stageNewBack : stage.word(s),
              icon: stage == lead.stage ? TapishIcons.check : stage.glyph,
              detail: [
                s.stagePlace(i + 1, pipelineStages.length),
                if (stage == lead.stage) s.currentStage,
              ].join(' · '),
              onPressed: () => Navigator.pop(context, stage),
            ),
        ],
      ),
    ),
  );
  if (stage != null && context.mounted) {
    await moveLead(context, ref, lead, stage);
  }
}

/// Moves a lead. Won and Lost ask first. Returns whether it moved.
Future<bool> moveLead(
  BuildContext context,
  WidgetRef ref,
  MyLead lead,
  LeadStage stage,
) async {
  final changes = ref.read(crmChangesProvider);
  if (stage == lead.stage || changes == null) return false;
  if (stage == LeadStage.won) {
    return await showTapishDialog<bool>(context, (_) => WonDialog(lead)) ??
        false;
  }
  if (stage == LeadStage.lost) {
    return await showTapishDialog<bool>(context, (_) => LostDialog(lead)) ??
        false;
  }
  final s = Strings.of(context);
  final undo = await changes.move(lead, stage);
  if (context.mounted) {
    showTapishSnack(
      context,
      s.movedTo(stage.word(s)),
      action: s.undo,
      onAction: undo,
    );
  }
  return true;
}

/// PIPE-05.
class LostDialog extends ConsumerStatefulWidget {
  const LostDialog(this.lead, {super.key});

  final MyLead lead;

  @override
  ConsumerState<LostDialog> createState() => _LostDialogState();
}

class _LostDialogState extends ConsumerState<LostDialog> {
  final _note = TextEditingController();
  String? _reason;
  bool _saving = false;

  bool get _other => _reason == LostReason.other.name;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final changes = ref.read(crmChangesProvider);
    if (changes == null || _saving) return;
    setState(() => _saving = true);
    final undo = await changes.lose(
      widget.lead,
      reason: _reason!,
      note: _note.text.trim(),
    );
    if (!mounted) return;
    final s = Strings.of(context);
    showTapishSnack(context, s.markedLost, action: s.undo, onAction: undo);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final own = ref.watch(myWorkspaceProvider).value?.lostReasons ?? const [];
    final open = (ref.watch(tasksProvider).value ?? const <Task>[])
        .where((t) => t.leadId == widget.lead.id && t.open)
        .length;
    final ready = _reason != null && (!_other || _note.text.trim().isNotEmpty);
    return TapishDialog(
      title: s.lostTitle(widget.lead.title),
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context, false),
        ),
        TapishButton(
          label: s.markLost,
          loading: _saving,
          loadingLabel: s.working,
          onPressed: ready ? _save : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          ChoiceField<String>(
            label: s.whyLost,
            value: _reason,
            options: {
              for (final reason in LostReason.values)
                if (reason != LostReason.other) reason.name: reason.word(s),
              for (final reason in own) reason: reason,
              LostReason.other.name: s.otherReason,
            },
            onPicked: (reason) => setState(() => _reason = reason),
          ),
          TapishField(
            label: _other ? s.lostNoteOther : s.lostNote,
            controller: _note,
            lines: 3,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
            onChanged: (_) => setState(() {}),
          ),
          if (open > 0)
            Text(
              s.lostStops(open),
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
        ],
      ),
    );
  }
}

/// PIPE-06, the first step. The second comes with contracts, projects and
/// invoices.
class WonDialog extends ConsumerStatefulWidget {
  const WonDialog(this.lead, {super.key});

  final MyLead lead;

  @override
  ConsumerState<WonDialog> createState() => _WonDialogState();
}

class _WonDialogState extends ConsumerState<WonDialog> {
  final _value = TextEditingController();
  final _note = TextEditingController();
  late String _currency;
  String? _error;
  bool _ready = false;
  bool _saving = false;

  /// The chosen client. Empty makes a new one, null is not chosen yet.
  String? _client;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final lead = widget.lead;
    _currency = lead.value?.currency ?? _workspaceCurrency;
    if (lead.value case final value?) {
      _value.text = Formats.of(context).editable(value);
    }
    final same = _same();
    _client =
        lead.clientId ??
        same.where((m) => m.$2 == SameBy.email).firstOrNull?.$1.id ??
        (same.length > 1 ? null : '');
  }

  String get _workspaceCurrency =>
      ref.read(myWorkspaceProvider).value?.currency ?? 'USD';

  List<(Client, SameBy)> _same() => sameClients(
    ref.read(clientsProvider).value ?? const [],
    ref.read(contactsProvider).value ?? const [],
    name: widget.lead.clientName,
    company: widget.lead.company,
    email: widget.lead.email,
    phone: widget.lead.phone,
  );

  @override
  void dispose() {
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final changes = ref.read(crmChangesProvider);
    if (changes == null || _saving) return;
    final s = Strings.of(context);
    final f = Formats.of(context);
    final typed = _value.text.trim();
    final error = typed.isEmpty ? null : amountError(s, f, typed, _currency);
    if (error != null) return setState(() => _error = error);
    setState(() => _saving = true);
    final won = await changes.win(
      widget.lead,
      workspaceCurrency: _workspaceCurrency,
      value: typed.isEmpty ? null : f.parseMoney(typed, _currency),
      note: _note.text.trim(),
      clientId: _client!.isEmpty ? null : _client,
    );
    if (!mounted) return;
    showTapishSnack(context, s.markedWon, action: s.undo, onAction: won.undo);
    Navigator.pop(context, true);
  }

  Future<void> _pickClient(List<Client> clients) async {
    final s = Strings.of(context);
    final id = await showTapishDialog<String>(
      context,
      (_) => ChoiceDialog<String>(
        title: s.client,
        options: {for (final client in clients) client.id: client.name},
        searchLabel: s.searchClients,
        nothing: s.noClientMatch,
      ),
    );
    if (id != null && mounted) setState(() => _client = id);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final lead = widget.lead;
    final clients = [...ref.watch(clientsProvider).value ?? const <Client>[]]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final same = _same();
    final offered = {
      for (final (client, reason) in same)
        client.id:
            '${s.useClient(client.name)} · ${switch (reason) {
              SameBy.email => s.sameEmail,
              SameBy.phone => s.samePhone,
              SameBy.name => s.sameName,
            }}',
    };
    // The one the lead has, or one that was picked from the list.
    for (final id in [lead.clientId, _client]) {
      final client = clients.where((c) => c.id == id).firstOrNull;
      if (client != null) {
        offered.putIfAbsent(client.id, () => s.useClient(client.name));
      }
    }
    final made = clientFromLead(lead, workspaceCurrency: _workspaceCurrency);
    return TapishDialog(
      title: s.wonTitle,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context, false),
        ),
        TapishButton(
          label: s.markWon,
          loading: _saving,
          loadingLabel: s.working,
          onPressed: _client == null ? null : _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(
            label: s.finalValue,
            controller: _value,
            error: _error,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [LengthLimitingTextInputFormatter(20)],
            onChanged: (_) => setState(() => _error = null),
            trailing: TapishButton(
              label: _currency,
              kind: ButtonKind.ghost,
              onPressed: () async {
                final code = await showTapishDialog<String>(
                  context,
                  (_) => const CurrencyDialog(),
                );
                if (code != null && mounted) setState(() => _currency = code);
              },
            ),
          ),
          TapishField(
            label: s.wonNote,
            controller: _note,
            lines: 2,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.client, style: TapishType.label.copyWith(color: c.ink)),
              for (final MapEntry(key: id, value: words) in offered.entries)
                TapishCheck(
                  kind: CheckKind.radio,
                  label: words,
                  value: _client == id,
                  onChanged: (_) => setState(() => _client = id),
                ),
              TapishCheck(
                kind: CheckKind.radio,
                label: s.newClientNamed(made.client['name']! as String),
                value: _client == '',
                onChanged: (_) => setState(() => _client = ''),
              ),
              if (clients.any((c) => !offered.containsKey(c.id)))
                TapishButton(
                  label: s.otherClient,
                  icon: TapishIcons.search,
                  kind: ButtonKind.ghost,
                  onPressed: () => _pickClient(clients),
                ),
            ],
          ),
          if (lead.marketplace case final name?)
            TapishBanner(
              icon: TapishIcons.lock,
              title: s.wonOnMarketplace(name),
            ),
        ],
      ),
    );
  }
}
