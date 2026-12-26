import 'package:flutter/foundation.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/domain/billing.dart';

typedef Json = Map<String, Object?>;

DateTime? _time(Object? at) => at is String ? DateTime.parse(at) : null;
List<Json> _rows(Object? of) => ((of as List?) ?? const []).cast<Json>();
List<String> _words(Object? of) => ((of as List?) ?? const []).cast<String>();

/// The fields a form can have. The first two are always there.
enum FieldKind {
  name,
  email,
  phone,
  company,
  website,
  service,
  budget,
  timeline,
  message,
  text,
  long,
  choice,
  choices,
  number,
  date,
  tick;

  bool get fixed => this == name || this == email;

  /// A form has at most one of these. Of the others it can have more.
  bool get once => index <= message.index;
  bool get hasOptions => const {
    service, budget, timeline, choice, choices, //
  }.contains(this);
}

/// One range of a budget field. Without [from] it is "up to", without [to]
/// "or more".
@immutable
class BudgetRange {
  const BudgetRange(this.from, this.to);

  final int? from;
  final int? to;

  bool get good =>
      (from != null || to != null) &&
      (from == null || from! >= 0) &&
      (to == null || to! >= (from ?? 0));
}

@immutable
class AskedField {
  const AskedField({
    required this.id,
    required this.kind,
    required this.label,
    this.help = '',
    this.required = false,
    this.options = const [],
    this.ranges = const [],
    this.currency,
  });

  factory AskedField.of(Json json) {
    final kind = FieldKind.values.asNameMap()[json['kind']] ?? FieldKind.text;
    final options = (json['options'] as List?) ?? const [];
    return AskedField(
      id: json['id']! as String,
      kind: kind,
      label: json['label']! as String,
      help: json['help'] as String? ?? '',
      required: json['required'] == true || kind.fixed,
      options: kind == FieldKind.budget ? const [] : options.cast<String>(),
      ranges: kind != FieldKind.budget
          ? const []
          : [
              for (final range in options.cast<Json>())
                BudgetRange(range['from'] as int?, range['to'] as int?),
            ],
      currency: json['currency'] as String?,
    );
  }

  final String id;
  final FieldKind kind;
  final String label;
  final String help;
  final bool required;
  final List<String> options;
  final List<BudgetRange> ranges;
  final String? currency;

  AskedField copyWith({
    String? label,
    String? help,
    bool? required,
    List<String>? options,
    List<BudgetRange>? ranges,
    String? currency,
  }) => AskedField(
    id: id,
    kind: kind,
    label: label ?? this.label,
    help: help ?? this.help,
    required: required ?? this.required,
    options: options ?? this.options,
    ranges: ranges ?? this.ranges,
    currency: currency ?? this.currency,
  );

  /// [words] writes a range as visitors read it.
  Json json(String Function(BudgetRange range, String currency) words) => {
    'id': id,
    'kind': kind.name,
    'label': label.trim(),
    if (help.trim().isNotEmpty) 'help': help.trim(),
    'required': required || kind.fixed,
    if (kind == FieldKind.budget) ...{
      'currency': currency,
      'options': [
        for (final range in ranges)
          {
            'label': words(range, currency!),
            'from': ?range.from,
            'to': ?range.to,
          },
      ],
    } else if (kind.hasOptions)
      'options': [
        for (final option in options)
          if (option.trim().isNotEmpty) option.trim(),
      ],
  };
}

enum FormStatus { draft, live, paused }

/// A contact form of the workspace.
@immutable
class LeadForm {
  LeadForm(this.json)
    : id = json['id']! as String,
      key = json['key']! as String,
      name = json['name']! as String,
      state = FormStatus.values.byName(json['state']! as String),
      draft = json['draft']! as Json,
      tags = _words(json['tags']),
      tell = _words(json['tell']),
      byEmail = json['by_email'] == true,
      entries = json['entries'] as int? ?? 0,
      lastAt = _time(json['last_at']);

  final Json json;
  final String id;
  final String key;
  final String name;
  final FormStatus state;

  /// The text and the fields as they are being worked on.
  final Json draft;
  final List<String> tags;
  final List<String> tell;
  final bool byEmail;

  /// In the last 30 days.
  final int entries;
  final DateTime? lastAt;

  List<AskedField> get fields => [
    for (final field in _rows(draft['fields'])) AskedField.of(field),
  ];
  String text(String key) => draft[key] as String? ?? '';

  /// Whether visitors see something else than the draft.
  bool get changed => json['live'] != null && '${json['live']}' != '$draft';
  bool get published => json['live'] != null;
}

@immutable
class LeadHook {
  LeadHook(Json json)
    : id = json['id']! as String,
      label = json['label']! as String,
      on = json['is_on'] == true,
      signed = json['signed'] == true,
      lastAt = _time(json['last_at']);

  final String id;
  final String label;
  final bool on;

  /// Whether each request needs a signature.
  final bool signed;
  final DateTime? lastAt;
}

/// What an endpoint needs. The server shows it once.
typedef HookKeys = ({String id, String token, String secret});

@immutable
class HookRequest {
  HookRequest(Json json)
    : at = _time(json['at'])!,
      result = json['result']! as String,
      leadId = json['lead'] as String?;

  final DateTime at;
  final String result;
  final String? leadId;
}

@immutable
class MailWay {
  MailWay(Json json)
    : address = json['address'] as String?,
      open = json['open'] == true,
      senders = _words(json['senders']);

