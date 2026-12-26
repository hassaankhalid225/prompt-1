import { type Post, signed } from "./send.ts";

/** Calls a function of supabase/migrations/20270112000022_api_and_events.sql. */
export type Call = (name: string, args: Record<string, unknown>) => Promise<unknown>;

export interface Settings {
  workerSecret?: string;
  post: Post;
}

interface Work {
  id: string;
  address: string;
  body: Record<string, unknown>;
  secrets: string[];
}

const largest = 256 * 1024;

// No header lets a page of another site read an answer: a key never belongs in a browser.
const json = (body: unknown, status = 200, headers: Record<string, string> = {}) =>
  Response.json(body, { status, headers: { "cache-control": "no-store", ...headers } });
const refuse = (status: number, error: string, message: string) => json({ error, message }, status);

/** Compares in the same time wherever the first difference is. */
function same(a: string, b: string): boolean {
  const [x, y] = [a, b].map((text) => new TextEncoder().encode(text));
  let differs = x.length ^ y.length;
  for (let i = 0; i < x.length; i++) differs |= x[i] ^ (y[i] ?? 0);
  return differs === 0;
}

/** Reads at most [most] bytes; null when there is more. */
async function textOf(request: Request, most: number): Promise<string | null> {
  if (!request.body) return "";
  const parts: Uint8Array[] = [];
  let size = 0;
  for await (const part of request.body) {
    size += part.length;
    if (size > most) return null;
    parts.push(part);
  }
  const all = new Uint8Array(size);
  let at = 0;
  for (const part of parts) {
    all.set(part, at);
    at += part.length;
  }
  return new TextDecoder().decode(all);
}

/** Sends the events that are due, several at a time. */
export async function sendDue(call: Call, post: Post, now = () => Date.now()): Promise<number> {
  let sent = 0;
  for (let round = 0; round < 5; round++) {
    const work = await call("hook_work", {}) as Work[];
    await Promise.all(work.map(async (item) => {
      const body = JSON.stringify(item.body);
      const begun = now();
      const result = await post(item.address, body, {
        "content-type": "application/json",
        "user-agent": "Tapish-Webhooks/1.0",
        "tapish-event": String(item.body.event),
        "tapish-delivery": item.id,
        "tapish-signature": await signed(item.secrets, body, Math.floor(begun / 1000)),
      });
      await call("hook_sent", {
        delivery: item.id,
        code: result.code ?? null,
        ms: now() - begun,
        reply: result.reply ?? null,
        problem: result.problem ?? null,
      });
    }));
    sent += work.length;
    if (work.length < 20) break;
  }
  return sent;
}

export async function answer(
  request: Request,
  call: Call,
  settings: Settings,
  later: (work: Promise<unknown>) => void = () => {},
): Promise<Response> {
  const url = new URL(request.url);
  const path = url.pathname.replace(/^\/(functions\/v1\/)?api\/?/, "").split("/").filter(Boolean);

  if (path[0] === "work" && path.length === 1 && request.method === "POST") {
    const secret = request.headers.get("x-worker-secret");
    if (!settings.workerSecret || !secret || !same(secret, settings.workerSecret)) {
      return refuse(401, "secret", "This address is for the server itself.");
    }
    return json({ sent: await sendDue(call, settings.post) });
  }
  if (path.shift() !== "v1") return refuse(404, "not_found", "Addresses begin with /v1/.");

  let body: unknown = null;
  if (request.method === "POST" || request.method === "PATCH") {
    const text = await textOf(request, largest);
    if (text === null) return refuse(413, "too_large", "The body is larger than 256 KB.");
    try {
      // The database cannot hold a zero character.
      body = JSON.parse(text, (_, value) => typeof value === "string" ? value.replaceAll("\0", "") : value);
    } catch {
      return refuse(400, "bad_request", "The body is not JSON.");
    }
  }
  const token = /^Bearer\s+(\S+)$/i.exec(request.headers.get("authorization") ?? "")?.[1] ?? "";
  const result = await call("api_call", {
    token,
    method: request.method,
    path,
    query: Object.fromEntries(url.searchParams),
    body,
    idempotency: request.headers.get("idempotency-key"),
  }) as { code: number; body: Record<string, unknown> };
  if (result.code === 201) later(sendDue(call, settings.post));
  const wait = result.body.retry_after_seconds;
  return json(result.body, result.code, typeof wait === "number" ? { "retry-after": String(wait) } : {});
}
