import 'package:flutter/foundation.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';

enum ScorePart { budget, skills, client, clarity, timing, relationship }

@immutable
class ScoreReason {
  const ScoreReason(this.part, this.points, this.text);

  final ScorePart part;
  final int points;
  final String text;
}

@immutable
class ScoreFlag {
  const ScoreFlag(this.name, this.points, {this.note});

  final String name;
  final int points;

  /// Set when the user cleared the flag; it then takes nothing away.
  final String? note;
}

@immutable
class Lead {
  const Lead({
    required this.id,
    required this.title,
    required this.source,
    required this.origin,
    required this.score,
    required this.stage,
    required this.age,
    required this.parts,
    required this.flags,
    required this.text,
    this.country,
    this.contact,
    this.value,
    this.monthly = false,
    this.marketplace,
    this.duplicateOf,
    this.due,
    this.capReason,
  });

  factory Lead.fromJson(Map<String, Object?> json) {
    final value = json['value'] as Map<String, Object?>?;
    return Lead(
      id: json['id']! as String,
      title: json['title']! as String,
      source: json['source']! as String,
      origin: json['origin']! as String,
      country: json['country'] as String?,
      contact: json['contact'] as String?,
      score: json['score']! as int,
      stage: LeadStage.values.byName(json['stage']! as String),
      age: Duration(minutes: json['ageMinutes']! as int),
      value: value == null
          ? null
          : Money(value['minor']! as int, value['currency']! as String),
      monthly: json['monthly'] as bool? ?? false,
      parts: [
        for (final p in (json['parts']! as List).cast<Map<String, Object?>>())
          ScoreReason(
            ScorePart.values.byName(p['part']! as String),
            p['points']! as int,
            p['reason']! as String,
          ),
      ],
      flags: [
        for (final f in (json['flags']! as List).cast<Map<String, Object?>>())
          ScoreFlag(
            f['name']! as String,
            f['points']! as int,
            note: f['note'] as String?,
          ),
      ],
      text: json['text']! as String,
      marketplace: json['marketplace'] as String?,
      duplicateOf: json['duplicateOf'] as String?,
      due: json['due'] as String?,
      capReason: json['capReason'] as String?,
    );
  }

  final String id;
  final String title;
  final String source;
  final String origin;
  final String? country;
  final String? contact;
  final int score;
  final LeadStage stage;
  final Duration age;
  final Money? value;
  final bool monthly;
  final List<ScoreReason> parts;
  final List<ScoreFlag> flags;
  final String text;
  final String? marketplace;
  final String? duplicateOf;

  /// The follow-up that is due today, in words.
  final String? due;

  /// The deal-breaker that capped the score, in words.
  final String? capReason;

  HeatBand get band => HeatBand.of(score);

  /// The part that added the most points; the first one on a tie.
  ScoreReason get topReason =>
      parts.reduce((a, b) => b.points > a.points ? b : a);
}

/// Leads whose title, contact or text holds every word of [query], in [band]
/// when one is chosen, with the highest score first.
List<Lead> filterLeads(List<Lead> leads, {String query = '', HeatBand? band}) {
  final words = query.toLowerCase().split(RegExp(r'\s+'));
  return [
    for (final lead in leads)
      if ((band == null || lead.band == band) &&
          words.every(
            '${lead.title} ${lead.contact ?? ''} ${lead.text}'
                .toLowerCase()
                .contains,
          ))
        lead,
  ]..sort((a, b) => b.score.compareTo(a.score));
}
