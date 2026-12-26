import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/calendar/domain/calendar_item.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension ItemKindWords on ItemKind {
  String word(Strings s) => switch (this) {
    ItemKind.task => s.kindTask,
    ItemKind.followUp => s.kindFollowUp,
    ItemKind.email => s.kindEmail,
    ItemKind.booking => s.kindBooking,
    ItemKind.busy => s.kindBusy,
  };

  TapishIconData get icon => switch (this) {
    ItemKind.task => TapishIcons.check,
    ItemKind.followUp => TapishIcons.send,
    ItemKind.email => TapishIcons.mail,
    ItemKind.booking => TapishIcons.user,
    ItemKind.busy => TapishIcons.lock,
  };
}

extension MeetingPlaceWords on MeetingPlace {
  String word(Strings s) => switch (this) {
    MeetingPlace.video => s.placeVideo,
    MeetingPlace.phone => s.placePhone,
    MeetingPlace.person => s.placePerson,
    MeetingPlace.later => s.placeLater,
  };
}

extension QuestionKindWords on QuestionKind {
  String word(Strings s) => switch (this) {
    QuestionKind.short => s.kindShort,
    QuestionKind.long => s.kindLong,
    QuestionKind.choice => s.kindChoice,
    QuestionKind.phone => s.kindPhone,
  };
}

/// "Europe/Amsterdam" as a person reads it.
String zoneWords(String zone) => zone.replaceAll('_', ' ');

String itemTitle(Strings s, CalendarItem item) =>
    item.title.isEmpty ? s.kindBusy : item.title;

/// "10:00", "10:00 to 10:30", or nothing for a whole day.
String itemTime(Strings s, Formats f, CalendarItem item) => item.allDay
    ? s.allDay
    : item.starts == item.ends
    ? f.time(item.starts)
    : s.timeRange(f.time(item.starts), f.time(item.ends));

/// The time of a booking on the clock of the visitor.
String? theirTime(Strings s, Formats f, CalendarItem item) =>
    switch (item.booking) {
      final b? => s.timeFor(
        f.time(inZone(b.starts, b.zone)),
        b.name.split(' ').first,
      ),
      null => null,
    };

String itemSpoken(Strings s, Formats f, CalendarItem item, DateTime now) => [
  s.itemSpoken(
    item.kind.word(s),
    itemTitle(s, item),
    item.allDay
        ? dayWords(s, f, item.starts, now)
        : s.dayAtTime(dayWords(s, f, item.starts, now), itemTime(s, f, item)),
  ),
  ?theirTime(s, f, item),
  ?itemOver(s, item, now),
].join(', ');

/// "Done" or "Past". A task that is late is not past.
String? itemOver(Strings s, CalendarItem item, DateTime now) => item.over
    ? s.itemDone
    : item.kind != ItemKind.task &&
          item.starts != item.ends &&
          !item.ends.isAfter(now)
    ? s.itemPast
    : null;
