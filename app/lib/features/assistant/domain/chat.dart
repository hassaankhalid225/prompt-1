import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/data/local_store.dart';

typedef Json = Map<String, Object?>;

Json _json(Object? value) => (value as Map?)?.cast<String, Object?>() ?? {};

/// A record that is named somewhere: its kind, id and title. The id of a
/// report and of a place is its address in the app.
@immutable
class About {
  const About(this.kind, this.id, this.title);

  static About? of(Object? value) => switch (value) {
    {
      'kind': final String kind,
      'id': final String id,
      'title': final String title,
    } =>
      About(kind, id, title),
    _ => null,
  };

  final String kind;
  final String id;
  final String title;

  Json get json => {'kind': kind, 'id': id, 'title': title};

  /// How it stands in the text of an answer.
  String get inText =>
      '[[$kind:$id|${title.replaceAll(RegExp(r'[\[\]|\n]'), ' ').trim()}]]';

  @override
  bool operator ==(Object other) =>
      other is About && other.kind == kind && other.id == id;
  @override
  int get hashCode => Object.hash(kind, id);
}

@immutable
class Chat {
  const Chat(this.id, this.fields);

  factory Chat.of(LocalRecord record) => Chat(record.id, record.fields);

  final String id;
  final Json fields;

  String get title => fields['title'] as String? ?? '';
  DateTime get lastAt =>
      DateTime.parse('${fields['last_at'] ?? fields['created_at']}').toLocal();
}

@immutable
class ChatMessage {
  const ChatMessage(this.id, this.fields);

  factory ChatMessage.of(LocalRecord record) =>
      ChatMessage(record.id, record.fields);

  final String id;
  final Json fields;

  String get chatId => fields['chat_id'] as String? ?? '';
  bool get isMine => fields['role'] == 'person';
  String get body => fields['body'] as String? ?? '';
  DateTime get at =>
      DateTime.parse('${fields['said_at'] ?? fields['created_at']}').toLocal();
  About? get about => About.of(fields['about']);
  List<About> get used => [
    for (final item in fields['used'] as List? ?? const []) ?About.of(item),
  ];
  bool get stopped => fields['stopped'] == true;
  bool get sample => fields['sample'] == true;

  /// 1, -1 or null.
  int? get rating => (fields['rating'] as num?)?.toInt();
}

/// The changes that can be prepared.
enum CardKind {
  task,
  editTask,
  note,
  stage,
  snooze,
  email,
  copy,
  proposal,
  invoice,
  sequence,
  automation;

  /// Has fields that can be changed on the card. The others open a screen of
  /// their own, where everything can be changed.
  bool get canEdit => switch (this) {
    invoice || sequence || automation => false,
    _ => true,
  };
}

enum CardState { waiting, done, cancelled, outdated }

@immutable
class ChatCard {
  const ChatCard(this.id, this.fields);

  factory ChatCard.of(LocalRecord record) => ChatCard(record.id, record.fields);

  final String id;

  /// All of the record. [values] is what the card would write.
  final Json fields;

  static const lasts = Duration(hours: 24);

  String get chatId => fields['chat_id'] as String? ?? '';
  String get messageId => fields['message_id'] as String? ?? '';
  CardKind? get kind => CardKind.values.asNameMap()[fields['kind']];
  About? get about => About.of(fields['about']);
  Json get values => _json(fields['fields']);
  Json get before => _json(fields['before']);
  String? get readFrom => fields['read_from'] as String?;
  int get linksRemoved => (fields['links_removed'] as num?)?.toInt() ?? 0;
  bool get edited => fields['edited'] == true;
  String? get resultId => fields['result_id'] as String?;
  CardState get state =>
      CardState.values.asNameMap()[fields['state']] ?? CardState.waiting;
  DateTime get madeAt => DateTime.parse('${fields['created_at']}');

  bool isOld(DateTime now) => now.difference(madeAt) >= lasts;
  bool waits(DateTime now) => state == CardState.waiting && !isOld(now);
}

final _links = RegExp(r'(?:https?://|www\.)[^\s<>"]+', caseSensitive: false);

/// The web addresses in a text, each once.
List<String> linksIn(String text) =>
    {for (final match in _links.allMatches(text)) match.group(0)!}.toList();

/// The texts of a card that a person would read somewhere else.
String cardText(ChatCard card) => [
  for (final key in const ['subject', 'body', 'title', 'notes'])
    if (card.values[key] case final String text) text,
].join('\n');
