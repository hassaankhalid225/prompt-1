import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

/// Whose change was replaced by whose.
enum ConflictSide { bothMine, mineLost, mineKept }

/// A change to a field met another change to it, made without having seen it.
/// The later one was kept.
@immutable
class Conflict {
  const Conflict._(this._local, this._me);

  factory Conflict.of(LocalConflict local, {required String? me}) =>
      Conflict._(local, me);

  /// How long a notice is kept.
  static const Duration kept = Duration(days: 30);

  final LocalConflict _local;
  final String? _me;

  Map<String, Object?> get _fields => _local.fields;

  String get id => _local.id;

  /// The title of the lead.
  String get title => _local.title;
  SyncTable get table =>
      SyncTable.values.byName(_fields['record_table']! as String);
  String get recordId => _fields['record_id']! as String;
  String? get leadId => table == SyncTable.leads
      ? recordId
      : _local.record?['lead_id'] as String?;
  String get field => _fields['field']! as String;
  Object? get lostValue => _fields['lost_value'];
  Object? get keptValue => _fields['kept_value'];
  String? get lostName => _fields['lost_name'] as String?;
  String? get keptName => _fields['kept_name'] as String?;
  DateTime? get lostAt => switch (_fields['lost_at']) {
    final String time => DateTime.parse(time),
    _ => null,
  };
  DateTime get keptAt => DateTime.parse(_fields['created_at']! as String);
  bool get open => _fields['closed_at'] == null;

  ConflictSide get side => switch ((_fields['lost_by'], _fields['kept_by'])) {
    (final lost, final kept) when lost == kept => ConflictSide.bothMine,
    (final lost, _) when lost == _me => ConflictSide.mineLost,
    _ => ConflictSide.mineKept,
  };

  bool get onDevice => _local.record != null;
  bool get recordDeleted => _local.record?['deleted_at'] != null;

  /// The value of the field now.
  Object? get current {
    final record = _local.record ?? const {};
    return field == 'value'
        ? {'minor': record['value_minor'], 'currency': record['value_currency']}
        : record[field];
  }

  bool isCurrent(Object? value) => switch ((value, current)) {
    (final Map<String, Object?> a, final Map<String, Object?> b) => mapEquals(
      a,
      b,
    ),
    (final List<Object?> a, final List<Object?> b) => listEquals(a, b),
    (final a, final b) => a == b,
  };

  /// What to write to the record to give the field [value].
  Map<String, Object?> asChange(Object? value) => switch (value) {
    {'minor': final minor, 'currency': final currency} when field == 'value' =>
      {'value_minor': minor, 'value_currency': currency},
    _ => {field: value},
  };
}