  /// Null while the server has no address for mail.
  final String? address;

  /// Every email becomes a lead.
  final bool open;
  final List<String> senders;
}

@immutable
class ArrivedMail {
  ArrivedMail(Json json)
    : at = _time(json['at'])!,
      sender = json['sender']! as String,
      subject = json['subject']! as String,
      result = json['result']! as String,
      leadId = json['lead'] as String?;

  final DateTime at;
  final String sender;
  final String subject;
  final String result;
  final String? leadId;
}

enum HeldReason { sender, marketplace, gmail, spam, busy }

/// Something that arrived and waits for a look.
@immutable
class HeldItem {
  HeldItem(Json json)
    : id = json['id']! as String,
      isForm = json['kind'] == 'form',
      reason = HeldReason.values.byName(json['reason']! as String),
      sender = json['sender']! as String,
      title = json['title']! as String,
      words = json['words']! as String,
      via = json['via'] as String? ?? '',
      site = json['site'] as String?,
      at = _time(json['at'])!;

  final String id;
  final bool isForm;
  final HeldReason reason;
  final String sender;
  final String title;
  final String words;

  /// The name of the form.
  final String via;

  /// The marketplace that sent it.
  final String? site;
  final DateTime at;

  bool get canAdd => reason != HeldReason.gmail;
  bool get canAllow => !isForm && canAdd && reason != HeldReason.marketplace;
}

@immutable
class ImportRun {
  ImportRun(Json json)
    : id = json['id']! as String,
      file = json['file_name']! as String,
      person = json['person'] as String? ?? '',
      at = _time(json['at'])!,
      total = json['total']! as int,
      added = json['added']! as int,
      skipped = json['skipped']! as int,
      tag = json['tag']! as String,
      undone = json['undone_at'] != null,
      removed = json['removed'] as int? ?? 0,
      kept = json['kept'] as int? ?? 0,
      mine = json['mine'] == true;

  final String id;
  final String file;
  final String person;
  final DateTime at;
  final int total;
  final int added;
  final int skipped;
  final String tag;
  final bool undone;
  final int removed;
  final int kept;
  final bool mine;
}

enum HandoutMode { nobody, one, turns }

/// Who gets the leads that arrive.
@immutable
class Handout {
  Handout(Json? json)
    : mode =
          HandoutMode.values.asNameMap()[json?['mode']] ?? HandoutMode.nobody,
      people = _words(json?['people']);

  final HandoutMode mode;
  final List<String> people;
}

/// All the ways in which leads come by themselves.
@immutable
class LeadWays {
  LeadWays(this.json)
    : plan = PlanName.parse(json['plan']) ?? PlanName.free,
      mail = MailWay(json['mail']! as Json),
      forms = [for (final f in _rows(json['forms'])) LeadForm(f)],
      hooks = [for (final h in _rows(json['hooks'])) LeadHook(h)],
      held = [for (final h in _rows(json['held'])) HeldItem(h)],
      mails = [for (final m in _rows(json['mails'])) ArrivedMail(m)],
      imports = [for (final i in _rows(json['imports'])) ImportRun(i)],
      handout = Handout(json['handout'] as Json?);

  final Json json;
  final PlanName plan;
  final MailWay mail;
  final List<LeadForm> forms;
  final List<LeadHook> hooks;
  final List<HeldItem> held;
  final List<ArrivedMail> mails;
  final List<ImportRun> imports;
  final Handout handout;
}

/// The rules said no: plan, most, name_and_email, options and others.
class WayRefused extends ServerTrouble {
  const WayRefused(this.why);

  final String why;
}

abstract interface class WaysServer {
  Future<LeadWays> all(String workspaceId);

  /// new, save, publish, discard, pause, resume, copy, delete, restore.
  Future<LeadForm> changeForm(
    String workspaceId,
    String action, {
    String? id,
    Json data,
  });

  /// The keys come with "new" and "renew". Others: name, on, off, signed,
  /// unsigned, delete.
  Future<HookKeys?> changeHook(
    String workspaceId,
    String action, {
    String? id,
    String? label,
  });
  Future<List<HookRequest>> hookLog(String id);

  /// renew, open, close, allow, forget.
  Future<void> changeMail(String workspaceId, String action, [String? value]);

  /// add, allow, delete, undo. Returns the lead that was made.
  Future<String?> takeHeld(String id, String action);
  Future<int> clearHeld(String workspaceId);

  Future<void> startImport(
    String workspaceId, {
    required String id,
    required String file,
    required int total,
    required String tag,
    required bool contacted,
    required String declaration,
  });

  /// Up to 200 rows. Sending the same rows again adds nothing.
  Future<void> importRows(String id, List<Json> rows);
  Future<({int removed, int kept})> undoImport(String id, {bool again});
  Future<void> setHandout(
    String workspaceId,
    HandoutMode mode,
    List<String> people,
  );
}

/// How a range reads: "Up to EUR 1,000", in the formats of the workspace.
String rangeWords(
  Formats f,
  BudgetRange range,
  String currency, {
  required String Function(String amount) upTo,
  required String Function(String amount) orMore,
}) {
  String amount(int minor) => f.money(Money(minor, currency));
  return switch ((range.from, range.to)) {
    (null, final to?) => upTo(amount(to)),
    (final from?, null) => orMore(amount(from)),
    (final from?, final to?) => '${amount(from)} – ${amount(to)}',
    _ => '',
  };
}
