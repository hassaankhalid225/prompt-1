import 'package:flutter/foundation.dart';
import 'package:tapish/features/leads/domain/lead.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

/// One thing the app did by itself.
@immutable
class ActivityEntry {
  const ActivityEntry({
    required this.what,
    required this.why,
    required this.leadId,
    required this.age,
  });

  final String what;
  final String why;
  final String leadId;
  final Duration age;
}

@immutable
class Workspace {
  const Workspace({
    required this.name,
    required this.firstName,
    required this.leads,
    required this.activity,
    this.person = '',
    this.facts = const [],
  });

  factory Workspace.fromJson(Map<String, Object?> json) {
    final about = json['workspace']! as Map<String, Object?>;
    return Workspace(
      name: about['name']! as String,
      firstName: about['firstName']! as String,
      person: about['person']! as String,
      facts: [
        for (final (i, fact)
            in (json['profile']! as List).cast<Map<String, Object?>>().indexed)
          Fact(
            'sample-$i',
            FactKind.values.byName(fact['kind']! as String),
            {...fact}..remove('kind'),
          ),
      ],
      leads: [
        for (final l in (json['leads']! as List).cast<Map<String, Object?>>())
          Lead.fromJson(l),
      ],
      activity: [
        for (final a
            in (json['activity']! as List).cast<Map<String, Object?>>())
          ActivityEntry(
            what: a['what']! as String,
            why: a['why']! as String,
            leadId: a['lead']! as String,
            age: Duration(minutes: a['ageMinutes']! as int),
          ),
      ],
    );
  }

  final String name;
  final String firstName;
  final String person;

  /// The sample profile, for sample drafts.
  final List<Fact> facts;
  final List<Lead> leads;
  final List<ActivityEntry> activity;

  Lead? lead(String id) => leads.where((l) => l.id == id).firstOrNull;
}
