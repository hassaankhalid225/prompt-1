import { note } from "../_shared/problem.ts";
import { internet, isPublic, poster } from "./send.ts";
import { answer, type Call } from "./service.ts";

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

const settings = {
  workerSecret: env("MAIL_WORKER_SECRET"),
  post: poster(internet, {
    // Only for a walk through the app on one machine. Never set it on a server.
    allowed: (ip) => isPublic(ip) || env("WEBHOOKS_TO_THIS_MACHINE") === "true" && ip === "127.0.0.1",
  }),
};
const later = (work: Promise<unknown>) => {
  const safe = work.catch((error) => note(error, "api", call));
  if (typeof EdgeRuntime !== "undefined") EdgeRuntime.waitUntil(safe);
};

Deno.serve({ port: Number(env("API_PORT") ?? 8000) }, async (request) => {
  try {
    return await answer(request, call, settings, later);
  } catch (error) {
    await note(error, "api", call);
    return Response.json({ error: "server_error", message: "Something went wrong. Try again." }, {
      status: 500,
    });
  }
});
