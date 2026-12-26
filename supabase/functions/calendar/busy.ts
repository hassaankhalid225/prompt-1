import ICAL from "ical.js";

/** From, until, and whether it is about whole days. */
export type Busy = [string, string, boolean];

const day = 86_400_000;

function known(zone: string): boolean {
  try {
    new Intl.DateTimeFormat("en", { timeZone: zone });
    return true;
  } catch {
    return false;
  }
}

/** The moment at which a clock in [zone] shows this time. */
export function clockIn(zone: string, wall: number): number {
  const form = new Intl.DateTimeFormat("en-GB", {
    timeZone: zone,
    hourCycle: "h23",
    year: "numeric",
    month: "numeric",
    day: "numeric",
    hour: "numeric",
    minute: "numeric",
    second: "numeric",
  });
  const shows = (at: number) => {
    const p = Object.fromEntries(form.formatToParts(at).map(({ type, value }) => [type, Number(value)]));
    return Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute, p.second);
  };
  let at = wall - (shows(wall) - wall);
  at -= shows(at) - wall;
  return at;
}

function moment(time: ICAL.Time, zone: string): number {
  if (time.zone === ICAL.Timezone.utcTimezone) return time.toUnixTime() * 1000;
  const wall = Date.UTC(time.year, time.month - 1, time.day, time.hour, time.minute, time.second);
  if (time.isDate) return clockIn(zone, Date.UTC(time.year, time.month - 1, time.day));
  // A calendar can name its zones as it likes. A name everyone knows is more certain than its table.
  const name = time.zone?.tzid ?? "";
  if (name !== "" && name !== "floating" && known(name)) return clockIn(name, wall);
  return time.zone && time.zone !== ICAL.Timezone.localTimezone
    ? time.toUnixTime() * 1000
    : clockIn(zone, wall);
}

const free = (event: ICAL.Component) => {
  const says = (name: string) => String(event.getFirstPropertyValue(name) ?? "").toUpperCase();
  return says("transp") === "TRANSPARENT" || says("status") === "CANCELLED" ||
    says("x-microsoft-cdo-busystatus") === "FREE";
};

function joined(times: [number, number][]): [number, number][] {
  const out: [number, number][] = [];
  for (const [from, until] of times.sort((a, b) => a[0] - b[0])) {
    const last = out.at(-1);
    if (last && from <= last[1]) last[1] = Math.max(last[1], until);
    else out.push([from, until]);
  }
  return out;
}

/**
 * When a calendar is busy in the coming year, without titles or people. Null when the text is
 * not a calendar. Whole days and times without a zone are those of the person's [zone].
 */
export function busyTimes(text: string, zone: string, now = Date.now()): Busy[] | null {
  let calendars: ICAL.Component[];
  try {
    const parsed = ICAL.parse(text.replace(/^\ufeff/, ""));
    calendars = (typeof parsed[0] === "string" ? [parsed] : parsed).map((c: unknown[]) =>
      new ICAL.Component(c as never)
    );
  } catch {
    return null;
  }
  if (!calendars.length || calendars.some((c) => c.name !== "vcalendar")) return null;
  const until = now + 366 * day;
  const timed: [number, number][] = [];
  const whole: [number, number][] = [];
  // A rule can repeat every second. More than this is not a calendar of a person.
  let steps = 100_000;
  ICAL.TimezoneService.reset();
  // Names that the file uses without a table.
  for (const [, quoted, plain] of text.matchAll(/;TZID=(?:"([^"\r\n]+)"|([^:;"\r\n]+))/gi)) {
    const tzid = quoted ?? plain;
    if (!ICAL.TimezoneService.has(tzid) && known(tzid)) {
      // Only its name is used, see moment().
      ICAL.TimezoneService.register(
        new ICAL.Timezone({ tzid, component: new ICAL.Component("vtimezone") } as never),
        tzid,
      );
    }
  }
  for (const calendar of calendars) {
    for (const zone of calendar.getAllSubcomponents("vtimezone")) {
      try {
        ICAL.TimezoneService.register(new ICAL.Timezone(zone));
      } catch {
        // A zone that cannot be read: the times that use it count as local.
      }
    }
    const events = calendar.getAllSubcomponents("vevent");
    const series = new Set<string>();
    for (const e of events) {
      if (!e.hasProperty("recurrence-id")) series.add(String(e.getFirstPropertyValue("uid")));
    }
    const add = (from: number, to: number, days: boolean) => {
      if (to > from && to > now && from < until) (days ? whole : timed).push([from, to]);
    };
    for (const component of events) {
      const event = new ICAL.Event(component);
      // Part of a series that is walked through below.
      if (event.isRecurrenceException() && series.has(event.uid)) continue;
      if (!component.hasProperty("dtstart")) continue;
      try {
        if (!event.isRecurring()) {
          if (!free(component)) {
            add(moment(event.startDate, zone), moment(event.endDate, zone), event.startDate.isDate);
          }
          continue;
        }
        const walk = event.iterator();
        for (let next = walk.next(); next && steps-- > 0; next = walk.next()) {
          if (next.toUnixTime() * 1000 > until + day) break;
          const { startDate, endDate, item } = event.getOccurrenceDetails(next);
          if (!free(item.component)) {
            add(moment(startDate, zone), moment(endDate, zone), startDate.isDate);
          }
        }
      } catch {
        // One broken entry does not hide the others.
      }
    }
  }
  const out: Busy[] = [];
  for (const [list, days] of [[joined(timed), false], [joined(whole), true]] as const) {
    for (const [from, to] of list) {
      // A busy time in Tapish is at most a month long.
      for (let at = from; at < to; at += 31 * day) {
        out.push([
          new Date(at).toISOString(),
          new Date(Math.min(to, at + 31 * day)).toISOString(),
          days,
        ]);
      }
    }
  }
  return out.sort((a, b) => a[0] < b[0] ? -1 : 1).slice(0, 1000);
}
