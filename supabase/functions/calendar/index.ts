import { caller, note } from "../_shared/problem.ts";
import { internet, isPublic } from "../_shared/internet.ts";
import { reader } from "./fetch.ts";
import { answer } from "./service.ts";

const env = (name: string) => Deno.env.get(name) || undefined;
const keyOf = (dictionary: string, single: string) => {
  const keys = env(dictionary);
  return (keys ? (JSON.parse(keys) as Record<string, string>).default : undefined) ?? env(single) ?? "";
};
const url = env("SUPABASE_URL") ?? "";
const publishable = keyOf("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
const call = caller(url, keyOf("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY"));

const settings = {
  site: (env("SITE_URL") ?? "http://localhost:8123").replace(/\/$/, ""),
  workerSecret: env("MAIL_WORKER_SECRET"),
  read: reader(internet, {
    // Only for a walk through the app on one machine. Never set it on a server.
    allowed: (ip) => isPublic(ip) || env("WEBHOOKS_TO_THIS_MACHINE") === "true" && ip === "127.0.0.1",
  }),
  as: (authorization: string) => async (name: string, args: Record<string, unknown>) => {
    const response = await fetch(`${url}/rest/v1/rpc/${name}`, {
      method: "POST",
      headers: { apikey: publishable, authorization, "content-type": "application/json" },
      body: JSON.stringify(args),
    });
    const text = await response.text();
    return response.ok && text !== "" ? JSON.parse(text) : null;
  },
};

Deno.serve({ port: Number(env("CALENDAR_PORT") ?? 8000) }, async (request) => {
  try {
    return await answer(request, call, settings);
  } catch (error) {
    await note(error, "calendar", call);
    return Response.json({ error: "server" }, { status: 500 });
  }
});
