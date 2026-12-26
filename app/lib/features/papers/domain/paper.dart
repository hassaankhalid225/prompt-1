import 'package:flutter/foundation.dart';
import 'package:paper/paper.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/mail/domain/mail.dart';

export 'package:paper/paper.dart' show Amounts, Json;

/// The three documents. The names are the ones of the database.
enum PaperKind { proposal, contract, invoice }

enum PaperStatus {
  draft('draft'),
  sent('sent'),
  viewed('viewed'),
  accepted('accepted'),
  declined('declined'),
  expired('expired'),

  /// The client signed, we have not.
  signed('signed'),

  /// Both signed.
  complete('complete'),
  partial('partial'),
  paid('paid'),
  overdue('overdue'),
  cancelled('void');

  const PaperStatus(this.stored);

  /// "void" is a word of the language, so the names differ there.
  final String stored;

  static PaperStatus of(Object? value) =>
      values.where((s) => s.stored == value).firstOrNull ?? draft;
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value) : null;

/// A proposal, a contract or an invoice, as it is on the device.
@immutable
class Paper {
  const Paper(this.id, this.fields, {this.waiting = false});

  factory Paper.of(LocalRecord record) =>
      Paper(record.id, record.fields, waiting: record.waiting);

  final String id;
  final Json fields;
  final bool waiting;

  PaperKind get kind =>
      PaperKind.values.asNameMap()[fields['kind']] ?? PaperKind.proposal;
  PaperStatus get status => PaperStatus.of(fields['status']);
  String? get leadId => fields['lead_id'] as String?;
  String? get clientId => fields['client_id'] as String?;
  String? get projectId => fields['project_id'] as String?;
  String? get fromId => fields['from_id'] as String?;
  String? get scheduleId => fields['schedule_id'] as String?;
  String get title => fields['title'] as String? ?? '';

  /// Null before the first sending.
  String? get number => fields['number'] as String?;
  String get currency => fields['currency']! as String;
  Json get content => fields['content'] as Json? ?? const {};
  Amounts get amounts => Amounts.of(content);

  /// The whole price of a proposal or a contract, and what an invoice asks for.
  Money get amount =>
      Money(kind == PaperKind.invoice ? amounts.due : amounts.total, currency);
  int get paidMinor => (fields['paid_minor'] as num?)?.toInt() ?? 0;
  Money get paid => Money(paidMinor, currency);
  Money get balance => Money(amounts.due - paidMinor, currency);

  /// "Valid until", "Sign by" or "Due".
  DateTime? get endsOn => _time(fields['ends_on']);
  int? get days => (fields['days'] as num?)?.toInt();
  DateTime? get issuedOn => _time(fields['issued_on']);
  DateTime? get paidOn => _time(fields['paid_on']);

  /// As the client sees it.
  Json? get frozen => fields['frozen'] as Json?;
  int get sentVersion => (fields['sent_version'] as num?)?.toInt() ?? 0;
  String? get toEmail => fields['to_email'] as String?;
  String get toName => fields['to_name'] as String? ?? '';
  DateTime? get sentAt => _time(fields['sent_at']);
  DateTime? get firstSentAt => _time(fields['first_sent_at']);
  DateTime? get viewedAt => _time(fields['viewed_at']);
  DateTime? get answeredAt => _time(fields['answered_at']);
  int get views => (fields['views'] as num?)?.toInt() ?? 0;
  bool get linkOn => fields['link_on'] as bool? ?? true;
  bool get reminders => fields['reminders'] as bool? ?? false;
  DateTime get addedAt => DateTime.parse(fields['created_at']! as String);

  bool get isDraft => status == PaperStatus.draft;

  /// The client still has to do something.
  bool get isOut => const {
    PaperStatus.sent, PaperStatus.viewed, PaperStatus.partial, //
    PaperStatus.overdue,
  }.contains(status);
  bool get isOver => const {
    PaperStatus.accepted, PaperStatus.complete, PaperStatus.paid, //
    PaperStatus.declined, PaperStatus.expired, PaperStatus.cancelled,
  }.contains(status);

  /// A number of an invoice stays in the row of numbers.
  bool get canDelete =>
      isDraft && !(kind == PaperKind.invoice && number != null);
  bool get canTakeBack =>
      kind != PaperKind.invoice &&
      const {
        PaperStatus.sent, PaperStatus.viewed, PaperStatus.declined, //
        PaperStatus.expired, PaperStatus.signed,
      }.contains(status);
  bool get canVoid =>
      number != null &&
      paidMinor == 0 &&
      !const {
        PaperStatus.draft, PaperStatus.cancelled, PaperStatus.accepted, //
        PaperStatus.complete, PaperStatus.paid,
      }.contains(status);
  bool get takesPayment =>
      kind == PaperKind.invoice && !isDraft && status != PaperStatus.cancelled;

