import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:tapish/core/server/row_server.dart';

/// Everything a person can take with them (SET-09). The records are read from
/// the server with the person's own access.
class Export {
  const Export(this._server, {this.audit});

  final RowServer _server;

  /// Reads the audit log, for who may have it.
  final Future<List<Map<String, Object?>>> Function(String id)? audit;

  /// The tables of a workspace, by the field that names the workspace.
  static const _tables = {
    'workspaces': 'id',
    'memberships': 'workspace_id',
    'onboarding': 'workspace_id',
    'goals': 'workspace_id',
    'profile_facts': 'workspace_id',
    'writing_samples': 'workspace_id',
    'leads': 'workspace_id',
    'notes': 'workspace_id',
    'drafts': 'workspace_id',
    'draft_versions': 'workspace_id',
    'templates': 'workspace_id',
    'clients': 'workspace_id',
    'contacts': 'workspace_id',
    'tasks': 'workspace_id',
    'messages': 'workspace_id',
    'suppressions': 'workspace_id',
    'sequences': 'workspace_id',
    'enrolments': 'workspace_id',
    'automations': 'workspace_id',
    'approvals': 'workspace_id',
    'activity': 'workspace_id',
    'busy_times': 'workspace_id',
    'bookings': 'workspace_id',
    'booking_pages': 'workspace_id',
    'notices': 'workspace_id',
    'senders': 'workspace_id',
    'autopilot': 'workspace_id',
    'paper_settings': 'workspace_id',
    'projects': 'workspace_id',
    'schedules': 'workspace_id',
    'papers': 'workspace_id',
    'paper_events': 'workspace_id',
    'payments': 'workspace_id',
    'time_entries': 'workspace_id',
    'costs': 'workspace_id',
    'chats': 'workspace_id',
    'chat_messages': 'workspace_id',
    'chat_cards': 'workspace_id',
    'change_history': 'workspace_id',
  };

  /// Tables that can grow past one answer of the server, by a field that
  /// orders them.
  static const _long = {
    'leads', 'notes', 'change_history', 'profile_facts', //
    'drafts', 'draft_versions', 'templates', 'clients', 'contacts', 'tasks',
    'messages', 'suppressions', 'sequences', 'enrolments',
    'automations', 'approvals', 'activity', 'notices',
    'busy_times', 'bookings', 'projects', 'schedules', 'papers',
    'paper_events', 'payments', 'time_entries', 'costs',
    'chats', 'chat_messages', 'chat_cards',
  };
  static const _asCsv = {
    'leads',
    'clients',
    'contacts',
    'tasks',
    'notes',
    'messages',
    'projects',
    'papers',
    'payments',
    'time_entries',
    'costs',
    'profile_facts', //
  };

  /// How the server keeps a record, of no use to a person.
  static const _inner = {'sync_id', 'versions'};

  static const _readMe = '''
Tapish export

json/  every record with all of its fields, one file for each kind.
csv/   leads, clients, contacts, tasks, notes, messages, projects, documents
       (papers), payments, times, costs and the profile for a spreadsheet program.

Dates are year-month-day and times are UTC. Amounts in fields that end in
"_minor" are in the smallest unit of their currency: 1050 with USD is 10.50.
Records with a "deleted_at" time were deleted in the app.
change_history holds what a record contained before each change.
audit_log holds who changed what, as far back as it is kept.
''';

  Future<Uint8List> workspace(String id) async {
    final archive = Archive();
    void add(String name, String text) =>
        archive.addFile(ArchiveFile.string(name, text));
    add('README.txt', _readMe);
    for (final MapEntry(key: table, value: field) in _tables.entries) {
      final rows = [
        for (final row in await _server.read(
          table,
          where: {field: id},
          orderBy: _long.contains(table) ? 'id' : null,
        ))
          {...row}..removeWhere((key, _) => _inner.contains(key)),
      ];
      add('json/$table.json', _pretty.convert(rows));
      if (_asCsv.contains(table)) add('csv/$table.csv', csv(rows));
    }
    if (audit case final read?) {
      add('json/audit_log.json', _pretty.convert(await read(id)));
    }
    return ZipEncoder().encodeBytes(archive);
  }

  Future<Uint8List> account(String id, String email) async {
    final account = await _server.read('accounts', where: {'id': id});
    final places = await _server.read('memberships', where: {'account_id': id});
    return utf8.encode(
      _pretty.convert({
        'email': email,
        'account': account.firstOrNull,
        'workspaces': [
          for (final place in places)
            {
              ...place,
              'name': (await _server.read(
                'workspaces',
                where: {'id': place['workspace_id']! as String},
              )).firstOrNull?['name'],
            }..remove('sync_id'),
        ],
      }),
    );
  }

  static const _pretty = JsonEncoder.withIndent('  ');

  /// A table for a spreadsheet program. A text that such a program would run
  /// as a formula gets an apostrophe in front.
  static String csv(List<Map<String, Object?>> rows) {
    String cell(Object? value) {
      var text = switch (value) {
        null => '',
        Map() || List() => jsonEncode(value),
        _ => '$value',
      };
      if (value is String && RegExp(r'^[=+\-@\t\r]').hasMatch(text)) {
        text = "'$text";
      }
      return RegExp('[",\r\n]').hasMatch(text)
          ? '"${text.replaceAll('"', '""')}"'
          : text;
    }

    final columns = {for (final row in rows) ...row.keys};
    final lines = [
      columns.map(cell).join(','),
      for (final row in rows)
        columns.map((column) => cell(row[column])).join(','),
    ];
    // The mark at the start tells spreadsheet programs that this is UTF-8.
    return '\uFEFF${lines.join('\r\n')}\r\n';
  }
}
