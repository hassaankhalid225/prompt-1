import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/currencies.g.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// What is wrong with a typed amount, or null.
String? amountError(BuildContext context, String text, String currency) {
  final s = Strings.of(context);
  final f = Formats.of(context);
  try {
    f.parseMoney(text, currency);
    return null;
  } on AmountProblem catch (problem) {
    return switch (problem) {
      AmountProblem.notNumber => s.amountNotNumber(f.integer(1500)),
      AmountProblem.decimals => s.amountDecimals(
        currency,
        Money(0, currency).decimals,
      ),
      AmountProblem.notPositive => s.amountPositive,
      AmountProblem.tooLarge => s.amountTooLarge(f.integer(999999999)),
    };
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