  /// The day that is over, on the device as on the server.
  bool isLate(DateTime today) =>
      kind == PaperKind.invoice &&
      isOut &&
      (endsOn?.isBefore(DateTime(today.year, today.month, today.day)) ?? false);
}

/// One line of the history of a paper. Its words can be a client's.
@immutable
class PaperEvent {
  const PaperEvent(this.id, this.fields);

  factory PaperEvent.of(LocalRecord record) =>
      PaperEvent(record.id, record.fields);

  final String id;
  final Json fields;

  String get paperId => fields['paper_id']! as String;
  String get what => fields['what']! as String;
  String get who => fields['who'] as String? ?? '';
  Json get facts => fields['facts'] as Json? ?? const {};
  int get version => (fields['sent_version'] as num?)?.toInt() ?? 1;
  DateTime get at => DateTime.parse(fields['at']! as String);
  String fact(String name) => '${facts[name] ?? ''}';
}

enum PaymentKind { payment, refund, writeOff }

@immutable
class Payment {
  const Payment(this.id, this.fields, {this.waiting = false});

  factory Payment.of(LocalRecord record) =>
      Payment(record.id, record.fields, waiting: record.waiting);

  final String id;
  final Json fields;
  final bool waiting;

  String get paperId => fields['paper_id']! as String;
  PaymentKind get kind =>
      PaymentKind.values.asNameMap()[fields['kind']] ?? PaymentKind.payment;
  int get minor => (fields['minor']! as num).toInt();
  DateTime get paidOn => DateTime.parse(fields['paid_on']! as String);
  PayMethod? get method => PayMethod.values.asNameMap()[fields['method']];
  String get note => fields['note'] as String? ?? '';
}

/// How often an invoice is made again.
enum Every {
  week,
  twoWeeks,
  month,
  quarter,
  year;

  /// The run after [day], counted from the first so that "the 31st" stays.
  DateTime after(DateTime first, DateTime day) {
    for (var n = 1; ; n++) {
      final next = switch (this) {
        week => DateTime(first.year, first.month, first.day + 7 * n),
        twoWeeks => DateTime(first.year, first.month, first.day + 14 * n),
        month => _month(first, n),
        quarter => _month(first, 3 * n),
        year => _month(first, 12 * n),
      };
      if (next.isAfter(day)) return next;
    }
  }

  static DateTime _month(DateTime first, int months) {
    final last = DateTime(first.year, first.month + months + 1, 0).day;
    return DateTime(
      first.year,
      first.month + months,
      first.day > last ? last : first.day,
    );
  }
}

/// An invoice that is made again and again.
@immutable
class Schedule {
  const Schedule(this.id, this.fields, {this.waiting = false});

  factory Schedule.of(LocalRecord record) =>
      Schedule(record.id, record.fields, waiting: record.waiting);

  final String id;
  final Json fields;
  final bool waiting;

  String get clientId => fields['client_id']! as String;
  String get name => fields['name']! as String;
  String get currency => fields['currency']! as String;
  Json get content => fields['content'] as Json? ?? const {};
  Money get amount => Money(Amounts.of(content).due, currency);
  int get days => (fields['days'] as num?)?.toInt() ?? 14;
  Every get every => Every.values.asNameMap()[fields['every']] ?? Every.month;
  DateTime get firstOn => DateTime.parse(fields['first_on']! as String);
  DateTime get nextOn => DateTime.parse(fields['next_on']! as String);
  DateTime? get endsOn => _time(fields['ends_on']);
  bool get isOn => fields['is_on'] as bool? ?? true;
  bool get automatic => fields['automatic'] as bool? ?? false;
  String get toEmail => fields['to_email'] as String? ?? '';
  String get toName => fields['to_name'] as String? ?? '';
  String? get problem => fields['problem'] as String?;
}

/// How the workspace writes its papers. One row, read and changed online.
@immutable
class PaperSettings {
  const PaperSettings(this.fields);

  final Json fields;

  String get prefix => fields['invoice_prefix'] as String? ?? 'INV-';
  int get firstInvoice => (fields['first_invoice'] as num?)?.toInt() ?? 1;
  int get days => (fields['days'] as num?)?.toInt() ?? 14;
  int get validDays => (fields['valid_days'] as num?)?.toInt() ?? 14;
  List<Json> get taxes => jsonList(fields['taxes']);
  String get reverseNote =>
      fields['reverse_note'] as String? ??
      'Reverse charge: the customer accounts for the tax.';
  List<Json> get pay => jsonList(fields['pay']);
  String get notes => fields['notes'] as String? ?? '';
  String get terms => fields['terms'] as String? ?? '';

