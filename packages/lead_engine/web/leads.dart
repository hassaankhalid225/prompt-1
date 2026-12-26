import 'dart:convert';
import 'dart:js_interop';

import 'package:lead_engine/lead_engine.dart';

// The table is generated once, in the app.
// ignore: avoid_relative_lib_imports
import '../../../app/lib/core/format/currencies.g.dart';

@JS('readLead')
external set _readLead(JSFunction function);

@JS('siteOf')
external set _siteOf(JSFunction function);

/// For the server: `readLead(json)` answers with what the simple rules found
/// and the score, `siteOf(link)` with the name of a marketplace or null.
/// Built with tool/build_server.sh.
void main() {
  _readLead = ((String json) {
    final work = jsonDecode(json) as Map<String, Object?>;
    final row = work['lead']! as Map<String, Object?>;
    final countries = work['countries']! as Map<String, Object?>;
    final skills = (work['skills']! as List<Object?>).cast<String>();
    final now = DateTime.parse(work['now']! as String);
    final today = DateTime.parse(work['today']! as String);
    final reading =
        SimpleReader(
          decimals: {
            for (final MapEntry(key: code, value: (_, digits))
                in currencies.entries)
              code: digits,
          },
          workspaceCurrency: work['currency']! as String,
          monthFirst: work['month_first']! as bool,
          countryCode: (name) =>
              countries[name.trim().toLowerCase()] as String?,
          mySkills: skills,
        ).read(
          switch (row['captured_text']) {
            final String text when text.isNotEmpty => text,
            _ => '${row['title']}\n\n${row['description']}',
          },
          link: row['link'] as String?,
          now: now,
          today: today,
        );
    final found = row['source'] == 'jobBoard'
        ? listingFields(reading.fields())
        : reading.fields();
    // What the way of the lead gave stays.
    final sources = {
      ...found['field_sources']! as Map<String, Object?>,
      ...row['field_sources']! as Map<String, Object?>,
    };
    final whole = {
      ...found,
      for (final MapEntry(:key, :value) in row.entries)
        if (!(value == null ||
            value is List && value.isEmpty ||
            value is Map && value.isEmpty))
          key: value,
      'timeline_stated':
          row['timeline_stated'] == true || found['timeline_stated'] == true,
      'field_sources': sources,
    };
    if (row['value_minor'] != null) {
      whole['budget_max_minor'] = row['budget_max_minor'];
    }
    found['needs_details'] =
        whole['value_minor'] == null &&
        (whole['skills'] as List<Object?>? ?? const []).isEmpty;
    final score = Scoring.score(
      LeadFacts.ofRow(whole),
      ScoringRules.of(
        work['rules'] as Map<String, Object?>?,
        currency: work['currency']! as String,
        minimumFixed: work['minimum_fixed'] as int?,
        minimumHourly: work['minimum_hourly'] as int?,
      ),
      now: now,
      today: today,
      mySkills: skills,
    );
    return jsonEncode({'facts': found, 'score': score.score});
  }).toJS;
  _siteOf = Marketplaces.ofLink.toJS;
}
