import { textOf } from "../_shared/read.ts";
import { type Alert, type Channels, sendAlert } from "./channels.ts";

export type Call = (name: string, args: Record<string, unknown>) => Promise<unknown>;

export interface Settings {
  channels: Channels;
  workerSecret?: string;
  slack?: { id: string; secret: string };
  bot?: { name: string; secret: string };
  /** A caller with the sign-in of the person who asks. */
  as: (authorization: string) => Call;
}

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
};
const json = (body: unknown, status = 200) => Response.json(body, { status, headers: cors });

function same(a: string, b: string): boolean {
  let wrong = a.length ^ b.length;
  for (let i = 0; i < a.length; i++) wrong |= a.charCodeAt(i) ^ b.charCodeAt(i % (b.length || 1));
  return wrong === 0;
}

export async function sendDue(call: Call, channels: Channels): Promise<number> {
  const due = await call("alert_work", { most: 50 }) as Alert[];
  await Promise.all(due.map(async (alert) => {
    const { problem, gone } = await sendAlert(alert, channels);
    await call("alert_done", { alert: alert.id, trouble: problem ?? null, gone: gone ?? false });
  }));
  return due.length;
}

/** The code in a message to the bot. Everything else that is written to it is ignored. */
export function codeIn(text: unknown): string | undefined {
  return typeof text === "string"
    ? /^(?:\/start(?:@\w+)?\s+)?([0-9a-f]{40})$/.exec(text.trim())?.[1]
    : undefined;
}

export async function answer(request: Request, call: Call, settings: Settings): Promise<Response> {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  const { channels, slack, bot } = settings;
  const what = new URL(request.url).pathname.split("/").at(-1);
  const ask = channels.ask ?? fetch;
  const body = request.method === "POST" ? await textOf(request, 100_000) : "";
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
    // What this server can do. All of it is public.
    case "about":
      return json({
        push: channels.vapid?.publicKey ?? null,
        phone: channels.fcm !== undefined,
        slack: slack?.id ?? null,
        telegram: bot && channels.telegram ? bot.name : null,
      });
    case "work": {
      const secret = request.headers.get("x-worker-secret");
      if (!settings.workerSecret || !secret || !same(secret, settings.workerSecret)) {
        return json({ error: "secret" }, 401);
      }
      return json({ sent: await sendDue(call, channels) });
    }
    case "slack": {
      const authorization = request.headers.get("authorization");
      const { code, state } = read();
      if (!slack || !authorization || typeof code !== "string" || typeof state !== "string") {
        return json({ problem: "failed" }, 400);
      }
      if (await settings.as(authorization)("take_chat_code", { code: state }) !== true) {
        return json({ problem: "expired" });
      }
      const response = await ask("https://slack.com/api/oauth.v2.access", {
        method: "POST",
        signal: AbortSignal.timeout(10_000),
        body: new URLSearchParams({
          code,
          client_id: slack.id,
          client_secret: slack.secret,
          redirect_uri: `${channels.site}/settings/notifications/slack`,
        }),
      });
      const given = await response.json() as {
        ok: boolean;
        team?: { name?: string };
        incoming_webhook?: { url?: string; channel?: string };
      };
      const hook = given.incoming_webhook;
      if (!given.ok || !hook?.url?.startsWith("https://hooks.slack.com/")) return json({ problem: "failed" });
      const name = [hook.channel, given.team?.name].filter(Boolean).join(", ");
      const done = await call("connect_chat", {
        code: state,
        the_channel: "slack",
        the_address: hook.url,
        the_name: name,
      });
      return json(done === "ok" ? { name } : { problem: done });
    }
    case "telegram": {
      const secret = request.headers.get("x-telegram-bot-api-secret-token");
      if (!bot || !channels.telegram || !secret || !same(secret, bot.secret)) {
        return json({ error: "secret" }, 401);
      }
      const message = read().message as
        | { text?: string; chat?: { id?: number; title?: string; first_name?: string; username?: string } }
        | undefined;
      const code = codeIn(message?.text);
      const chat = message?.chat;
      if (code && chat?.id) {
        const done = await call("connect_chat", {
          code,
          the_channel: "telegram",
          the_address: String(chat.id),
          the_name: chat.title ?? chat.first_name ?? chat.username ?? "Telegram",
        });
        // Telegram takes the answer to its message in the reply itself.
        return json({
          method: "sendMessage",
          chat_id: chat.id,
          text: done === "ok"
            ? "Connected. Your Tapish alerts arrive here."
            : "This code has expired. Make a new one in Tapish, under Settings, Notifications.",
        });
      }
      return json({});
    }
  }
  return json({ error: "path" }, 404);
}
