import { assertEquals, assertMatch, assertRejects } from "@std/assert";
import type { Net } from "../../_shared/internet.ts";
import { caller } from "../../_shared/problem.ts";
import { type Busy, busyTimes, clockIn } from "../busy.ts";
import { reader, unchunk } from "../fetch.ts";
import { answer, type Item, readDue, type Settings } from "../service.ts";

const now = Date.parse("2027-01-04T00:00:00Z");
const calendar = (...events: string[]) =>
  ["BEGIN:VCALENDAR", "VERSION:2.0", ...events, "END:VCALENDAR", ""].join("\r\n");
const event = (...lines: string[]) => ["BEGIN:VEVENT", ...lines, "END:VEVENT"].join("\r\n");
const times = (text: string, zone = "UTC") =>
  (busyTimes(text, zone, now) as Busy[] | null)?.map(([a, b, d]) =>
    `${a.slice(0, 16)} ${b.slice(0, 16)}${d ? " day" : ""}`
  );

Deno.test("times in UTC, in a named zone, in the person's own and in one that the file explains", () => {
  assertEquals(
    times(
      calendar(
        "BEGIN:VTIMEZONE\r\nTZID:My zone\r\nBEGIN:STANDARD\r\nDTSTART:19700101T000000\r\nTZOFFSETFROM:+0500\r\nTZOFFSETTO:+0500\r\nEND:STANDARD\r\nEND:VTIMEZONE",
        event("UID:1", "SUMMARY:Secret title", "DTSTART:20270105T100000Z", "DTEND:20270105T110000Z"),
        event("UID:2", "DTSTART;TZID=Europe/Berlin:20270106T100000", "DURATION:PT30M"),
        event("UID:3", "DTSTART:20270107T100000", "DTEND:20270107T110000"),
        event("UID:4", "DTSTART;TZID=My zone:20270108T100000", "DTEND;TZID=My zone:20270108T110000"),
      ),
      "America/New_York",
    ),
    [
      "2027-01-05T10:00 2027-01-05T11:00",
      "2027-01-06T09:00 2027-01-06T09:30",
      "2027-01-07T15:00 2027-01-07T16:00",
      "2027-01-08T05:00 2027-01-08T06:00",
    ],
  );
});

Deno.test("free, cancelled and past events do not count, whole days do, and overlaps are one", () => {
  assertEquals(
    times(calendar(
      event("UID:1", "TRANSP:TRANSPARENT", "DTSTART;VALUE=DATE:20270105"),
      event("UID:2", "STATUS:CANCELLED", "DTSTART:20270105T100000Z", "DTEND:20270105T110000Z"),
      event("UID:3", "X-MICROSOFT-CDO-BUSYSTATUS:FREE", "DTSTART:20270105T100000Z", "DTEND:20270105T110000Z"),
      event("UID:4", "DTSTART:20261205T100000Z", "DTEND:20261205T110000Z"),
      event("UID:5", "DTSTART;VALUE=DATE:20270110", "DTEND;VALUE=DATE:20270112"),
      event("UID:6", "DTSTART:20270106T100000Z", "DTEND:20270106T113000Z"),
      event("UID:7", "DTSTART:20270106T110000Z", "DTEND:20270106T120000Z"),
      event("UID:8", "DTSTART:20270113T110000Z", "DTEND:20270113T110000Z"),
    )),
    ["2027-01-06T10:00 2027-01-06T12:00", "2027-01-10T00:00 2027-01-12T00:00 day"],
  );
});

