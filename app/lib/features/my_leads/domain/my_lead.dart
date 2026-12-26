import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/data/local_store.dart';

/// A lead of the signed-in person, as it is on the device.
@immutable
class MyLead {
  const MyLead._(this._record);

  factory MyLead.of(LocalRecord record) => MyLead._(record);

  final LocalRecord _record;

  Map<String, Object?> get _fields => _record.fields;
  String? _text(String field) {
    final text = _fields[field] as String?;
    return text == null || text.isEmpty ? null : text;
  }

  String get id => _record.id;

  /// Has a change that has not reached the server.
  bool get waiting => _record.waiting;
  String get title => _fields['title']! as String;
  String? get description => _text('description');
  String? get link => _text('link');
  String? get clientName => _text('client_name');
  String? get company => _text('client_company');
  String? get email => _text('client_email');
  String? get phone => _text('client_phone');

  /// The form, the file or the program it came through.
  String? get via => _text('via');

  /// Nobody proved that the address is the client's: it was typed into a form
  /// or read from the text of an email.
  bool get addressUnproven =>
      const {'typed', 'read'}.contains(_fields['address_state']);

  /// The board ended the listing, and its text is gone from here.
  bool get listingClosed => _text('listing_closed_at') != null;

  /// A lead that this one looks like.
  String? get looksLike => _text('looks_like');
  LeadStage get stage =>
      LeadStage.values.asNameMap()[_fields['stage']] ?? LeadStage.fresh;
  DateTime get addedAt => DateTime.parse(_fields['created_at']! as String);

  DateTime? _time(String field) => switch (_text(field)) {
    final time? => DateTime.parse(time),
    null => null,
  };

  /// The score the server knows, for automations.
  int? get notedScore => _fields['score'] as int?;

  bool get isNew => stage == LeadStage.fresh;

  /// When it came into its stage.
  DateTime get stageAt => _time('stage_at') ?? addedAt;
  DateTime? get closedAt => _time('closed_at');

  /// When it first left New for the client. The server keeps this; a change it
  /// has not seen yet says it by its stage.
  DateTime? get contactedAt => isNew
      ? null
      : _time('contacted_at') ??
            switch (stage) {
              LeadStage.contacted ||
              LeadStage.proposalSent ||
              LeadStage.negotiating ||
              LeadStage.won => stageAt,
              _ => null,
            };

  /// When the client first answered.
  DateTime? get repliedAt => isNew
      ? null
      : _time('replied_at') ??
            (stage == LeadStage.negotiating || stage == LeadStage.won
                ? stageAt
                : null);

  /// The furthest stage it ever reached.
  LeadStage get furthest {
    if (isNew) return stage;
    const order = [
      LeadStage.fresh, LeadStage.contacted, LeadStage.proposalSent, //
      LeadStage.negotiating, LeadStage.won,
    ];
    final kept = order.indexWhere((s) => s.name == _fields['furthest']);
    final now = stage == LeadStage.lost ? 1 : order.indexOf(stage);
    final far = kept > now ? kept : now;
    return order[far < 0 ? 0 : far];
  }

  /// The score it had when the person decided about it. Null while it is new.
  int? get decidedScore =>
      isNew ? null : (_fields['decided_score'] as num?)?.toInt() ?? notedScore;
  DateTime? get snoozedUntil => _time('snoozed_until');
  String? get clientId => _text('client_id');

  /// The person of the team it belongs to.
  String? get assignedTo => _text('assigned_to');

  /// What it was won for, when that is not its value.
  Money? get wonValue => switch (_fields['won_minor']) {
    final int minor => Money(minor, _fields['won_currency']! as String),
    _ => null,
  };
  String? get lostReason => _text('lost_reason');

  /// What was said about how it ended.
  String? get closeNote => _text('close_note');

  /// When its title, value or contact was last changed by a person.
  DateTime? get editedAt {
    DateTime? last;
    for (final field in const [
      'title', 'value_minor', 'client_name', 'client_email', 'client_phone', //
    ]) {
      if (_map('versions')[field] case {
        'at': final String time,
        'by': String(),
      }) {
        final at = DateTime.parse(time);
        if (last == null || at.isAfter(last)) last = at;
      }
    }
    return last;
  }

  /// From the link when the tag was not stored: leads from before there were
  /// tags.
  String? get marketplace => _text('marketplace') ?? Marketplaces.ofLink(link);
  LeadSource get source =>
      LeadSource.values.asNameMap()[_fields['source']] ?? LeadSource.typed;

