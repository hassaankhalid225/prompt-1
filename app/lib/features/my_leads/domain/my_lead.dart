import 'package:flutter/foundation.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/web_address.dart';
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
  LeadStage get stage =>
      LeadStage.values.asNameMap()[_fields['stage']] ?? LeadStage.fresh;
  DateTime get addedAt => DateTime.parse(_fields['created_at']! as String);
  String? get marketplace =>
      link == null ? null : WebAddress.marketplace(link!);

  Money? get value {
    final minor = _fields['value_minor'] as int?;
    return minor == null
        ? null
        : Money(minor, _fields['value_currency']! as String);
  }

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
    ].join(' ').toLowerCase();
    return words.every(text.contains);
  }
}

/// A note on a lead.
@immutable
class LeadNote {
  const LeadNote._(this._record);

  factory LeadNote.of(LocalRecord record) => LeadNote._(record);

  final LocalRecord _record;

  String get id => _record.id;
  bool get waiting => _record.waiting;
  String get leadId => _record.fields['lead_id']! as String;
  String get body => _record.fields['body']! as String;
  DateTime get addedAt =>
      DateTime.parse(_record.fields['created_at']! as String);

  /// Only its writer may change a note. One that was never sent is one's own.
  bool isBy(String? accountId) {
    final writer = _record.fields['created_by'];
    return writer == null || writer == accountId;
  }
}
