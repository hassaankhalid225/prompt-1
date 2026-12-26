import 'package:flutter/foundation.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';

/// How a client pays. The names are the ones of the database.
enum PayMethod { bank, paypal, wise, payoneer, link, cash, marketplace, other }

/// A client of the workspace, as it is on the device.
@immutable
class Client {
  const Client._(this._record);

  factory Client.of(LocalRecord record) => Client._(record);

  final LocalRecord _record;

  Map<String, Object?> get fields => _record.fields;
  String? _text(String field) {
    final text = fields[field] as String?;
    return text == null || text.isEmpty ? null : text;
  }

  DateTime? _time(String field) => switch (_text(field)) {
    final time? => DateTime.parse(time),
    null => null,
  };

  String get id => _record.id;
  bool get waiting => _record.waiting;
  String get name => fields['name']! as String;
  bool get isCompany => fields['kind'] != 'individual';
  String? get company => _text('company');
  String? get country => _text('country');
  String? get timeZone => _text('time_zone');
  String? get currency => _text('currency');
  int? get paymentDays => fields['payment_days'] as int?;
  PayMethod? get payMethod =>
      PayMethod.values.asNameMap()[fields['pay_method']];
  String? get paymentNotes => _text('payment_notes');
  Money? get hourly => switch (fields['hourly_minor']) {
    final int minor => Money(minor, fields['hourly_currency']! as String),
    _ => null,
  };
  String? get address => _text('address');
  String? get taxId => _text('tax_id');
  List<String> get tags =>
      (fields['tags'] as List<Object?>? ?? const []).cast<String>();

  /// Null when they work together directly.
  String? get marketplace => _text('marketplace');
  String? get wonFrom => _text('won_from');
  DateTime? get doNotContactAt => _time('do_not_contact_at');
  DateTime? get archivedAt => _time('archived_at');
  DateTime get addedAt => DateTime.parse(fields['created_at']! as String);
}

/// Somebody at a client.
@immutable
class Contact {
  const Contact._(this._record);

  factory Contact.of(LocalRecord record) => Contact._(record);

  final LocalRecord _record;

  Map<String, Object?> get _fields => _record.fields;
  String? _text(String field) {
    final text = _fields[field] as String?;
    return text == null || text.isEmpty ? null : text;
  }

  String get id => _record.id;
  bool get waiting => _record.waiting;
  String get clientId => _fields['client_id']! as String;
  String get name => _fields['name']! as String;
  String? get role => _text('role');
  String? get email => _text('email');
  String? get phone => _text('phone');
  bool get primary => _fields['is_primary'] as bool? ?? false;
  bool get getsInvoices => _fields['gets_invoices'] as bool? ?? false;
  DateTime get addedAt => DateTime.parse(_fields['created_at']! as String);
}

/// The primary person first, then the order in which they were added.
List<Contact> sortContacts(List<Contact> contacts) => contacts
  ..sort(
    (a, b) => a.primary != b.primary
        ? (a.primary ? -1 : 1)
        : a.addedAt.compareTo(b.addedAt),
  );

/// Why two clients may be the same (Rule C3).
enum SameBy { email, phone, name }

const _companyWords = {
  'ltd', 'limited', 'llc', 'inc', 'corp', 'plc', 'gmbh', 'sarl', 'sas', //
  'bv', 'ab', 'pty', 'pvt', 'private', 'co',
};

String _tidy(String text) => text
    .toLowerCase()
    .replaceAll('.', '')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .split(' ')
    .where((w) => w.isNotEmpty && !_companyWords.contains(w))
    .join(' ');

String? _digits(String? phone) {
  final digits = phone?.replaceAll(RegExp(r'\D'), '') ?? '';
  return digits.length < 7 ? null : digits;
}

/// Clients that a new one may be the same as, the surest first.
List<(Client, SameBy)> sameClients(
  Iterable<Client> clients,
  Iterable<Contact> contacts, {
  String? name,
  String? company,
  String? email,
  String? phone,
}) {
  final mail = email?.trim().toLowerCase();
  final digits = _digits(phone);
  final names = {
    for (final text in [name, company])
      if (text != null && _tidy(text).isNotEmpty) _tidy(text),
  };
  SameBy? why(Client client) {
    final people = contacts.where((p) => p.clientId == client.id);
    if (mail != null && mail.isNotEmpty && people.any((p) => p.email == mail)) {
      return SameBy.email;
    }
    if (digits != null && people.any((p) => _digits(p.phone) == digits)) {
      return SameBy.phone;
    }
    final held = [client.name, ?client.company].map(_tidy);
    return held.any(names.contains) ? SameBy.name : null;
  }

  return [
    for (final client in clients)
      if (why(client) case final reason?) (client, reason),
  ]..sort((a, b) => a.$2.index - b.$2.index);
}

/// What a client takes from the lead that was won (Rule P7).
({Map<String, Object?> client, Map<String, Object?>? contact}) clientFromLead(
  MyLead lead, {
  required String workspaceCurrency,
  Money? value,
  String? timeZone,
}) {
  final person = lead.clientName;
  final name = lead.company ?? person ?? lead.title;
  return (
    client: {
      'name': name.characters120,
      'kind': lead.company == null && person != null ? 'individual' : 'company',
      'country': ?lead.country,
      'time_zone': ?timeZone,
      'currency': value?.currency ?? lead.value?.currency ?? workspaceCurrency,
      'won_from': lead.id,
      'marketplace': ?lead.marketplace,
    },
    contact: person == null && lead.email == null
        ? null
        : {
            'name': (person ?? lead.email!).characters120,
            'email': ?lead.email?.trim().toLowerCase(),
            'phone': ?lead.phone,
            'is_primary': true,
            'gets_invoices': true,
          },
  );
}

extension on String {
  String get characters120 =>
      runes.length <= 120 ? this : String.fromCharCodes(runes.take(120));
}