  /// Null: the ones that come with the app.
  List<Json>? get clauses =>
      fields['clauses'] == null ? null : jsonList(fields['clauses']);
  List<int> get remindDays => [
    for (final day in fields['remind_days'] as List? ?? const [-3, 1, 7, 14])
      (day as num).toInt(),
  ];
  String get remindSubject => fields['remind_subject'] as String? ?? '';
  String get remindBody => fields['remind_body'] as String? ?? '';
  String get invoiceSubject => fields['invoice_subject'] as String? ?? '';
  String get invoiceBody => fields['invoice_body'] as String? ?? '';
  int get roundMinutes => (fields['round_minutes'] as num?)?.toInt() ?? 0;
}

List<Json> jsonList(Object? value) => [
  for (final item in value as List? ?? const []) {...(item as Json)},
];

/// Why a paper cannot be sent yet, as the server says it. Null when it can.
/// The page asks this first, so that nobody writes an email for nothing.
String? notReady(Paper paper, {required bool marketplace, DateTime? today}) {
  final content = paper.content;
  final items = jsonList(content['items']);
  final invoice = paper.kind == PaperKind.invoice;
  final amounts = paper.amounts;
  final now = today ?? DateTime.now();
  bool blank(Object? text) => (text as String? ?? '').trim().isEmpty;
  bool gap(Object? value) => switch (value) {
    final String text => text.contains('[['),
    final List<Object?> list => list.any(gap),
    final Map<String, Object?> map => map.values.any(gap),
    _ => false,
  };
  if (invoice
      ? paper.clientId == null
      : (paper.clientId ?? paper.leadId) == null) {
    return 'noClient';
  }
  if (marketplace) return 'marketplace';
  if (!invoice && blank(paper.title)) return 'noTitle';
  if (invoice && items.isEmpty) return 'noItems';
  if (!invoice &&
      jsonList(content['sections']).every((s) => blank(s['body']))) {
    return 'noText';
  }
  if (gap(content)) return 'fillIn';
  if (items.any((i) => blank(i['name']))) return 'noItemName';
  if (!amounts.isAllowed || amounts.total < 0) return 'belowZero';
  if (paper.endsOn?.isBefore(DateTime(now.year, now.month, now.day)) ?? false) {
    return 'dateOver';
  }
  if (invoice && content['pay'] == null && content['no_pay'] != true) {
    return 'noPay';
  }
  return null;
}

/// What the server says after a paper was sent, or why it was not.
@immutable
class SentPaper {
  const SentPaper(this.json);

  final Json json;

  String? get refused => json['refused'] as String?;
  String get number => json['number'] as String? ?? '';
  String get link => json['link'] as String? ?? '';
  String? get messageId => json['message'] as String?;

  /// For the reasons that are about the email.
  MailAnswer get mail => MailAnswer(json);
}

/// What a person does with a paper that was sent.
enum PaperAction {
  sign('sign'),
  takeBack('takeBack'),
  cancel('void'),
  linkOff('linkOff'),
  linkOn('linkOn'),
  linkReset('linkReset');

  const PaperAction(this.stored);

  final String stored;
}

/// The papers of a workspace on the server. Each call throws a SyncFailure
/// when it fails.
abstract interface class PapersServer {
  Future<SentPaper> send(String paperId, Json details);

  /// Null when it was done, or the reason why not.
  Future<String?> change(String paperId, PaperAction action, [Json details]);

  /// The key in the address of the client's page. Null before the first
  /// sending.
  Future<String?> key(String paperId);

  /// The page of a client with everything in it: [action] is look, on, off or
  /// reset.
  Future<PortalState> portal(String clientId, String action);

  /// Where the signed copy is. Null where the app prints it itself.
  Uri? signedCopy(String key);

  /// What the page "Signatures and record" is made of, where the app prints it.
  Json? record(String paperId);
}

@immutable
class PortalState {
  const PortalState({this.on = false, this.key, this.openedAt, this.refused});

  final bool on;
  final String? key;
  final DateTime? openedAt;
  final String? refused;
}

/// The first part of the address of each page.
String pageOf(PaperKind kind) => switch (kind) {
  PaperKind.proposal => 'p',
  PaperKind.contract => 'c',
  PaperKind.invoice => 'i',
};
