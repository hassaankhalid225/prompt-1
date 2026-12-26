import { textOf } from "../_shared/read.ts";
import { intake, intakeKey } from "./intake.ts";
import { compose, type Places, type Work } from "./compose.ts";
import { type BookingWork, composeBooking } from "./booking.ts";
import { composeLetter, type LetterWork } from "./letters.ts";
import { type CodeWork, composeCode, type GetPaper } from "./papers.ts";
import type { MailSender } from "./sender.ts";
import { isFromResend, isFromWorker, same } from "./signature.ts";

/** Calls a function of supabase/migrations/20261231000008_mail_and_sequences.sql. */
export type Call = (name: string, args: Record<string, unknown>) => Promise<unknown>;

export interface Settings {
  places: Places;
  workerSecret?: string;
  resendSecret?: string;
  inboundSecret?: string;
  getPaper: GetPaper;
}

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
  "access-control-allow-methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) => Response.json(body, { status, headers: cors });

/** Sends everything that is due. Each email stands alone. */
export async function sendDue(
  call: Call,
  sender: MailSender,
  places: Places,
  getPaper: GetPaper,
): Promise<number> {
  let sent = 0;
  // A limit, so that one call ends in time. The next one goes on.
  for (let round = 0; round < 5; round++) {
    const work = await call("mail_work", { most: 20 }) as Work[];
    for (const item of work) {
      const email = compose(item, places);
      let provider: string | null = null;
      let problem: string | null = null;
      try {
        // Without a mail service nothing leaves, so no file is made either.
        if (item.paper && !sender.simulated) email.attachments = [await getPaper(item.paper)];
        provider = await sender.send(email);
        sent++;
      } catch (error) {
        problem = error instanceof Error ? error.message : "error";
      }
      await call("mail_done", {
        message: item.id,
        provider,
        header: email.headers["Message-ID"],
        problem,
        simulated: sender.simulated,
      });
    }
    if (work.length < 20) break;
  }
  return sent;
}

/** The emails to visitors of a booking page (Rule B6). */
export async function sendBookings(call: Call, sender: MailSender, places: Places): Promise<number> {
  let sent = 0;
  for (const item of await call("booking_mail_work", { most: 20 }) as BookingWork[]) {
    let provider: string | null = null;
    let problem: string | null = null;
    try {
      provider = await sender.send(composeBooking(item, places));
      sent++;
    } catch (error) {
      problem = error instanceof Error ? error.message : "error";
    }
    await call("booking_mail_done", { mail: item.id, provider, problem });
  }
  return sent;
}

/** The codes that show who signs a contract. */
export async function sendCodes(call: Call, sender: MailSender, places: Places): Promise<number> {
  let sent = 0;
  for (const item of await call("paper_code_work", { most: 20 }) as CodeWork[]) {
    let problem: string | null = null;
    try {
      await sender.send(composeCode(item, places));
      sent++;
    } catch (error) {
      problem = error instanceof Error ? error.message : "error";
    }
    await call("paper_code_done", { code: item.id, problem });
  }
  return sent;
}

/** What Tapish itself writes: about the plan and the team. */
export async function sendLetters(call: Call, sender: MailSender, places: Places): Promise<number> {
  let sent = 0;
  for (const item of await call("letter_work", { most: 20 }) as LetterWork[]) {
    let problem: string | null = null;
    try {
      await sender.send(composeLetter(item, places));
      sent++;
    } catch (error) {
      problem = error instanceof Error ? error.message : "error";
    }
    await call("letter_done", { letter: item.id, problem, simulated: sender.simulated });
  }
  return sent;
}

const kinds: Record<string, string> = {
  "email.delivered": "delivered",
  "email.delivery_delayed": "delayed",
  "email.bounced": "bounced",
  "email.suppressed": "bounced",
  "email.complained": "complained",
  "email.failed": "failed",
};

