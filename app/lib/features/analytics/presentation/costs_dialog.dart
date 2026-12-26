import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/analytics/data/analytics.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/presentation/period_dialog.dart';
import 'package:tapish/features/analytics/presentation/report_words.dart';
import 'package:tapish/features/crm/domain/task.dart' show dayText;
import 'package:tapish/features/crm/presentation/task_form.dart' show DateField;
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// ANA-12: what was spent on finding work.
Future<void> showCosts(BuildContext context) =>
    showTapishDialog<void>(context, (_) => const _CostsDialog());

class _CostsDialog extends ConsumerStatefulWidget {
  const _CostsDialog();

  @override
  ConsumerState<_CostsDialog> createState() => _CostsDialogState();
}

class _CostsDialogState extends ConsumerState<_CostsDialog> {
  final _amount = TextEditingController();
  final _note = TextEditingController();

  /// The one that is changed; null for a new one or none.
  Cost? _cost;
  bool _form = false;
  String? _currency;
  String _origin = '';
  DateTime? _day;
  String? _amountError;
  String? _dayError;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _open(Cost? cost, Books books) => setState(() {
    final f = Formats.of(context);
    _cost = cost;
    _form = true;
    _amount.text = cost == null ? '' : f.editable(cost.amount);
    _note.text = cost?.note ?? '';
    _origin = cost?.origin ?? '';
    _day = cost?.day ?? books.today;
    _currency =
        cost?.amount.currency ??
        ref.read(myWorkspaceProvider).requireValue.currency;
    _amountError = _dayError = null;
  });

  Future<void> _save(Books books) async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    setState(() {
      _amountError = amountError(s, f, _amount.text, _currency!);
      _dayError = _day == null || _day!.isAfter(books.today)
          ? s.costFuture
          : null;
    });
    final money = _amountError == null
        ? f.parseMoney(_amount.text, _currency!)
        : null;
    if (money == null || _dayError != null) return;
    await ref.read(costChangesProvider)?.save(_cost?.id, {
      'minor': money.minor,
      'currency': money.currency,
      'spent_on': dayText(_day!),
      'origin': _origin.isEmpty ? null : _origin,
      'note': _note.text.trim().isEmpty ? null : _note.text.trim(),
    });
    if (mounted) setState(() => _form = false);
  }

  Future<void> _remove(Cost cost) async {
    final s = Strings.of(context);
    final changes = ref.read(costChangesProvider);
    final page = Navigator.of(context).context;
    await changes?.remove(cost.id);
    if (!mounted || !page.mounted) return;
    // The message with "Undo" stands under a dialog, so this one goes.
    Navigator.pop(context);
    showTapishSnack(
      page,
      s.costRemoved,
      action: s.undo,
      onAction: () => unawaited(changes?.bringBack(cost.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final books = ref.watch(booksProvider).value;
    if (books == null) return const SizedBox.shrink();
    if (!_form) {
      return TapishDialog(
        title: s.costTitle,
        text: books.costs.isEmpty ? s.costEmpty : null,
        actions: [
          TapishButton(
            label: s.close,
            kind: ButtonKind.secondary,
            onPressed: () => Navigator.pop(context),
          ),
          TapishButton(label: s.costAdd, onPressed: () => _open(null, books)),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final cost in books.costs)
              MenuRow(
                label: f.money(cost.amount),
                detail: [
                  s.costOf(
                    cost.origin.isEmpty
                        ? s.originGeneral
                        : originWord(s, cost.origin),
                    f.day(cost.day),
                  ),
                  if (cost.note.isNotEmpty) cost.note,
                ].join('\n'),
                onPressed: () => _open(cost, books),
              ),
          ],
        ),
      );
    }
    final origins = costOrigins(s, books);
    return TapishDialog(
      title: _cost == null ? s.costAdd : s.costChange,
      actions: [
        if (_cost case final cost?)
          TapishButton(
            label: s.costDelete,
            kind: ButtonKind.destructive,
            onPressed: () => _remove(cost),
          ),
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.secondary,
          onPressed: () => setState(() => _form = false),
        ),
        TapishButton(label: s.saveChanges, onPressed: () => _save(books)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(
            label: s.costAmount,
            controller: _amount,
            error: _amountError,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          ChoiceField<String>(
            label: s.currency,
            value: _currency,
            options: CurrencyDialog.options(s),
            searchLabel: s.searchCurrencies,
            onPicked: (code) => setState(() => _currency = code),
          ),
          DateField(
            label: s.costDay,
            value: _day,
            needed: true,
            onChanged: (day) => setState(() => _day = day),
          ),
          if (_dayError != null)
            Text(
              _dayError!,
              style: TapishType.bodySm.copyWith(color: c.crimson),
            ),
          ChoiceField<String>(
            label: s.filterOrigin,
            value: _origin,
            options: origins,
            searchLabel: origins.length > 8 ? s.searchPapers : null,
            onPicked: (origin) => setState(() => _origin = origin),
          ),
          TapishField(
            label: s.costNoteLabel,
            controller: _note,
            hint: s.costHint,
            inputFormatters: [LengthLimitingTextInputFormatter(200)],
          ),
        ],
      ),
    );
  }
}
