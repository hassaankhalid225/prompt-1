/// How a paper writes numbers, amounts and dates. A paper has the formats of
/// the workspace, with the month always as a word.
class Writing {
  const Writing({
    this.dateStyle = 'dayMonthName',
    this.numberStyle = 'commaPoint',
    this.currency = 'USD',
    this.decimals = 2,
  });

  final String dateStyle;
  final String numberStyle;
  final String currency;
  final int decimals;

  static const _space = '\u00A0';

  (String, String) get _signs => switch (numberStyle) {
    'pointComma' => ('.', ','),
    'spaceComma' => (_space, ','),
    'apostrophePoint' => ("'", '.'),
    _ => (',', '.'),
  };

  String number(int value, int decimals) {
    final (group, point) = _signs;
    final digits = '${value.abs()}'.padLeft(decimals + 1, '0');
    final whole = digits.substring(0, digits.length - decimals);
    final out = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) out.write(group);
      out.write(whole[i]);
    }
    if (decimals > 0) {
      out
        ..write(point)
        ..write(digits.substring(digits.length - decimals));
    }
    return out.toString();
  }

  /// "1,500.00".
  String amount(int minor) => number(minor, decimals);

  /// "USD 1,500.00".
  String money(int minor) => '$currency$_space${amount(minor)}';

  /// A number kept in thousandths, without empty decimals.
  String thousandths(int value) => _short(value, 3);

  String _short(int value, int decimals) {
    var v = value;
    var d = decimals;
    while (d > 0 && v % 10 == 0) {
      v ~/= 10;
      d--;
    }
    return number(v, d);
  }

  /// A tax rate, kept in thousandths of a percent: "17.5%".
  String rate(int value) => '${_short(value, 3)}%';

  /// A discount, kept in hundredths of a percent.
  String percent(int value) => '${_short(value, 2)}%';

  /// "7:30".
  String hours(int minutes) =>
      '${minutes ~/ 60}:${'${minutes % 60}'.padLeft(2, '0')}';

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// [day] is "2027-01-07" or starts with it.
  String day(String day) {
    final [y, m, d] = day.substring(0, 10).split('-').map(int.parse).toList();
    final month = _months[m - 1];
    return switch (dateStyle) {
      'monthNameDay' || 'monthDaySlash' => '$month $d, $y',
      'iso' => '$y $month $d',
      _ => '$d $month $y',
    };
  }

  /// A moment for the record, always in UTC.
  String moment(String at) {
    final t = DateTime.parse(at).toUtc();
    String two(int n) => '$n'.padLeft(2, '0');
    return '${day(t.toIso8601String())}, '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)} UTC';
  }
}

/// The name of the file. Only plain letters, so that every system takes it.
String fileName(String number, String client, {int version = 1}) {
  String plain(String text) => text
      .replaceAll(RegExp('[^A-Za-z0-9._-]+'), '-')
      .replaceAll(RegExp('-+'), '-')
      .replaceAll(RegExp(r'^[-.]+|[-.]+$'), '');
  final name = plain(client);
  final who = name.length > 40
      ? name.substring(0, 40).replaceAll(RegExp(r'-$'), '')
      : name;
  final parts = [
    plain(number),
    if (who.isNotEmpty) who,
    if (version > 1) 'v$version',
  ];
  return '${parts.join('_')}.pdf';
}
