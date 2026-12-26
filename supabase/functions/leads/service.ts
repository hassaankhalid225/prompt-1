import { textOf } from "../_shared/read.ts";
import type { Read } from "./engine.ts";
import { isSigned, same } from "./signature.ts";
import { leadOf } from "./webhook.ts";

/** Calls a function of supabase/migrations/20270110000020_arriving.sql. */
export type Call = (name: string, args: Record<string, unknown>) => Promise<unknown>;

export interface Settings {
  workerSecret?: string;
  /** Scrambles network addresses. */
  networkKey: string;
  /** The key of the person check for the page, and who asks about its answers. */
  siteKey?: string;
  check?: SpamCheck;
  read: (work: Record<string, unknown>) => Read;
  site: string;
  /** Asks the job boards and runs the saved searches. */
  boards?: () => Promise<{ boards: number; searches: number }>;
}

/** Whether a person filled in the form. "none": nobody could say. */
export type SpamCheck = (answer: string, address: string) => Promise<"passed" | "failed" | "none">;

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers":
    "authorization, apikey, content-type, x-client-info, idempotency-key, x-tapish-signature, x-tapish-test",
  "access-control-allow-methods": "GET, POST, OPTIONS",
};
const json = (body: unknown, status = 200, headers: Record<string, string> = {}) =>
  Response.json(body, { status, headers: { ...cors, ...headers } });

const hex = async (text: string) =>
  [...new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)))]
    .map((b) => b.toString(16).padStart(2, "0")).join("");

/** Cloudflare Turnstile. https://developers.cloudflare.com/turnstile/get-started/server-side-validation/ */
export const turnstile =
  (secret: string, ask: typeof fetch = fetch): SpamCheck => async (response, remoteip) => {
    if (!response) return "failed";
    try {
      const answer = await ask("https://challenges.cloudflare.com/turnstile/v0/siteverify", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ secret, response, remoteip }),
        signal: AbortSignal.timeout(5000),
      });
      if (!answer.ok) return "none";
      return (await answer.json()).success === true ? "passed" : "failed";
    } catch {
      return "none";
    }
  };

/** Reads and scores the leads that arrived. A lead that cannot be read is tried again by the database. */
export async function readAll(call: Call, read: Settings["read"], now = new Date()): Promise<number> {
  let done = 0;
  for (let round = 0; round < 10; round++) {
    const work = await call("intake_work", { most: 100 }) as Array<{ lead: { id: string } }>;
    for (const item of work) {
      try {
        const { facts, score } = read({ ...item, now: now.toISOString() });
        await call("intake_done", { lead: item.lead.id, facts, score });
        done++;
      } catch (error) {
        // The message can hold words of the lead.
        console.error("a lead was not read:", error instanceof Error ? error.name : "error");
      }
    }
    if (work.length < 100) break;
  }
  return done;
}

