import { assert, assertEquals, assertStringIncludes } from "@std/assert";
import { type BookingWork, calendarFile, composeBooking, moment } from "../booking.ts";
import { NoSender } from "../sender.ts";
import { sendBookings } from "../service.ts";

const places = {
  sendDomain: "send.example.com",
  replyDomain: "reply.example.com",
  site: "https://app.example.com",
  functionUrl: "https://db.example.com/functions/v1/mail",
};
const work: BookingWork = {
  id: "m1",
  kind: "booked",
  to: "sara@holt.example",
  to_name: "Sara Holt",
  from_name: "Ana Reyes, Northlight",
  from_address: "northlight",
  reply_key: "r1",
  person: "Ana Reyes",
  business: "Northlight",
  free: false,
  uid: "b1",
  sequence: 0,
  title: "Intro call",
  starts: "2027-01-12T15:00:00Z",
  ends: "2027-01-12T15:30:00Z",
  zone: "Europe/London",
  place: "video",
  where: "https://meet.example/ana",
  note: "Bring <b>questions</b>.",
  page: "ana-reyes",
  key: "k1",
  confirm_key: "c1",
};
const file = (email: { attachments?: { content: string }[] }) => atob(email.attachments![0].content);

Deno.test("a time carries its zone, also in summer", () => {
  assertEquals(
    moment("2027-01-12T15:00:00Z", "Europe/London"),
    "Tuesday 12 January 2027, 15:00 (Europe/London)",
  );
  assertEquals(moment("2027-07-12T23:30:00Z", "Asia/Karachi"), "Tuesday 13 July 2027, 04:30 (Asia/Karachi)");
});

Deno.test("the confirmation has the place, the links and a calendar file", () => {
  const email = composeBooking(work, places);
  assertEquals(
    email.subject,
    "Booked: Intro call with Ana Reyes, Tuesday 12 January 2027, 15:00 (Europe/London)",
  );
  assertEquals(email.replyTo, "r1@reply.example.com");
  assertStringIncludes(email.text, "Video call: https://meet.example/ana");
  assertStringIncludes(email.text, "Change time or cancel: https://app.example.com/b/manage/k1");
  assertStringIncludes(email.text, "I did not book this: https://app.example.com/b/manage/k1?not-me");
  assertStringIncludes(email.html, "&lt;b&gt;questions&lt;/b&gt;");
  assertStringIncludes(file(email), "DTSTART:20270112T150000Z\r\n");
  assertStringIncludes(file(email), "UID:b1@tapish\r\n");
});

Deno.test("the first email to an unknown address only asks", () => {
  const email = composeBooking({ ...work, kind: "confirm", reply_key: null }, places);
  assertStringIncludes(email.text, "Confirm my booking: https://app.example.com/b/manage/c1?confirm");
  assertStringIncludes(email.text, "held for you for 30 minutes");
  assertEquals(email.text.includes("k1"), false);
  assertEquals(email.text.includes("meet.example"), false);
  assertEquals(email.attachments, undefined);
});

Deno.test("a move and a cancellation say what changed", () => {
  const moved = composeBooking({ ...work, kind: "moved", sequence: 1, was: "2027-01-11T15:00:00Z" }, places);
  assertStringIncludes(
    moved.text,
    "The earlier time, Monday 11 January 2027, 15:00 (Europe/London), is cancelled.",
  );
  const off = composeBooking(
    { ...work, kind: "cancelled", sequence: 2, by: "member", reason: "I am ill" },
    places,
  );
  assertStringIncludes(off.text, "Ana Reyes cancelled it.\n\nThe reason: I am ill");
  assertStringIncludes(file(off), "METHOD:CANCEL");
  assertStringIncludes(file(off), "SEQUENCE:2");
});

Deno.test("lines of a calendar file are short, and words cannot break out", () => {
  const text = calendarFile({ ...work, title: `${"Ü".repeat(60)}\r\nATTENDEE:x; y, z` }, "https://a.example");
  assert(text.split("\r\n").every((line) => new TextEncoder().encode(line).length <= 75));
  assertEquals(text.includes("\r\nATTENDEE"), false);
});

Deno.test("each booking email is reported", async () => {
  const calls: [string, Record<string, unknown>][] = [];
  const sent = await sendBookings(
    (name, args) => {
      calls.push([name, args]);
      return Promise.resolve(name === "booking_mail_work" ? [work] : null);
    },
    new NoSender(),
    places,
  );
  assertEquals(sent, 1);
  assertEquals(calls[1], ["booking_mail_done", { mail: "m1", provider: "simulated-m1", problem: null }]);
});
