import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/currencies.g.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/onboarding/presentation/setup_page.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// ONB-02.
class RatesScreen extends ConsumerStatefulWidget {
  const RatesScreen({super.key});

  @override
  ConsumerState<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends ConsumerState<RatesScreen> {
  final _minimum = GlobalKey<SavingFieldState>();
  final _hourly = GlobalKey<SavingFieldState>();
  final _hours = GlobalKey<SavingFieldState>();
  final _income = GlobalKey<SavingFieldState>();
  final _projects = GlobalKey<SavingFieldState>();
  bool _notConverted = false;

  MyWorkspaceNotifier get _change => ref.read(myWorkspaceProvider.notifier);
  String get _currency => ref.read(myWorkspaceProvider).requireValue.currency;

  Future<void> _setCurrency(MyWorkspace workspace, String currency) async {
    if (currency == workspace.currency) return;
    final amounts =
        workspace.fact(FactKind.minimumProject) != null ||
        workspace.fact(FactKind.hourlyRate) != null ||
        workspace.incomeGoal != null;
    await saveTap(context, _change.setWorkspace({'currency': currency}));
    if (!mounted || _currency != currency) return;
    setState(() => _notConverted = amounts);
    // The numbers stay as typed and are kept in the new currency.
    for (final field in [_minimum, _hourly, _income]) {
      await field.currentState?.recheck();
    }
  }

  String? _amountError(String text) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    try {
      f.parseMoney(text, _currency);
      return null;
    } on AmountProblem catch (problem) {
      return switch (problem) {
        AmountProblem.notNumber => s.amountNotNumber(f.integer(1500)),
        AmountProblem.decimals => s.amountDecimals(
          _currency,
          Money(0, _currency).decimals,
        ),
        AmountProblem.notPositive => s.amountPositive,
        AmountProblem.tooLarge => s.amountTooLarge(f.integer(999999999)),
      };
    }
  }

  SavingField _amount({
    required GlobalKey key,
    required String label,
    required int example,
    required Money? stored,
    required bool enabled,
    required Future<void> Function(Money? amount) save,
  }) {
    final f = Formats.of(context);
    return SavingField(
      key: key,
      label: label,
      help: Strings.of(context).forExample(f.integer(example)),
      initial: stored == null ? '' : f.editable(stored),
      enabled: enabled,
      longest: 20,
      keyboard: const TextInputType.numberWithOptions(decimal: true),
      check: _amountError,
      save: (text) => save(text.isEmpty ? null : f.parseMoney(text, _currency)),
    );
  }

