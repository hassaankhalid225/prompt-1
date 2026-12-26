import { fold, icsText, icsTime } from "../_shared/ics.ts";
import { busyTimes } from "./busy.ts";
import type { Got } from "./fetch.ts";
import { textOf } from "../_shared/read.ts";

export type Call = (name: string, args: Record<string, unknown>) => Promise<unknown>;
export interface Settings {
  site: string;
  workerSecret?: string;
  read: (address: string, mark?: string | null) => Promise<Got>;
  as: (authorization: string) => Call;
}

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
};
const json = (body: unknown, status = 200) => Response.json(body, { status, headers: cors });

function same(a: string, b: string): boolean {
  let wrong = a.length ^ b.length;
  for (let i = 0; i < a.length; i++) wrong |= a.charCodeAt(i) ^ b.charCodeAt(i % (b.length || 1));
  return wrong === 0;
}

/** One item as public.calendar_feed gives it out: at a time, or on a day. */
export interface Item {
  id: string;
  title: string;
  starts: string | null;
  ends: string | null;
  day: string | null;
  place: string;
  path: string;
  sequence: number;
}

export function calendarFile(items: Item[], site: string, now = new Date().toISOString()): string {
  const date = (day: string, more = 0) => {
    const at = new Date(`${day}T00:00:00Z`);
    at.setUTCDate(at.getUTCDate() + more);
    return at.toISOString().slice(0, 10).replaceAll("-", "");
  };
  return [
    "BEGIN:VCALENDAR",
    "VERSION:2.0",
    "PRODID:-//Tapish//Calendar//EN",
    "CALSCALE:GREGORIAN",
    "METHOD:PUBLISH",
    "X-WR-CALNAME:Tapish",
    "REFRESH-INTERVAL;VALUE=DURATION:PT1H",
    "X-PUBLISHED-TTL:PT1H",
    ...items.flatMap((item) => [
      "BEGIN:VEVENT",
      `UID:${item.id}@tapish`,
      `SEQUENCE:${item.sequence}`,
      `DTSTAMP:${icsTime(now)}`,
      ...(item.starts && item.ends ? [`DTSTART:${icsTime(item.starts)}`, `DTEND:${icsTime(item.ends)}`] : [
        `DTSTART;VALUE=DATE:${date(item.day!)}`,
        `DTEND;VALUE=DATE:${date(item.day!, 1)}`,
        "TRANSP:TRANSPARENT",
      ]),
      `SUMMARY:${icsText(item.title)}`,
      ...(item.place ? [`LOCATION:${icsText(item.place)}`] : []),
      `URL:${site}${item.path}`,
      "END:VEVENT",
    ]),
    "END:VCALENDAR",
    "",
  ].map(fold).join("\r\n");
}

interface Work {
  id: string;
  address: string;
  mark: string | null;
  zone: string;
}

/** Reads calendars that are due, or the one given. Returns what came of each. */
export async function readDue(call: Call, read: Settings["read"], one?: string) {
  const due = await call("outside_work", { most: 5, one: one ?? null }) as Work[];
  return await Promise.all(due.map(async (work) => {
    // One that was just added or is asked for by hand is read as a whole.
    const got = await read(work.address, one ? null : work.mark).catch((): Got => ({ problem: "connect" }));
    let times: ReturnType<typeof busyTimes> = null;
    try {
      if (typeof got.body === "string") times = busyTimes(got.body, work.zone);
    } catch {
      // A file that breaks the reader is no calendar, and the others are read all the same.
    }
    const trouble = got.problem ??
      (times === "big" ? "big" : typeof got.body === "string" && !times ? "notCalendar" : null);
    await call("outside_done", {
      calendar: work.id,
      times: trouble ? null : times,
      new_mark: got.mark ?? null,
      trouble,
    });
    return trouble ? { problem: trouble } : { times: times?.length ?? 0 };
  }));
}

export async function answer(request: Request, call: Call, settings: Settings): Promise<Response> {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  const parts = new URL(request.url).pathname.split("/");
  const file = /^([0-9a-f]{64})\.ics$/.exec(parts.at(-1) ?? "");
  if (parts.at(-2) === "feed" && (request.method === "GET" || request.method === "HEAD")) {
    const found = file && await call("calendar_feed", { key: file[1] }) as
      | { items?: Item[]; wait?: boolean }
      | null;
    if (!found) return new Response("This address is not valid.", { status: 404 });
    if (found.wait || !found.items) {
      return new Response("Too many requests.", { status: 429, headers: { "retry-after": "3600" } });
    }
    return new Response(calendarFile(found.items, settings.site), {
      headers: {
        "content-type": "text/calendar; charset=utf-8",
        "content-disposition": 'inline; filename="tapish.ics"',
        "cache-control": "private, max-age=300",
        "x-robots-tag": "noindex",
      },
    });
  }
  if (request.method !== "POST") return json({ error: "method" }, 405);
  switch (parts.at(-1)) {
    case "work": {
      const secret = request.headers.get("x-worker-secret");
      if (!settings.workerSecret || !secret || !same(secret, settings.workerSecret)) {
        return json({ error: "secret" }, 401);
      }
      return json({ read: (await readDue(call, settings.read)).length });
    }
    case "read": {
      const authorization = request.headers.get("authorization");
      const text = await textOf(request, 1000) ?? "";
      const id = /^\{\s*"id"\s*:\s*"([0-9a-f-]{36})"\s*\}$/.exec(text)?.[1];
      if (!authorization || !id) return json({ error: "value" }, 400);
      if (await settings.as(authorization)("owns_calendar", { calendar: id }) !== true) {
        return json({ error: "role" }, 403);
      }
      return json((await readDue(call, settings.read, id))[0] ?? { problem: "soon" });
    }
  }
  return json({ error: "not_found" }, 404);
}
