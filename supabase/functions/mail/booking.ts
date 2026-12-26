import { type Email, escaped, named, oneLine, type Places } from "./compose.ts";

/** One email as public.booking_mail_work gives it out. */
export interface BookingWork {
  id: string;
  kind: "confirm" | "booked" | "moved" | "cancelled" | "reminder";
  to: string;
  to_name: string;
  from_name: string;
  from_address: string;
  reply_key?: string | null;
  person: string;
  business: string;
  postal?: string | null;
  free: boolean;
  uid: string;
  sequence: number;
  title: string;
  starts: string;
  ends: string;
  zone: string;
  place: "video" | "phone" | "person" | "later";
  where: string;
  note: string;
  /** The booking page; null when it is gone. */
  page?: string | null;
  key: string;
  confirm_key?: string | null;
  was?: string | null;
  by?: "visitor" | "member" | null;
  reason?: string | null;
}

/** "Tuesday 12 January 2027, 15:00 (Europe/London)" */
export function moment(at: string, zone: string): string {
  const parts = Object.fromEntries(
    new Intl.DateTimeFormat("en-GB", {
      timeZone: zone,
      weekday: "long",
      day: "numeric",
      month: "long",
      year: "numeric",
      hour: "2-digit",
      minute: "2-digit",
      hourCycle: "h23",
    }).formatToParts(new Date(at)).map((p) => [p.type, p.value]),
  );
  return `${parts.weekday} ${parts.day} ${parts.month} ${parts.year}, ${parts.hour}:${parts.minute} (${
    zone.replaceAll("_", " ")
  })`;
}

export function whereWords(work: Pick<BookingWork, "place" | "where" | "person">): string {
  switch (work.place) {
    case "video":
      return `Video call: ${work.where}`;
    case "phone":
      return `${work.person} will call you on ${work.where}`;
    case "person":
      return work.where;
    case "later":
      return `${work.person} will send you the details`;
  }
}

const icsTime = (at: string) => new Date(at).toISOString().replace(/[-:]|\.\d+/g, "");
const icsText = (text: string) =>
  text.replace(/\\/g, "\\\\").replace(/\r?\n/g, "\\n").replace(/([,;])/g, "\\$1");
/** A line of a calendar file holds at most 75 bytes. */
function fold(line: string): string {
  const bytes = new TextEncoder();
  let out = "";
  let size = 0;
  for (const letter of line) {
    const more = bytes.encode(letter).length;
    if (size + more > 73) {
      out += "\r\n ";
      size = 1;
    }
    out += letter;
    size += more;
  }
  return out;
}

export function calendarFile(work: BookingWork, link: string): string {
  const off = work.kind === "cancelled";
  return [
    "BEGIN:VCALENDAR",
    "VERSION:2.0",
    "PRODID:-//Tapish//Booking//EN",
    `METHOD:${off ? "CANCEL" : "PUBLISH"}`,
    "BEGIN:VEVENT",
    `UID:${work.uid}@tapish`,
    `SEQUENCE:${work.sequence}`,
    `DTSTAMP:${icsTime(new Date().toISOString())}`,
    `DTSTART:${icsTime(work.starts)}`,
    `DTEND:${icsTime(work.ends)}`,
    `SUMMARY:${icsText(oneLine(`${work.title} with ${work.person}`))}`,
    `LOCATION:${icsText(oneLine(whereWords(work)))}`,
    `DESCRIPTION:${icsText(`Change or cancel: ${link}`)}`,
    `STATUS:${off ? "CANCELLED" : "CONFIRMED"}`,
    "END:VEVENT",
    "END:VCALENDAR",
    "",
  ].map(fold).join("\r\n");
}

