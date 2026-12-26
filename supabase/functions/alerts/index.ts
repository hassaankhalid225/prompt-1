import { caller, note } from "../_shared/problem.ts";
import { answer } from "./service.ts";

const env = (name: string) => Deno.env.get(name) || undefined;
const keyOf = (dictionary: string, single: string) => {
  const keys = env(dictionary);
  return (keys ? (JSON.parse(keys) as Record<string, string>).default : undefined) ?? env(single) ?? "";
};
const url = env("SUPABASE_URL") ?? "";
const publishable = keyOf("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
const call = caller(url, keyOf("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY"));

const site = (env("SITE_URL") ?? "http://localhost:8123").replace(/\/$/, "");
const publicKey = env("VAPID_PUBLIC_KEY");
const privateKey = env("VAPID_PRIVATE_KEY");
const firebase = env("FIREBASE_SERVICE_ACCOUNT");
const slackId = env("SLACK_CLIENT_ID");
const slackSecret = env("SLACK_CLIENT_SECRET");
const botName = env("TELEGRAM_BOT_NAME");
const botSecret = env("TELEGRAM_WEBHOOK_SECRET");
const support = env("SUPPORT_EMAIL");

const settings = {
  workerSecret: env("MAIL_WORKER_SECRET"),
  channels: {
    site,
    vapid: publicKey && privateKey
      ? { publicKey, privateKey, subject: support ? `mailto:${support}` : site }
      : undefined,
    fcm: firebase ? JSON.parse(firebase) : undefined,
    telegram: env("TELEGRAM_BOT_TOKEN"),
  },
  slack: slackId && slackSecret ? { id: slackId, secret: slackSecret } : undefined,
  bot: botName && botSecret ? { name: botName, secret: botSecret } : undefined,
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

Deno.serve(async (request) => {
  try {
    return await answer(request, call, settings);
  } catch (error) {
    await note(error, "alerts", call);
    return Response.json({ error: "server" }, { status: 500 });
  }
});