Deno.test("a series keeps its clock time, and what was moved or left out", () => {
  const found = times(calendar(
    event(
      "UID:s",
      "DTSTART;TZID=Europe/Berlin:20200106T090000",
      "DTEND;TZID=Europe/Berlin:20200106T100000",
      "RRULE:FREQ=WEEKLY;BYDAY=MO",
      "EXDATE;TZID=Europe/Berlin:20270111T090000",
    ),
    event(
      "UID:s",
      "RECURRENCE-ID;TZID=Europe/Berlin:20270118T090000",
      "DTSTART;TZID=Europe/Berlin:20270119T140000",
      "DTEND;TZID=Europe/Berlin:20270119T150000",
    ),
    event(
      "UID:s",
      "STATUS:CANCELLED",
      "RECURRENCE-ID;TZID=Europe/Berlin:20270125T090000",
      "DTSTART;TZID=Europe/Berlin:20270125T090000",
      "DTEND;TZID=Europe/Berlin:20270125T100000",
    ),
  ))!;
  assertEquals(found.slice(0, 3), [
    "2027-01-04T08:00 2027-01-04T09:00",
    "2027-01-19T13:00 2027-01-19T14:00",
    "2027-02-01T08:00 2027-02-01T09:00",
  ]);
  assertEquals(found.includes("2027-04-05T07:00 2027-04-05T08:00"), true);
});

Deno.test("what is not a calendar, and what never ends", () => {
  assertEquals(busyTimes("<html>Sign in</html>", "UTC", now), null);
  assertEquals(busyTimes("", "UTC", now), null);
  assertEquals(times(calendar()), []);
  const endless = calendar(
    event("UID:1", "DTSTART:20200101T000000Z", "DURATION:PT1S", "RRULE:FREQ=SECONDLY;INTERVAL=2"),
    event("UID:2", "DTSTART:nonsense"),
  );
  const start = performance.now();
  busyTimes(endless, "UTC", now);
  assertEquals(performance.now() - start < 5000, true);
  assertEquals(
    times(calendar(event("UID:1", "DTSTART:20270201T000000Z", "DTEND:20270401T000000Z")))?.length,
    2,
  );
});

Deno.test("an hour that a clock change leaves out or repeats is still a time", () => {
  assertEquals(
    new Date(clockIn("Europe/Berlin", Date.UTC(2027, 6, 1, 9))).toISOString(),
    "2027-07-01T07:00:00.000Z",
  );
  assertEquals(Number.isNaN(clockIn("Europe/Berlin", Date.UTC(2027, 2, 28, 2, 30))), false);
});

/** A network where each host has an address and an answer. */
function fake(hosts: Record<string, [ip: string, answer: string]>) {
  const asked: string[] = [];
  const net: Net = {
    resolve: (host, kind) => {
      const found = hosts[host];
      return kind === "A" && found ? Promise.resolve([found[0]]) : Promise.reject(new Error("no"));
    },
    open: (_, host) => {
      const bytes = new TextEncoder().encode(hosts[host][1]);
      let at = 0;
      return Promise.resolve({
        write: (part: Uint8Array) => {
          asked.push(new TextDecoder().decode(part));
          return Promise.resolve(part.length);
        },
        read: (into: Uint8Array) => {
          if (at >= bytes.length) return Promise.resolve(null);
          const n = Math.min(7, bytes.length - at);
          into.set(bytes.subarray(at, at + n));
          at += n;
          return Promise.resolve(n);
        },
        close: () => {},
      } as unknown as Deno.Conn);
    },
  };
  return { asked, read: reader(net) };
}

Deno.test("a file is read, also in pieces and behind a redirect, but never from inside", async () => {
  const { asked, read } = fake({
    "a.example": [
      "93.184.216.34",
      'HTTP/1.1 200 OK\r\nETag: "x"\r\nContent-Length: 2\r\n\r\nhé'.replace("2\r\n\r\nhé", "3\r\n\r\nhé"),
    ],
    "pieces.example": [
      "93.184.216.34",
      "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n2\r\nde\r\n0\r\n\r\n",
    ],
    "cut.example": ["93.184.216.34", "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n"],
    "short.example": ["93.184.216.34", "HTTP/1.1 200 OK\r\nContent-Length: 9\r\n\r\nabc"],
    "to.example": ["93.184.216.34", "HTTP/1.1 302 Found\r\nLocation: https://a.example/y\r\n\r\n"],
    "plain.example": ["93.184.216.34", "HTTP/1.1 302 Found\r\nLocation: http://a.example/y\r\n\r\n"],
    "in.example": ["93.184.216.34", "HTTP/1.1 302 Found\r\nLocation: https://inside.example/\r\n\r\n"],
    "inside.example": ["10.0.0.1", "HTTP/1.1 200 OK\r\n\r\nsecret"],
    "same.example": ["93.184.216.34", "HTTP/1.1 304 Not Modified\r\n\r\n"],
    "off.example": ["93.184.216.34", "HTTP/1.1 404 Not Found\r\n\r\n"],
  });
  assertEquals(await read("https://a.example/x"), { body: "hé", mark: '"x"' });
  assertEquals((await read("https://pieces.example/x")).body, "abcde");
  assertEquals((await read("https://cut.example/x")).problem, "connect");
  assertEquals((await read("https://short.example/x")).problem, "connect");
  assertEquals((await read("https://to.example/x")).body, "hé");
  assertEquals((await read("https://plain.example/x")).problem, "answer");
  assertEquals((await read("https://in.example/x")).problem, "private");
  assertEquals((await read("https://169.254.169.254/x")).problem, "private");
  assertEquals((await read("https://off.example/x")).problem, "gone");
  assertEquals(await read("https://same.example/x", '"m"'), { body: null, mark: '"m"' });
  assertMatch(asked.at(-1)!, /if-none-match: "m"\r\n/);
});

