import ICAL from "ical.js";

/** From, until, and whether it is about whole days. */
export type Busy = [string, string, boolean];

const day = 86_400_000;
/** Longer than this no event of a person lasts. */
const longest = 400 * day;

/** The file asks for more work than a calendar of a person does. */
class TooMuch extends Error {}

/**
 * Some rules never find a next day, such as 30 February, and ical.js looks for it without end.
 * What it does while it looks is counted here.
 */
let left = 0;
let end = 0;
function count(n = 1) {
  left -= n;
  if (left <= 0 || (left % 64 === 0 && performance.now() > end)) throw new TooMuch();
}
{
  const walker = (ICAL as unknown as {
    RecurIterator: { prototype: Record<string, (...args: unknown[]) => unknown> };
  }).RecurIterator.prototype;
  for (
    const [name, costs] of [["check_contracting_rules", 1], ["expand_year_days", 8], [
      "increment_month",
      1,
    ]] as const
  ) {
    const was = walker[name];
    walker[name] = function (...args) {
      count(costs);
      return was.apply(this, args);
    };
  }
}

const forms = new Map<string, Intl.DateTimeFormat>();
function formOf(zone: string): Intl.DateTimeFormat {
  const kept = forms.get(zone);
  if (kept) return kept;
  if (forms.size > 100) forms.clear();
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
  forms.set(zone, form);
  return form;
}

const names = new Map<string, boolean>();
/** Whether everyone knows a time zone by this name. */
function known(zone: string): boolean {
  let is = names.get(zone);
  if (is === undefined) {
    try {
      formOf(zone);
      is = true;
    } catch {
      is = false;
    }
    if (names.size > 1000) names.clear();
    names.set(zone, is);
  }
  return is;
}

/** How far a clock in [zone] is ahead of UTC at a moment. */
function aheadAt(zone: string, at: number): number {
  const p = Object.fromEntries(
    formOf(zone).formatToParts(at).map(({ type, value }) => [type, Number(value)]),
  );
  return Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute, p.second) - Math.floor(at / 1000) * 1000;
}

const perDay = new Map<string, number>();
/** The same, but a day that begins and ends alike is asked only once. */
function ahead(zone: string, at: number): number {
  const startOf = (n: number) => {
    const key = `${zone} ${n}`;
    let kept = perDay.get(key);
    if (kept === undefined) {
      if (perDay.size > 5000) perDay.clear();
      perDay.set(key, kept = aheadAt(zone, n * day));
    }
    return kept;
  };
  const n = Math.floor(at / day);
  const begins = startOf(n);
  return begins === startOf(n + 1) ? begins : aheadAt(zone, at);
}

/** The moment at which a clock in [zone] shows this time. */
export function clockIn(zone: string, wall: number): number {
  const at = wall - ahead(zone, wall);
  return wall - ahead(zone, at);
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

const dayOf = (at: number) => new Date(at).toISOString().slice(0, 10).replaceAll("-", "");

/** Without the events that are long over. Most of an old calendar is them, and reading them takes long. */
function withoutPast(text: string, now: number): string {
  const over = dayOf(now - 3 * day);
  const longOver = dayOf(now - longest - 3 * day);
  return text.replace(/BEGIN:VEVENT[^]*?END:VEVENT\r?\n?/g, (event) => {
    if (/^(?:RDATE|RECURRENCE-ID)/m.test(event)) return event;
    const rule = /^RRULE:(.*)/m.exec(event)?.[1];
    if (rule !== undefined) {
      const until = /UNTIL=(\d{8})/.exec(rule)?.[1];
      return until && until < longOver ? "" : event;
    }
    const until = /^DTEND[^:\r\n]*:(\d{8})/m.exec(event)?.[1];
    return until && until < over ? "" : event;
  });
}

/**
 * Begins a series that runs since years a few days before [from], on a day that belongs to it.
 * Each of its days would be walked through otherwise.
 */
function startLater(event: ICAL.Event, rule: ICAL.Recur, from: number) {
  const step = rule.freq === "DAILY" ? 1 : rule.freq === "WEEKLY" ? 7 : 0;
  if (!step || rule.count) return;
  const start = event.startDate.clone();
  const days = Math.floor((from - Date.UTC(start.year, start.month - 1, start.day)) / day);
  const width = step * rule.interval;
  if (days < 2 * width) return;
  // The end moves along.
  const lasts = event.duration;
  event.duration = lasts;
  start.adjust(Math.floor(days / width) * width, 0, 0, 0);
  event.startDate = start;
}

/**
 * When a calendar is busy in the coming year, without titles or people. Null when the text is
 * not a calendar, "big" when it is too much to read. Whole days and times without a zone are those
 * of the person's [zone].
 */
export function busyTimes(
  text: string,
  zone: string,
  now = Date.now(),
  { steps = 50_000, time = 1500 } = {},
): Busy[] | "big" | null {
  left = steps;
  end = performance.now() + time;
  let calendars: ICAL.Component[];
  try {
    const parsed = ICAL.parse(withoutPast(text.replace(/^\ufeff/, ""), now));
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
  let endless = 0;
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
      to = Math.min(to, from + longest, until);
      if (to > from && to > now && from < until) (days ? whole : timed).push([from, to]);
    };
    // Its day as written is enough to see that it is long over, in any zone.
    const over = (time: ICAL.Time) => Date.UTC(time.year, time.month - 1, time.day) < now - 3 * day;
    for (const component of events) {
      try {
        count(8);
      } catch {
        return "big";
      }
      const event = new ICAL.Event(component);
      // Part of a series that is walked through below.
      if (event.isRecurrenceException() && series.has(event.uid)) continue;
      if (!component.hasProperty("dtstart")) continue;
      try {
        if (!event.isRecurring()) {
          if (!free(component) && !(over(event.startDate) && over(event.endDate))) {
            add(moment(event.startDate, zone), moment(event.endDate, zone), event.startDate.isDate);
          }
          continue;
        }
        const rule = component.getAllProperties("rrule").map((p) => p.toICALString()).join();
        // Steps this wide are no habit of a person, and the library adds them one month at a time.
        if (/INTERVAL=\d{4,}/i.test(rule)) continue;
        const lasts = event.duration.toSeconds() * 1000;
        if (!(lasts <= longest)) continue;
        const rules = component.getAllProperties("rrule").map((p) => p.getFirstValue() as ICAL.Recur);
        if (rules.length === 1) startLater(event, rules[0], now - lasts - 7 * day);
        const { exceptions, rangeExceptions } = event as unknown as {
          exceptions: Record<string, unknown>;
          rangeExceptions: unknown[];
        };
        const plain = !rangeExceptions.length && !Object.keys(exceptions).length;
        const walk = event.iterator();
        for (let next = walk.next(); next; next = walk.next()) {
          count();
          const at = Date.UTC(next.year, next.month - 1, next.day);
          if (at > until + 3 * day) break;
          if (plain && at + lasts < now - 3 * day) continue;
          if (plain) {
            if (free(component)) break;
            const ends = next.clone();
            ends.addDuration(event.duration);
            add(moment(next, zone), moment(ends, zone), next.isDate);
            continue;
          }
          const { startDate, endDate, item } = event.getOccurrenceDetails(next);
          if (!free(item.component)) {
            add(moment(startDate, zone), moment(endDate, zone), startDate.isDate);
          }
        }
      } catch (error) {
        // One broken entry does not hide the others.
        if (error instanceof TooMuch) {
          if (left <= 0 && performance.now() < end) {
            // Only this rule went on and on.
            left = steps;
            if (++endless < 3) continue;
          }
          return "big";
        }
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
