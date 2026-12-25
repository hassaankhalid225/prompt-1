import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/format/currencies.g.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

final Map<String, String> _countryCodes = {
  for (final MapEntry(key: code, value: (name, _)) in regions.entries)
    name.toLowerCase(): code,
  // As people write them.
  'usa': 'US',
  'uk': 'GB',
  'uae': 'AE',
};

/// The simple rules with the settings of this workspace.
SimpleReader readerFor(MyWorkspace? workspace) => SimpleReader(
  decimals: {
    for (final MapEntry(key: code, value: (_, digits)) in currencies.entries)
      code: digits,
  },
  workspaceCurrency: workspace?.currency ?? 'USD',
  monthFirst: switch (workspace?.formats.date) {
    DateStyle.monthNameDay || DateStyle.monthDaySlash => true,
    _ => false,
  },
  countryCode: (name) => _countryCodes[name.trim().toLowerCase()],
  mySkills: [
    for (final skill in workspace?.all(FactKind.skill) ?? const <Fact>[])
      skill.name,
  ],
);

/// A text that came in, with what was read from it.
class CapturedLead {
  const CapturedLead._(this.text, this.link, this.reading, this._title);

  /// [fallbackTitle] names a lead whose text has no line for a title.
  factory CapturedLead.read(
    SimpleReader reader,
    String text, {
    required DateTime now,
    required String Function(String? link) fallbackTitle,
    String? link,
  }) {
    final reading = reader.read(
      text,
      link: link,
      now: now,
      today: DateTime(now.year, now.month, now.day),
    );
    final found = link ?? reading.link;
    // A text that is only its link says nothing about the work.
    final onlyLink = text.trim().isEmpty || text.trim() == found;
    final title = onlyLink ? null : reading.title;
    return CapturedLead._(text, found, reading, title ?? fallbackTitle(found));
  }

  final String text;
  final String? link;
  final Reading reading;
  final String _title;

  LeadIdentity identity(DateTime now) => LeadIdentity(
    title: _title,
    capturedAt: now,
    link: link,
    email: _contact ? reading.email : null,
    budget: switch (reading.budget) {
      final budget? => '${budget.minor} ${budget.currency}',
      null => null,
    },
  );

  /// Contact details of a marketplace lead are not kept.
  bool get _contact => reading.marketplace == null;

  /// The fields of the new lead. A value that nobody stated has no field.
  Map<String, Object?> fields(LeadSource source) {
    final r = reading;
    final read = <String, Object?>{
      'value': r.budget?.minor,
      'skills': r.skills.isEmpty ? null : r.skills,
      'client_signals': r.client.toJson().isEmpty ? null : r.client.toJson(),
      'client_country': r.country,
      'client_email': _contact ? r.email : null,
      'client_phone': _contact ? r.phone : null,
      'relationship': r.relationship?.name,
      'posted_at': r.postedAt?.toUtc().toIso8601String(),
      'deadline': r.deadline?.toIso8601String().split('T').first,
    }..removeWhere((_, value) => value == null);
    return {
      'title': _title,
      'source': source.name,
      'captured_text': text,
      'link': ?link,
      for (final MapEntry(:key, :value) in read.entries)
        if (key != 'value') key: value,
      if (r.budget case final budget?) ...{
        'value_minor': budget.minor,
        'value_currency': budget.currency,
        'budget_max_minor': ?budget.maxMinor,
        'budget_kind': ?budget.kind?.name,
      },
      if (r.marketplace case final marketplace?) ...{
        'marketplace': marketplace,
        'marketplace_from': r.marketplaceFromLink ? 'link' : 'phrases',
      },
      if (r.timelineStated) 'timeline_stated': true,
      if (r.flags.isNotEmpty)
        'flags': {
          for (final MapEntry(:key, :value) in r.flags.entries) key.name: value,
        },
      'field_sources': {for (final key in read.keys) key: 'rules'},
      if (r.currencyAssumed || r.deadlineUnsure)
        'doubts': [
          if (r.currencyAssumed) 'currency',
          if (r.deadlineUnsure) 'deadline',
        ],
      if (r.budget == null && r.skills.isEmpty) 'needs_details': true,
    };
  }
}
