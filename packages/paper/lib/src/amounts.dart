/// The calculation of docs/prd/05_projects_time_invoices_portal.md, section
/// 8.4. The database has the same one (private.work_out) and both are tested
/// with test/amount_cases.json. Whole numbers only, never floating point.
library;

/// A piece of JSON.
typedef Json = Map<String, Object?>;

/// `part × times ÷ by`, with an exact half rounded away from zero.
int share(int part, int times, int by) {
  final top = BigInt.from(part) * BigInt.from(times);
  final bottom = BigInt.from(by);
  final half = (top.abs() * BigInt.two + bottom) ~/ (bottom * BigInt.two);
  return (top.isNegative ? -half : half).toInt();
}

/// The largest amount a paper may hold, in the smallest unit.
const mostMinor = 999999999999;

int _int(Object? value) => (value as num?)?.toInt() ?? 0;

/// A discount or a deposit: `{"percent": hundredths}` or `{"minor": amount}`.
int _cut(int of, Object? cut) {
  if (cut is! Map) return 0;
  final percent = cut['percent'];
  return percent == null ? _int(cut['minor']) : share(of, _int(percent), 10000);
}

/// One line of the items.
class LineAmount {
  const LineAmount(this.gross, this.discount);

  final int gross;
  final int discount;
  int get net => gross - discount;
}

/// One line of the taxes, worked out.
class TaxAmount {
  const TaxAmount(this.label, this.rate, this.minor, {required this.withheld});

  final String label;

  /// In thousandths of a percent.
  final int rate;
  final int minor;
  final bool withheld;
}

/// What a paper comes to.
class Amounts {
  const Amounts({
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.base,
    required this.taxes,
    required this.total,
    required this.withheld,
    required this.deducted,
    required this.deposit,
  });

  /// [content] as it is stored in the column of the same name. An optional
  /// item counts when it is picked.
  factory Amounts.of(Json content) {
    final items = (content['items'] as List? ?? const []).cast<Json>();
    final lines = <LineAmount>[];
    var subtotal = 0;
    var taxable = 0;
    for (final item in items) {
      final price = _int(item['price']);
      final gross = item['minutes'] == null
          ? share(price, _int(item['qty'] ?? 1000), 1000)
          : share(price, _int(item['minutes']), 60);
      final line = LineAmount(gross, _cut(gross, item['discount']));
      lines.add(line);
      if (!counts(item)) continue;
      subtotal += line.net;
      if (item['taxable'] as bool? ?? true) taxable += line.net;
    }
    final discount = _cut(subtotal, content['discount']);
    final base = subtotal == 0
        ? taxable
        : taxable - share(discount, taxable, subtotal);
    final reverse = content['reverse'] == true;
    final taxes = [
      for (final tax in (content['taxes'] as List? ?? const []).cast<Json>())
        if (!reverse || tax['withheld'] == true)
          TaxAmount(
            tax['label'] as String? ?? '',
            _int(tax['rate']),
            share(base, _int(tax['rate']), 100000),
            withheld: tax['withheld'] == true,
          ),
    ];
    int sum(bool withheld) => taxes
        .where((t) => t.withheld == withheld)
        .fold(0, (sum, t) => sum + t.minor);
    final total = subtotal - discount + sum(false);
    return Amounts(
      lines: lines,
      subtotal: subtotal,
      discount: discount,
      base: base,
      taxes: taxes,
      total: total,
      withheld: sum(true),
      deducted: (content['deducts'] as List? ?? const []).cast<Json>().fold(
        0,
        (sum, d) => sum + _int(d['minor']),
      ),
      deposit: _cut(total, content['deposit']),
    );
  }

  final List<LineAmount> lines;
  final int subtotal;
  final int discount;

  /// What tax is worked out on.
  final int base;
  final List<TaxAmount> taxes;
  final int total;

  /// What the client keeps back as tax.
  final int withheld;

  /// Deposits that were paid before.
  final int deducted;

  /// What a proposal asks for at the start.
  final int deposit;

  int get due => total - withheld - deducted;

  /// Whether an item is part of the sums.
  static bool counts(Json item) =>
      item['optional'] != true || item['picked'] == true;

  /// The rules of section 8.4 that a paper has to keep.
  bool get isAllowed =>
      due >= 0 &&
      discount >= 0 &&
      (subtotal < 0 ? discount == 0 : discount <= subtotal) &&
      deposit >= 0 &&
      deposit <= (total < 0 ? 0 : total) &&
      lines.every(
        (l) =>
            l.gross.abs() <= mostMinor &&
            l.discount >= 0 &&
            (l.discount == 0 || l.discount <= l.gross),
      ) &&
      subtotal.abs() <= mostMinor &&
      total.abs() <= mostMinor;

  /// As the database stores it.
  Json toJson() => {
    'subtotal': subtotal,
    'discount': discount,
    'base': base,
    'taxes': [
      for (final tax in taxes)
        {
          'label': tax.label,
          'rate': tax.rate,
          'minor': tax.minor,
          'withheld': tax.withheld,
        },
    ],
    'total': total,
    'withheld': withheld,
    'deducted': deducted,
    'deposit': deposit,
    'due': due,
    'lines': [for (final line in lines) line.net],
  };
}

/// Billable minutes of one entry (section 8.3, rule 8). [step] 0 rounds to
/// the nearest minute.
int billableMinutes(int seconds, {int step = 0, bool up = true}) {
  if (step == 0) return ((seconds + 30) ~/ 60).clamp(1, 1 << 30);
  final size = step * 60;
  final steps = up
      ? (seconds + size - 1) ~/ size
      : (seconds * 2 + size) ~/ (size * 2);
  return steps.clamp(1, 1 << 30) * step;
}
