import { note } from "../_shared/problem.ts";
import { paperFrom } from "./papers.ts";
import { NoSender, ResendSender } from "./sender.ts";
import { answer, type Call } from "./service.ts";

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

const key = env("RESEND_API_KEY");
const domain = env("MAIL_DOMAIN");
const sender = key && domain ? new ResendSender(key) : new NoSender();
const settings = {
  places: {
    sendDomain: domain ?? "send.example.com",
    replyDomain: env("MAIL_REPLY_DOMAIN") ?? "reply.example.com",
    site: (env("SITE_URL") ?? "http://localhost:8123").replace(/\/$/, ""),
    functionUrl: `${env("PUBLIC_FUNCTIONS_URL") ?? `${url}/functions/v1`}/mail`,
    support: env("SUPPORT_EMAIL"),
  },
  workerSecret: env("MAIL_WORKER_SECRET"),
  resendSecret: env("RESEND_WEBHOOK_SECRET"),
  inboundSecret: env("MAIL_INBOUND_SECRET"),
  getPaper: paperFrom(`${url}/functions/v1`),
};

Deno.serve(async (request) => {
  try {
    return await answer(request, call, sender, settings);
  } catch (error) {
    await note(error, "mail", call);
    return Response.json({ error: "server" }, { status: 500 });
  }
});