const settings: Settings = {
  site: "https://app.example",
  workerSecret: "s",
  read: () => Promise.resolve({ body: "nothing" }),
  as: () => () => Promise.resolve(false),
};
const key = "a".repeat(64);

Deno.test("the private address gives a calendar file", async () => {
  const items: Item[] = [
    {
      id: "1",
      title: "Call, with\nSara",
      starts: "2027-01-05T14:00:00+00:00",
      ends: "2027-01-05T14:30:00+00:00",
      day: null,
      place: "https://meet.example/x",
      path: "/calendar/booking/1",
      sequence: 2,
    },
    {
      id: "2",
      title: "Pay",
      starts: null,
      ends: null,
      day: "2027-01-31",
      place: "",
      path: "/today/tasks",
      sequence: 1,
    },
  ];
  const ask = (path: string, result: unknown) =>
    answer(new Request(`https://x.example/calendar/${path}`), () => Promise.resolve(result), settings);
  const reply = await ask(`feed/${key}.ics`, { items });
  const text = await reply.text();
  assertEquals(reply.headers.get("content-type"), "text/calendar; charset=utf-8");
  for (
    const line of [
      "DTSTART:20270105T140000Z",
      "SUMMARY:Call\\, with\\nSara",
      "DTSTART;VALUE=DATE:20270131",
      "DTEND;VALUE=DATE:20270201",
    ]
  ) assertEquals(text.includes(`\r\n${line}\r\n`), true, line);
  // What we write we can read.
  assertEquals(times(text), ["2027-01-05T14:00 2027-01-05T14:30"]);
  assertEquals((await ask(`feed/${key}.ics`, null)).status, 404);
  assertEquals((await ask("feed/x.ics", { items })).status, 404);
  assertEquals((await ask(`feed/${key}.ics`, { wait: true })).status, 429);
});

Deno.test("calendars that are due are read, and each says what came of it", async () => {
  const done: Record<string, unknown>[] = [];
  const call = (name: string, args: Record<string, unknown>) => {
    if (name === "outside_done") done.push(args);
    return Promise.resolve(
      name === "outside_work"
        ? [
          { id: "1", address: "good", mark: "m", zone: "UTC" },
          { id: "2", address: "page", mark: null, zone: "UTC" },
          { id: "3", address: "off", mark: null, zone: "UTC" },
          { id: "4", address: "same", mark: "m", zone: "UTC" },
        ]
        : null,
    );
  };
  await readDue(call, (address) =>
    Promise.resolve(
      address === "good"
        ? { body: calendar(), mark: "n" }
        : address === "page"
        ? { body: "<html>" }
        : address === "off"
        ? { problem: "gone" as const }
        : { body: null, mark: "m" },
    ));
  assertEquals(done.map((d) => [d.calendar, d.times, d.new_mark, d.trouble]), [
    ["1", [], "n", null],
    ["2", null, null, "notCalendar"],
    ["3", null, null, "gone"],
    ["4", null, "m", null],
  ]);
});

