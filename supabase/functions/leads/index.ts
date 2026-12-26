import { note } from "../_shared/problem.ts";
import { named, runBoards } from "./boards.ts";
import { read } from "./engine.ts";
import { answer, type Call, turnstile } from "./service.ts";

declare const EdgeRuntime: { waitUntil(work: Promise<unknown>): void } | undefined;

const env = (name: string) => Deno.env.get(name) || undefined;
const url = env("SUPABASE_URL") ?? "";
const keys = env("SUPABASE_SECRET_KEYS");
const secret = (keys ? (JSON.parse(keys) as Record<string, string>).default : undefined) ??
  env("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const call: Call = async (name, args) => {
  const response = await fetch(`${url}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: {
      apikey: secret,
      ...(secret.startsWith("sb_") ? {} : { authorization: `Bearer ${secret}` }),
      "content-type": "application/json",
    },
    body: JSON.stringify(args),
  });
  const text = await response.text();
  // The answer can hold a text, so only its code goes into the message.
  if (!response.ok) {
    throw new Error(`${name}: ${response.status} ${/"code":\s*"(\w+)"/.exec(text)?.[1] ?? ""}`);
  }
  return text === "" ? null : JSON.parse(text);
};

const check = env("TURNSTILE_SECRET_KEY");
const siteKey = env("TURNSTILE_SITE_KEY");
const settings = {
  workerSecret: env("MAIL_WORKER_SECRET"),
  networkKey: secret,
  siteKey: check ? siteKey : undefined,
  check: check && siteKey ? turnstile(check) : undefined,
  read,
  site: (env("SITE_URL") ?? "http://localhost:8123").replace(/\/$/, ""),
  boards: () =>
    runBoards(call, read, {
      enabled: named(env("JOB_FEEDS_ENABLED")),
      keys: { himalayas: env("HIMALAYAS_API_KEY") },
      agent: "Tapish/1.0 (job board reader)",
    }),
};
const later = (work: Promise<unknown>) => {
  if (typeof EdgeRuntime !== "undefined") EdgeRuntime.waitUntil(work);
};

Deno.serve(async (request) => {
  try {
    return await answer(request, call, settings, later);
  } catch (error) {
    await note(error, "leads", call);
    return Response.json({ error: "server_error" }, {
      status: 500,
      headers: { "access-control-allow-origin": "*" },
    });
  }
});