  /// The text as it came in.
  String? get captured => _text('captured_text');
  String? get country => _text('client_country');
  List<String> get skills => _words('skills');
  List<String> get tags => _words('tags');
  Relationship? get relationship =>
      Relationship.values.asNameMap()[_fields['relationship']];
  ClientSignals get client => ClientSignals.fromJson(_map('client_signals'));
  Set<String> get clearedFlags => _words('cleared_flags').toSet();
  bool get needsDetails => _fields['needs_details'] as bool? ?? false;

  /// Whether the client asked for replies without AI. Null until somebody
  /// looked.
  bool? get noAi => _fields['no_ai'] as bool?;

  /// False for a board that does not let AI read its text.
  bool get aiMayRead => _fields['ai_reading_allowed'] as bool? ?? true;
  bool get aiHasRead => _fields['ai_read_at'] != null;

  /// Goes up when the words of the lead change.
  int get wordsVersion => switch (_map('versions')['description']) {
    {'v': final int version} => version,
    _ => 0,
  };

  /// Who gave a value, when it was not a person.
  Map<String, Object?> get fieldSources => _map('field_sources');
  List<String> get doubts => _words('doubts');

  List<String> _words(String field) =>
      (_fields[field] as List<Object?>? ?? const []).cast<String>();
  Map<String, Object?> _map(String field) =>
      _fields[field] as Map<String, Object?>? ?? const {};

  Budget? get budget {
    final minor = _fields['value_minor'] as int?;
    final currency = _text('value_currency');
    if (minor == null || currency == null) return null;
    return Budget(
      minor,
      currency,
      maxMinor: _fields['budget_max_minor'] as int?,
      kind: BudgetKind.values.asNameMap()[_fields['budget_kind']],
    );
  }

  Money? get value => switch (budget) {
    final budget? => Money(budget.minor, budget.currency),
    null => null,
  };

  LeadFacts get facts => LeadFacts(
    title: title,
    source: source,
    captured: captured ?? '',
    description: description ?? '',
    budget: budget,
    skills: skills,
    client: client,
    clientCountry: country,
    relationship: relationship,
    postedAt: switch (_text('posted_at')) {
      final time? => DateTime.parse(time),
      null => null,
    },
    deadline: deadline,
    timelineStated: _fields['timeline_stated'] as bool? ?? false,
    deliverablesStated: _fields['deliverables_stated'] as bool?,
    marketplace: marketplace,
    flags: {
      for (final MapEntry(:key, :value) in _map('flags').entries)
        ?TextFlag.values.asNameMap()[key]: '$value',
    },
    cleared: clearedFlags,
  );

  LeadIdentity get identity => LeadIdentity(
    title: title,
    capturedAt: addedAt,
    link: link,
    client: clientName,
    company: company,
    email: email,
    budget: budget == null ? null : '${budget!.minor} ${budget!.currency}',
  );

  /// Whether nothing differs that a score or a list row shows.
  bool sameAs(MyLead other) =>
      _fields.length == other._fields.length &&
      _fields.entries.every((field) {
        final value = other._fields[field.key];
        return field.value == value ||
            (value is! String &&
                value is! num &&
                jsonEncode(field.value) == jsonEncode(value));
      });

  DateTime? get deadline {
    final day = _text('deadline');
    return day == null ? null : DateTime.parse(day);
  }

  /// Everything a search looks at.
  bool matches(String typed) {
    final words = typed.toLowerCase().split(RegExp(r'\s+'));
    final text = [
      title,
      ?clientName,
      ?company,
      ?email,
      ?description,
      ?captured,
      ...skills,
      ...tags,
    ].join(' ').toLowerCase();
    return words.every(text.contains);
  }
}

/// A note on a lead or a client.
@immutable
class LeadNote {
  const LeadNote._(this._record);

  factory LeadNote.of(LocalRecord record) => LeadNote._(record);

  final LocalRecord _record;

  String get id => _record.id;
  bool get waiting => _record.waiting;
  String? get leadId => _record.fields['lead_id'] as String?;
  String? get clientId => _record.fields['client_id'] as String?;
  String get body => _record.fields['body']! as String;
  DateTime get addedAt =>
      DateTime.parse(_record.fields['created_at']! as String);

  /// Only its writer may change a note. One that was never sent is one's own.
  bool isBy(String? accountId) {
    final writer = _record.fields['created_by'];
    return writer == null || writer == accountId;
  }
}
