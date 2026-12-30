import { textOf } from "../_shared/read.ts";
import { caller, note } from "../_shared/problem.ts";
import { type About, Assistant, type AssistantEvent } from "./assistant.ts";
import { ClaudeProvider } from "./claude.ts";
import { GrokProvider } from "./grok.ts";
import { NotSignedIn, RestDatabase } from "./database.ts";
import { instructionsVersion } from "./rules/drafting.ts";
import type { Brief } from "./rules/facts.ts";
import { suggest } from "./support.ts";
import { AiService, type Change, type Event } from "./service.ts";

declare const EdgeRuntime: { waitUntil(work: Promise<unknown>): void } | undefined;

const env = (name: string) => Deno.env.get(name) || undefined;
const keyOf = (dictionary: string, single: string) => {
  const keys = env(dictionary);
  return (keys ? (JSON.parse(keys) as Record<string, string>).default : undefined) ?? env(single) ?? "";
};
const tell = caller(env("SUPABASE_URL") ?? "", keyOf("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY"));
type Effort = "low" | "medium" | "high";

const key = env("ANTHROPIC_API_KEY");
const grok = env("GROK_API_KEY");
// Claude whenever its key is there. Grok is for tests before that.
const provider = key
  ? new ClaudeProvider({
    key,
    strongModel: env("AI_STRONG_MODEL") ?? "claude-opus-5-6",
    strongFallback: env("AI_STRONG_MODEL_FALLBACK") ?? "claude-opus-5-5",
    smallModel: env("AI_SMALL_MODEL") ?? "claude-haiku-5-5",
    effort: {
      strong: (env("AI_STRONG_EFFORT") ?? "medium") as Effort,
      small: (env("AI_SMALL_EFFORT") ?? "low") as Effort,
    },
  })
  : grok
  ? new GrokProvider({ key: grok, strongModel: "grok-4.7", smallModel: "grok-4.3" })
  : null;
// The app names the company that gets the text.
const maker = key ? "anthropic" : grok ? "xai" : null;

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
  "access-control-allow-methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) => Response.json(body, { status, headers: cors });
const isId = (value: unknown): value is string =>
  typeof value === "string" && /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(value);

function changeOf(value: unknown): Change | null {
  const c = value as Record<string, unknown>;
  const paragraph = typeof c?.paragraph === "string" ? c.paragraph : undefined;
  if (c?.kind === "paragraph" && paragraph) return { kind: "paragraph", paragraph };
  if (c?.kind === "claim" && paragraph && typeof c.words === "string") {
    return { kind: "claim", paragraph, words: c.words.slice(0, 500) };
  }
  if (c?.kind === "ask" && typeof c.text === "string" && c.text.trim()) {
    return { kind: "ask", paragraph, text: c.text.slice(0, 500) };
  }
  if (c?.kind === "angle" && ["problem", "similar", "question", "plan"].includes(String(c.angle))) {
    return { kind: "angle", angle: c.angle as "problem" };
  }
  return null;
}

function aboutOf(value: unknown): About | null {
  const a = value as Record<string, unknown> | null;
  return a && typeof a.kind === "string" && typeof a.id === "string" && typeof a.title === "string"
    ? { kind: a.kind.slice(0, 20), id: a.id.slice(0, 300), title: a.title.slice(0, 200) }
    : null;
}

/** Sends what happens while it happens. The work goes on when the app is closed. */
function stream(work: (send: (event: Event | AssistantEvent) => void) => Promise<void>): Response {
  const encoder = new TextEncoder();
  const { readable, writable } = new TransformStream<Uint8Array, Uint8Array>();
  const writer = writable.getWriter();
  const put = (text: string) => void writer.write(encoder.encode(text)).catch(() => {});
  const alive = setInterval(() => put(": alive\n\n"), 10_000);
  const done = work((event) => put(`data: ${JSON.stringify(event)}\n\n`))
    .catch(async (error) => {
      if (error instanceof NotSignedIn) return put('data: {"event":"failed","reason":"not_signed_in"}\n\n');
      put('data: {"event":"failed","reason":"error"}\n\n');
      await note(error, "ai", tell);
    })
    .finally(() => {
      clearInterval(alive);
      writer.close().catch(() => {});
    });
  if (typeof EdgeRuntime !== "undefined") EdgeRuntime.waitUntil(done);
  return new Response(readable, {
    headers: { ...cors, "content-type": "text/event-stream", "cache-control": "no-store" },
  });
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "POST") return json({ error: "method" }, 405);
  const authorization = request.headers.get("authorization");
  if (!authorization) return json({ error: "not_signed_in" }, 401);
  let body: Record<string, unknown>;
  try {
    const text = await textOf(request, 1_200_000);
    if (text === null || text.length > 400_000) return json({ error: "too_long" }, 413);
    body = JSON.parse(text);
  } catch {
    return json({ error: "not_json" }, 400);
  }
  if (body.task === "about") return json({ sample: provider === null, maker });
  const database = new RestDatabase(
    env("SUPABASE_URL") ?? "",
    {
      publishable: keyOf("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY"),
      secret: keyOf("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY"),
    },
    authorization,
    instructionsVersion,
  );
  if (body.task === "assist") {
    // Without a key the app answers by itself, with its sample assistant.
    if (!provider) return json({ error: "sample" }, 409);
    const assistant = new Assistant(database, provider);
    if (isId(body.go_on)) {
      const task = body.go_on;
      return stream((send) => assistant.goOn(task, (body.results ?? {}) as Record<string, unknown>, send));
    }
    const { workspace, chat, message, words } = body;
    if (!isId(workspace) || !isId(chat) || !isId(message) || typeof words !== "string") {
      return json({ error: "message" }, 400);
    }
    return stream((send) =>
      assistant.ask({ workspace, chat, message, words, about: aboutOf(body.about) }, send)
    );
  }
  if (body.task === "suggest") {
    if (!isId(body.ticket)) return json({ error: "ticket" }, 400);
    try {
      return json(await suggest(database, provider, body.ticket));
    } catch (error) {
      if (error instanceof NotSignedIn) return json({ error: "not_signed_in" }, 401);
      await note(error, "ai", tell);
      return json({ error: "server" }, 500);
    }
  }
  if (!isId(body.lead)) return json({ error: "lead" }, 400);
  const lead = body.lead;
  const service = new AiService(database, provider);
  try {
    switch (body.task) {
      case "read":
        return json(await service.read(lead));
      case "check":
        return json(await service.check(lead));
      case "draft":
        return stream((send) => service.draft(lead, (body.brief ?? {}) as Brief, send));
      case "change": {
        const change = changeOf(body.change);
        if (!change) return json({ error: "change" }, 400);
        return stream((send) => service.change(lead, change, body.use_draft === true, send));
      }
      default:
        return json({ error: "task" }, 400);
    }
  } catch (error) {
    if (error instanceof NotSignedIn) return json({ error: "not_signed_in" }, 401);
    await note(error, "ai", tell);
    return json({ error: "server" }, 500);
  }
});