  Future<void> _saveRate(FactKind kind, Money? amount) => _change.setFact(
    kind,
    amount == null
        ? null
        : {'minor': amount.minor, 'currency': amount.currency},
  );

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final country = ref.watch(devicePlaceProvider).value?.country;
    return SetupPage(
      step: SetupStep.rates,
      title: s.ratesTitle,
      text: s.ratesText,
      parts: [_minimum, _hourly, _hours, _income, _projects],
      children: (context, workspace, enabled) {
        final most = workspace.withTeam ? 1000 : 168;
        final offered = {
          'USD',
          ?homeCurrency[country],
          'EUR',
          'GBP',
          workspace.currency,
        };
        return [
          Semantics(
            container: true,
            explicitChildNodes: true,
            label: s.currency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TapishSpace.s1h,
              children: [
                ExcludeSemantics(
                  child: Text(
                    s.currency,
                    style: TapishType.label.copyWith(color: c.ink),
                  ),
                ),
                Wrap(
                  spacing: TapishSpace.s2,
                  children: [
                    for (final code in offered)
                      PickChip(
                        text: code,
                        selected: code == workspace.currency,
                        onPressed: enabled
                            ? () => _setCurrency(workspace, code)
                            : null,
                      ),
                    PickChip(
                      text: s.more,
                      onPressed: enabled
                          ? () async {
                              final code = await showTapishDialog<String>(
                                context,
                                (_) => const CurrencyDialog(),
                              );
                              if (code != null) {
                                await _setCurrency(workspace, code);
                              }
                            }
                          : null,
                    ),
                  ],
                ),
                if (_notConverted)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      s.notConverted,
                      style: TapishType.caption.copyWith(color: c.ink2),
                    ),
                  ),
              ],
            ),
          ),
          _amount(
            key: _minimum,
            label: s.minimumProject,
            example: 300,
            stored: workspace.fact(FactKind.minimumProject)?.amount,
            enabled: enabled,
            save: (amount) => _saveRate(FactKind.minimumProject, amount),
          ),
          _amount(
            key: _hourly,
            label: s.hourlyRate,
            example: 25,
            stored: workspace.fact(FactKind.hourlyRate)?.amount,
            enabled: enabled,
            save: (amount) => _saveRate(FactKind.hourlyRate, amount),
          ),
          SavingField(
            key: _hours,
            label: s.weeklyHours,
            help: s.forExample(f.integer(20)),
            initial:
                '${workspace.fact(FactKind.capacity)?.fields['hours'] ?? ''}',
            enabled: enabled,
            longest: 6,
            keyboard: TextInputType.number,
            check: (text) => _whole(text, most) == null
                ? s.numberRange(f.integer(most))
                : null,
            save: (text) => _change.setFact(
              FactKind.capacity,
              text.isEmpty ? null : {'hours': _whole(text, most)},
            ),
          ),
          const SizedBox(height: TapishSpace.s2),
          Semantics(
            header: true,
            child: Text(
              s.goalsTitle,
              style: TapishType.titleSm.copyWith(color: c.ink),
            ),
          ),
          Text(s.goalsText, style: TapishType.body.copyWith(color: c.ink2)),
          _amount(
            key: _income,
            label: s.incomeGoal,
            example: 4000,
            stored: workspace.incomeGoal,
            enabled: enabled,
            save: _change.setIncomeGoal,
          ),
          SavingField(
            key: _projects,
            label: s.projectsGoal,
            help: s.forExample(f.integer(2)),
            initial: '${workspace.projectsGoal ?? ''}',
            enabled: enabled,
            longest: 4,
            keyboard: TextInputType.number,
            check: (text) => _whole(text, 99) == null
                ? s.numberRangeOrEmpty(f.integer(99))
                : null,
            save: (text) =>
                _change.setGoals({'projects_per_month': _whole(text, 99)}),
          ),
        ];
      },
    );
  }

  static int? _whole(String text, int most) {
    if (!RegExp(r'^\d+$').hasMatch(text)) return null;
    final value = int.parse(text);
    return value >= 1 && value <= most ? value : null;
  }
}

/// Every currency, with a search. Returns the code that was picked.
class CurrencyDialog extends StatefulWidget {
  const CurrencyDialog({super.key});

  @override
  State<CurrencyDialog> createState() => _CurrencyDialogState();
}

class _CurrencyDialogState extends State<CurrencyDialog> {
  String _typed = '';

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final rows = [
      for (final MapEntry(key: code, value: (name, _)) in currencies.entries)
        if (s.currencyRow(code, name) case final row
            when row.toLowerCase().contains(_typed.trim().toLowerCase()))
          (code, row),
    ];
    return TapishDialog(
      title: s.currency,
      actions: [
        TapishButton(
          label: s.goBack,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          TapishField(
            label: s.searchCurrencies,
            hint: s.searchCurrencies,
            showLabel: false,
            icon: TapishIcons.search,
            onChanged: (typed) => setState(() => _typed = typed),
          ),
          SizedBox(
            height: 280,
            child: rows.isEmpty
                ? Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Text(s.noCurrency, style: TapishType.body),
                  )
                : ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, i) => MenuRow(
                      label: rows[i].$2,
                      onPressed: () => Navigator.pop(context, rows[i].$1),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
