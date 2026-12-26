import 'package:paper/paper.dart' show Json, billableMinutes;
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/papers/domain/clauses.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:uuid/uuid.dart';

String newId() => const Uuid().v4().substring(0, 8);

/// The payment details for a currency: the ones in it, or the first.
Json? payFor(List<Json> pay, String currency) =>
    pay.where((p) => p['currency'] == currency).firstOrNull ?? pay.firstOrNull;

/// What a new paper starts with.
Json startContent(
  PaperKind kind,
  PaperSettings settings, {
  required String currency,
  String? country,
  String? words,
}) => {
  if (kind == PaperKind.proposal) ...{
    'sections': [
      {'id': newId(), 'title': 'Your project', 'body': words ?? ''},
      {'id': newId(), 'title': 'What you get', 'body': ''},
      {'id': newId(), 'title': 'Timeline', 'body': ''},
    ],
    'next': 'contract',
  },
  if (kind == PaperKind.contract)
    'sections': settings.clauses ?? starterClauses(country),
  'items': <Json>[],
  'taxes': settings.taxes,
  if (kind == PaperKind.invoice) ...{
    'pay': ?payFor(settings.pay, currency),
    if (settings.notes.isNotEmpty) 'notes': settings.notes,
    if (settings.terms.isNotEmpty) 'terms': settings.terms,
  },
};

/// The line of a milestone on its invoice.
Json milestoneItem(Project project, Milestone milestone) => {
  'id': newId(),
  'name': milestone.name,
  'details': project.name,
  'qty': 1000,
  'price': milestone.minor ?? 0,
};

/// The time of a project that no invoice has yet, as lines: one for each task,
/// day or kind of work, whatever stands in the note.
List<({Json item, List<String> entries})> timeItems(
  Iterable<TimeEntry> entries, {
  required int hourly,
  required int step,
  required String unnamed,
}) {
  final groups = <String, List<TimeEntry>>{};
  for (final entry in entries) {
    (groups[entry.note.trim()] ??= []).add(entry);
  }
  return [
    for (final MapEntry(key: note, value: group) in groups.entries)
      (
        item: {
          'id': newId(),
          'name': note.isEmpty ? unnamed : note,
          'minutes': group.fold<int>(
            0,
            (sum, e) =>
                sum +
                billableMinutes(e.length(e.endedAt!).inSeconds, step: step),
          ),
          'price': hourly,
        },
        entries: [for (final e in group) e.id],
      ),
  ];
}

/// The tax rate "19" or "17.5" as it is stored, in thousandths of a percent.
/// Null when it is not a rate.
int? parseRate(String typed, NumberStyle style) =>
    _decimal(typed, 3, 100000, style);

/// The discount "10" or "12.5", in hundredths of a percent.
int? parsePercent(String typed, NumberStyle style) =>
    _decimal(typed, 2, 10000, style);

/// The quantity "2" or "1.5", in thousandths.
int? parseQuantity(String typed, NumberStyle style) =>
    _decimal(typed, 3, 99999999, style);

/// Only the decimal sign of the person counts: "1,500" is not guessed at.
int? _decimal(String typed, int decimals, int most, NumberStyle style) {
  final parts = typed.replaceAll(RegExp(r'[\s%]'), '').split(style.point);
  final rest = parts.length > 1 ? parts[1] : '';
  final digits = RegExp(r'^\d+$');
  if (parts.length > 2 ||
      parts.first.length > 8 ||
      !digits.hasMatch(parts.first) ||
      (rest.isNotEmpty && !digits.hasMatch(rest)) ||
      rest.length > decimals) {
    return null;
  }
  var value = int.parse(parts.first);
  for (var i = 0; i < decimals; i++) {
    value = value * 10 + (i < rest.length ? int.parse(rest[i]) : 0);
  }
  return value > most ? null : value;
}

/// "1.5" for a field, from 1500 thousandths.
String decimalText(int value, int decimals, NumberStyle style) {
  var unit = 1;
  for (var i = 0; i < decimals; i++) {
    unit *= 10;
  }
  final rest = '${value % unit}'
      .padLeft(decimals, '0')
      .replaceAll(RegExp(r'0+$'), '');
  return '${value ~/ unit}${rest.isEmpty ? '' : '${style.point}$rest'}';
}