export async function answer(
  request: Request,
  call: Call,
  settings: Settings,
  later: (work: Promise<unknown>) => void = () => {},
): Promise<Response> {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  const url = new URL(request.url);
  const path = url.pathname.split("/").filter(Boolean);
  const at = path.indexOf("leads");
  const [what, id] = path.slice(at + 1);
  const soon = () => later(readAll(call, settings.read).catch(() => console.error("reading failed")));

  if (what === "form") {
    if (request.method === "GET") {
      const page = await call("form_page", { form: url.searchParams.get("key") ?? "" }) as object | null;
      return page ? json({ ...page, check: settings.siteKey ?? null }) : json({ state: "none" }, 404);
    }
    if (request.method !== "POST") return json({ error: "method" }, 405);
    const text = await textOf(request, 65_536);
    if (text === null) return json({ error: "too_large" }, 413);
    let body: { form?: unknown; entry?: Record<string, unknown>; check?: unknown };
    try {
      body = JSON.parse(text);
    } catch {
      return json({ error: "bad_json" }, 400);
    }
    if (typeof body?.form !== "string" || typeof body.entry !== "object" || !body.entry) {
      return json({ error: "shape" }, 400);
    }
    const seconds = Number(body.entry.seconds);
    const from = request.headers.get("cf-connecting-ip") ??
      (request.headers.get("x-forwarded-for") ?? "").split(",")[0].trim();
    const person = settings.check ? await settings.check(String(body.check ?? ""), from) : "none";
    const result = await call("form_entry", {
      form: body.form,
      entry: {
        ...body.entry,
        seconds: Number.isFinite(seconds) ? seconds : 0,
        news: body.entry.news === true,
      },
      network: await hex(settings.networkKey + from),
      person,
    });
    soon();
    return json(result);
  }

  if (what === "hook") {
    if (request.method !== "POST") return json({ error: "method" }, 405);
    const hook = /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(id ?? "") ? id : null;
    if (!hook) return json({ error: "not_found" }, 404);
    const refuse = async (status: number, error: string, more: object = {}) => {
      await call("hook_note", { hook, result: error, signed: request.headers.has("x-tapish-signature") });
      return json({ error, ...more }, status);
    };
    const token = /^Bearer (\S{10,200})$/i.exec(request.headers.get("authorization") ?? "")?.[1];
    const found = token
      ? await call("hook_open", { hook, token }) as { signed: boolean; secret: string; state: string } | null
      : null;
    if (!found) return json({ error: "unauthorized", message: "The token is missing or wrong." }, 401);
    if (found.state !== "open") return refuse(403, found.state);
    if (!/^application\/json\b/i.test(request.headers.get("content-type") ?? "")) {
      return refuse(415, "json_required");
    }
    const text = await textOf(request, 262_144);
    if (text === null) return refuse(413, "too_large");
    const inHeader = request.headers.get("idempotency-key");
    const signature = request.headers.get("x-tapish-signature");
    if (found.signed && !await isSigned(signature, inHeader ?? "", text, found.secret)) {
      return refuse(401, "unauthorized", {
        message: "The signature is missing, wrong or older than 5 minutes.",
      });
    }
    let body: Record<string, unknown>;
    try {
      body = JSON.parse(text);
      if (typeof body !== "object" || !body || Array.isArray(body)) throw new Error();
    } catch {
      return refuse(400, "bad_json", { message: "The body is not a JSON object." });
    }
    const key = inHeader ?? (found.signed ? null : body.idempotency_key);
    const { fields, problems } = leadOf(body);
    if (typeof key !== "string" || !key.length || key.length > 100) {
      problems.push({
        field: "idempotency_key",
        problem: "must be 1 to 100 characters, in the header Idempotency-Key",
      });
    }
    if (problems.length) return refuse(422, "invalid", { fields: problems });
    const result = await call("hook_take", {
      hook,
      key,
      signature: found.signed ? await hex(signature!) : null,
      fields: request.headers.get("x-tapish-test") === "1" ? null : fields,
    }) as { status?: string; error?: string; after?: number; lead_id?: string };
    if (result.error === "rate_limited") {
      return json({ error: result.error }, 429, { "retry-after": String(result.after ?? 60) });
    }
    if (result.error) return json({ error: result.error }, result.error === "signature_reused" ? 409 : 401);
    if (result.status === "created") {
      soon();
      return json({ ...result, lead_url: `${settings.site}/leads/${result.lead_id}` }, 201);
    }
    return json(result);
  }

  if ((what === undefined || what === "boards") && request.method === "POST") {
    const secret = request.headers.get("x-worker-secret");
    if (!settings.workerSecret || !secret || !same(secret, settings.workerSecret)) {
      return json({ error: "secret" }, 401);
    }
    if (what === "boards") {
      const result = await settings.boards?.() ?? { boards: 0, searches: 0 };
      soon();
      return json(result);
    }
    return json({ read: await readAll(call, settings.read) });
  }
  return json({ error: "path" }, 404);
}
