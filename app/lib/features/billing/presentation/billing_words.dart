import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String planWord(Strings s, PlanName plan) => switch (plan) {
  PlanName.free => s.planFree,
  PlanName.pro => s.planPro,
  PlanName.team => s.planTeam,
};

String periodWord(Strings s, PlanPeriod period) =>
    period == PlanPeriod.year ? s.planYearly : s.planMonthly;

String storeWord(Strings s, PayChannel channel) =>
    channel == PayChannel.appStore ? s.storeApple : s.storeGoogle;

String priceWords(
  Strings s,
  Formats f,
  Money money,
  PlanPeriod period, {
  String? text,
}) {
  final price = text ?? f.money(money);
  return period == PlanPeriod.year
      ? s.planPriceYear(price)
      : s.planPriceMonth(price);
}

String whyNot(Strings s, Object error) => switch (error) {
  BillingRefused(code: 'has_plan') => s.buyHasPlan,
  BillingRefused(code: 'service') => s.buyFailed,
  _ => s.planFailed,
};

/// One row of docs/04_PRD.md, section 4, with its value for each plan.
typedef PlanRow = ({String name, List<String> values});

List<PlanRow> planRows(Strings s, Formats f) {
  PlanRow row(String name, String free, String pro, String team) =>
      (name: name, values: [free, pro, team]);
  PlanRow all(String name, String value) => row(name, value, value, value);
  PlanRow counted(String name, int free, int pro, int team) =>
      row(name, f.integer(free), f.integer(pro), s.rowShared(f.integer(team)));
  return [
    row(s.rowPeople, f.integer(1), f.integer(1), s.rowPeopleFive),
    all(s.rowLeads, s.rowUnlimited),
    row(s.rowSent, s.rowSentFree, s.rowUnlimited, s.rowUnlimited),
    counted(s.rowDrafts, 5, 40, 150),
    counted(s.rowMessages, 10, 80, 300),
    counted(s.rowReadings, 30, 500, 2000),
    row(s.rowSequences, f.integer(1), s.rowUnlimited, s.rowUnlimited),
    row(s.rowLevel, s.rowLevelFree, s.rowLevelPaid, s.rowLevelPaid),
    row(s.rowRules, s.rowNo, s.rowYes, s.rowYes),
    row(s.rowSchedules, s.rowNo, s.rowYes, s.rowYes),
    row(s.rowTeam, s.rowNo, s.rowNo, s.rowYes),
    row(s.rowAudit, s.rowNo, s.rowNo, s.rowYes),
    all(s.rowExport, s.rowYes),
  ];
}
