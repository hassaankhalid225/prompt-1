import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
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
class CurrencyDialog extends StatelessWidget {
  const CurrencyDialog({super.key});

  static Map<String, String> options(Strings s) => {
    for (final MapEntry(key: code, value: (name, _)) in currencies.entries)
      code: s.currencyRow(code, name),
  };

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return ChoiceDialog(
      title: s.currency,
      options: options(s),
      searchLabel: s.searchCurrencies,
      nothing: s.noCurrency,
    );
  }
}