export function composeBooking(work: BookingWork, places: Places): Email {
  const key = work.kind === "confirm" ? work.confirm_key! : work.key;
  const link = `${places.site}/b/manage/${key}`;
  const page = work.page ? `${places.site}/b/${work.page}` : undefined;
  const when = moment(work.starts, work.zone);
  const minutes = Math.round((Date.parse(work.ends) - Date.parse(work.starts)) / 60000);
  const what = `${work.title} with ${work.person}`;
  const lines: { text: string; link?: string }[] = [{ text: `Hello ${oneLine(work.to_name)},` }];
  const details = () => {
    lines.push({ text: `${what}\n${when}\n${minutes} minutes\n${whereWords(work)}` });
    if (work.note.trim()) lines.push({ text: work.note.trim() });
  };
  const change = () => lines.push({ text: "Change time or cancel", link });

  switch (work.kind) {
    case "confirm":
      lines.push({ text: `Please confirm this meeting:\n${what}\n${when}` });
      lines.push({ text: "Confirm my booking", link: `${link}?confirm` });
      lines.push({
        text:
          "The time is held for you for 30 minutes. If you do nothing, it is given up and you get no more email about it.",
      });
      break;
    case "booked":
      lines.push({ text: "Your meeting is booked." });
      details();
      change();
      break;
    case "moved":
      lines.push({ text: "Your meeting has a new time." });
      details();
      lines.push({ text: `The earlier time, ${moment(work.was!, work.zone)}, is cancelled.` });
      change();
      break;
    case "cancelled":
      lines.push({ text: `This meeting is cancelled:\n${what}\n${when}` });
      lines.push({ text: work.by === "visitor" ? "You cancelled it." : `${work.person} cancelled it.` });
      if (work.reason) lines.push({ text: `The reason: ${work.reason}` });
      if (page) lines.push({ text: "Book another time", link: page });
      break;
    case "reminder":
      lines.push({ text: "A reminder of your meeting." });
      details();
      change();
  }

  const end: { text: string; link?: string }[] = [
    { text: [work.business, ...(work.postal ?? "").split(/\s*\n\s*/)].filter(Boolean).join(", ") },
    {
      text: `You are getting this because a meeting was booked with this address${
        page ? ` at ${page}` : ""
      }.`,
    },
    { text: "I did not book this", link: `${link}?not-me` },
  ];
  if (places.support) {
    end.push({
      text: "Report this email",
      link: `mailto:${places.support}?subject=${encodeURIComponent(`Report of email ${work.id}`)}`,
    });
  }
  if (work.free) end.push({ text: "Sent with Tapish" });
  const plain = (l: { text: string; link?: string }) => l.link ? `${l.text}: ${l.link}` : l.text;
  const rich = (l: { text: string; link?: string }) =>
    l.link ? `<a href="${escaped(l.link)}">${escaped(l.text)}</a>` : escaped(l.text).replace(/\n/g, "<br>");
  const subject = {
    confirm: "Confirm your booking",
    booked: "Booked",
    moved: "New time",
    cancelled: "Cancelled",
    reminder: "Reminder",
  }[work.kind];
  return {
    key: work.id,
    from: named(work.from_name, `${work.from_address}@${places.sendDomain}`),
    to: named(work.to_name, work.to),
    replyTo: work.reply_key ? `${work.reply_key}@${places.replyDomain}` : "",
    subject: oneLine(`${subject}: ${what}, ${when}`),
    text: `${lines.map(plain).join("\n\n")}\n\n--\n${end.map(plain).join("\n")}`,
    html: lines.map((l) => `<p>${rich(l)}</p>`).join("") +
      `<p style="color:#666;font-size:12px">${end.map(rich).join("<br>")}</p>`,
    headers: { "Message-ID": `<${work.id}@${places.sendDomain}>` },
    ...(work.kind === "confirm" || work.kind === "reminder" ? {} : {
      attachments: [{
        filename: "meeting.ics",
        content: btoa(String.fromCharCode(...new TextEncoder().encode(calendarFile(work, link)))),
        content_type: `text/calendar; charset=utf-8; method=${
          work.kind === "cancelled" ? "CANCEL" : "PUBLISH"
        }`,
      }],
    }),
  };
}