export async function answer(
  request: Request,
  call: Call,
  sender: MailSender,
  settings: Settings,
): Promise<Response> {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "POST") return json({ error: "method" }, 405);
  const url = new URL(request.url);
  const what = url.pathname.split("/").at(-1);
  const body = await textOf(request, 1_000_000);
  if (body === null) return json({ error: "too_long" }, 413);
  const read = () => {
    try {
      const value = JSON.parse(body);
      return typeof value === "object" && value ? value as Record<string, unknown> : {};
    } catch {
      return {};
    }
  };

  switch (what) {
    case "about":
      return json({ simulated: sender.simulated });
    case "stop": {
      // The button of a mail app sends a form to the address with the key.
      const key = url.searchParams.get("key");
      const { link, action } = key ? { link: key, action: "stop" } : read();
      if (typeof link !== "string" || !["look", "stop", "undo"].includes(String(action))) {
        return json({ error: "link" }, 400);
      }
      return json(await call("stop_link", { link, action }));
    }
    case "choices": {
      // Which emails a person of ours gets. A mail app sends a form to the address with the key.
      const key = url.searchParams.get("key");
      const { link, change } = key ? { link: key, change: { kind: false } } : read();
      if (typeof link !== "string") return json({ error: "link" }, 400);
      return json(await call("mail_choice", { link, change: change ?? null }));
    }
    case "events": {
      if (!settings.resendSecret || !await isFromResend(request.headers, body, settings.resendSecret)) {
        return json({ error: "signature" }, 401);
      }
      const event = read() as { type?: string; data?: { email_id?: string; bounce?: { type?: string } } };
      let kind = kinds[event.type ?? ""];
      if (kind === "bounced" && event.data?.bounce?.type === "Transient") kind = "delayed";
      if (kind && event.data?.email_id) {
        await call("mail_event", {
          event: request.headers.get("svix-id"),
          provider: event.data.email_id,
          kind,
        });
        await call("booking_mail_event", { provider: event.data.email_id, kind });
      }
      return json({ ok: true });
    }
    case "inbound": {
      if (!settings.inboundSecret || !await isFromWorker(request.headers, body, settings.inboundSecret)) {
        return json({ error: "signature" }, 401);
      }
      const mail = read();
      const word = (name: string) => typeof mail[name] === "string" ? mail[name] as string : "";
      const box = intakeKey(word("to"));
      if (box) {
        const taken = await call("intake_mail", intake(mail, box)) as { full?: boolean } | null;
        if (taken === null) return json({ error: "no_such_address" }, 404);
        // The other server tries again later.
        return taken.full ? json({ error: "full" }, 429) : json({ ok: true });
      }
      const kept = await call("mail_receive", {
        event: `in-${word("id")}`,
        reply_key: word("to").split("@")[0],
        address: word("from"),
        sender_name: word("name"),
        subject: word("subject"),
        body: word("text"),
        header: word("header"),
        automatic: mail.automatic === true,
        spam: mail.spam === true,
        proven: mail.proven === true,
      }) as { copy?: { to: string; from_name: string; reply_to: string } } | null;
      if (kept === null) return json({ error: "no_such_address" }, 404);
      if (kept.copy) {
        const { places } = settings;
        // Best effort: the reply itself is stored.
        await sender.send({
          key: `copy-${word("id")}`,
          from: `"${
            kept.copy.from_name.replace(/["\\<>\r\n]/g, "")
          } via Tapish" <replies@${places.sendDomain}>`,
          to: kept.copy.to,
          replyTo: kept.copy.reply_to,
          subject: word("subject").replace(/\s*[\r\n]+\s*/g, " "),
          text:
            `${word("text")}\n\n--\nReply in Tapish to keep the conversation in one place: ${places.site}\n` +
            "A reply from your own mailbox goes straight to them and will not show in Tapish.",
          html: "",
          headers: {},
        }).catch(() => console.error("copy of a reply not sent"));
      }
      return json({ ok: true });
    }
    case "mail": {
      const secret = request.headers.get("x-worker-secret");
      if (!settings.workerSecret || !secret || !same(secret, settings.workerSecret)) {
        return json({ error: "secret" }, 401);
      }
      // Somebody waits for a code, so these go first.
      const codes = await sendCodes(call, sender, settings.places);
      const sent = await sendDue(call, sender, settings.places, settings.getPaper);
      const letters = await sendLetters(call, sender, settings.places);
      return json({ sent: codes + letters + sent + await sendBookings(call, sender, settings.places) });
    }
  }
  return json({ error: "path" }, 404);
}