Deno.test("only the timer and the owner can have a calendar read", async () => {
  const post = (path: string, body: string, headers: Record<string, string>) =>
    answer(
      new Request(`https://x.example/calendar/${path}`, { method: "POST", body, headers }),
      () => Promise.resolve([]),
      settings,
    );
  assertEquals((await post("work", "{}", {})).status, 401);
  assertEquals((await post("work", "{}", { "x-worker-secret": "s" })).status, 200);
  const id = '{"id":"cccccccc-0000-0000-0000-000000000001"}';
  assertEquals((await post("read", id, {})).status, 400);
  assertEquals((await post("read", id, { authorization: "Bearer x" })).status, 403);
});

Deno.test("a call of the database returns its answer, and says when it was refused", async () => {
  const call = (status: number, body: string) =>
    caller("https://x.example", "sb_x", () => Promise.resolve(new Response(body, { status })))("work", {});
  assertEquals(await call(200, "[1]"), [1]);
  assertEquals(await call(200, ""), null);
  await assertRejects(() => call(403, '{"code": "42501", "message": "A text"}'), Error, "work: 403 42501");
});

Deno.test("no file keeps the reader busy for long", () => {
  const quick = (text: string) => {
    const begun = performance.now();
    const found = busyTimes(text, "Europe/Berlin", now) as Busy[] | null;
    const took = performance.now() - begun;
    if (took > 4000) throw new Error(`took ${Math.round(took)} ms`);
    return found;
  };
  const good = event("UID:good", "DTSTART:20270105T100000Z", "DTEND:20270105T110000Z");
  for (
    const rule of [
      "FREQ=DAILY;BYMONTH=2;BYMONTHDAY=30",
      "FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=30",
      "FREQ=DAILY;INTERVAL=7;BYDAY=WE",
      "FREQ=HOURLY;INTERVAL=24;BYHOUR=5",
      "FREQ=MONTHLY;INTERVAL=12;BYMONTH=5",
      "FREQ=MONTHLY;INTERVAL=12;BYDAY=5MO",
      "FREQ=DAILY;INTERVAL=999999999",
    ]
  ) {
    // The others are still read.
    assertEquals(
      quick(calendar(event("UID:bad", "DTSTART:20270104T100000Z", "DURATION:PT1H", `RRULE:${rule}`), good))
        ?.some((b) => b[0] === "2027-01-05T10:00:00.000Z"),
      true,
      rule,
    );
  }
  quick(
    calendar(event("UID:1", "DTSTART:20270104T100000Z", "DURATION:P999999999D", "RRULE:FREQ=DAILY"), good),
  );
  const lasting = quick(calendar(event("UID:1", "DTSTART:20270104T100000Z", "DTEND:99991231T000000Z")))!;
  assertEquals(lasting.length < 20, true);
  quick(
    calendar(
      ...Array.from(
        { length: 40_000 },
        (_, i) => event(`UID:${i}`, "DTSTART:20270105T100000", "RRULE:FREQ=DAILY"),
      ),
    ),
  );
  // Ten years of a full calendar of a person are read.
  const years = Array.from({ length: 10_000 }, (_, i) => {
    const day = new Date(now - i * 9 * 3_600_000).toISOString().slice(0, 10).replaceAll("-", "");
    return event(`UID:o${i}`, `DTSTART:${day}T100000`, `DTEND:${day}T110000`, "SUMMARY:Something");
  });
  assertEquals(quick(calendar(...years, good))?.at(-1)?.[0], "2027-01-05T10:00:00.000Z");
});

Deno.test("a size that is no size ends a file in pieces", () => {
  const bytes = (text: string) => new TextEncoder().encode(text);
  const text = (all: Uint8Array) => new TextDecoder().decode(all);
  assertEquals(text(unchunk(bytes("3;x=1\r\nabc\r\n2\r\nde\r\n0\r\n\r\n"))), "abcde");
  assertEquals(text(unchunk(bytes("3\r\nabc\r\n-5\r\nde\r\n0\r\n\r\n"))), "abc");
  assertEquals(text(unchunk(bytes("zz\r\nabc\r\n"))), "");
});
