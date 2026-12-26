import { encrypted, to64, token, un64, type Vapid } from "./webpush.ts";

/** One alert as public.alert_work gives it out. */
export interface Alert {
  id: string;
  channel: "push" | "slack" | "telegram";
  kind: string;
  text: string;
  /** The text may hold words a stranger wrote. */
  details: boolean;
  path: string;
  phone: boolean | null;
  address: string;
  p256dh: string | null;
  auth: string | null;
}

/** `gone`: this device or chat will never take one again. */
export type Sent = { problem?: string; gone?: boolean };

export interface FcmAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

export interface Channels {
  site: string;
  vapid?: Vapid;
  fcm?: FcmAccount;
  telegram?: string;
  ask?: typeof fetch;
}

/**
 * Words that a stranger may have written, made harmless for a chat: no line breaks, no address that
 * can be pressed, nobody is called by name (PRD 01, section 4.9, rule 8).
 */
export function harmless(text: string): string {
  const plain = text
    // deno-lint-ignore no-control-regex
    .replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028-\u202e\u2060-\u2069\ufeff]+/g, " ")
    .replace(/(?<=[\p{L}\p{N}])\.(?=[\p{L}\p{N}])/gu, "[.]")
    .replace(/:\/\//g, "[:]//")
    .replace(/[@#/](?=[\p{L}\p{N}_])/gu, (sign) => `${sign}\u200b`)
    .trim();
  const letters = [...plain];
  return letters.length > 200 ? `${letters.slice(0, 199).join("")}…` : plain;
}

const forSlack = (text: string) => text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

export function slackMessage(alert: Alert, site: string) {
  const text = forSlack(alert.details ? harmless(alert.text) : alert.text);
  return {
    text,
    mrkdwn: false,
    parse: "none",
    unfurl_links: false,
    unfurl_media: false,
    blocks: [
      { type: "section", text: { type: "plain_text", text, emoji: false } },
      { type: "context", elements: [{ type: "mrkdwn", text: `<${site}${alert.path}|Open in Tapish>` }] },
    ],
  };
}

export const telegramMessage = (alert: Alert, site: string) => ({
  chat_id: alert.address,
  text: `${alert.details ? harmless(alert.text) : alert.text}\n${site}${alert.path}`,
  link_preview_options: { is_disabled: true },
});

let google: { token: string; until: number } | undefined;

async function googleToken(account: FcmAccount, ask: typeof fetch): Promise<string> {
  if (google && google.until > Date.now() + 60_000) return google.token;
  const part = (value: unknown) => to64(new TextEncoder().encode(JSON.stringify(value)));
  const now = Math.floor(Date.now() / 1000);
  const audience = "https://oauth2.googleapis.com/token";
  const said = `${part({ alg: "RS256", typ: "JWT" })}.${
    part({
      iss: account.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: audience,
      iat: now,
      exp: now + 3600,
    })
  }`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    un64(account.private_key.replace(/-----[A-Z ]+-----|\s/g, "")),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sign = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(said));
  const response = await ask(audience, {
    method: "POST",
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${said}.${to64(new Uint8Array(sign))}`,
    }),
  });
  if (!response.ok) throw new Error(`google_token: ${response.status}`);
  const { access_token, expires_in } = await response.json();
  google = { token: access_token, until: Date.now() + expires_in * 1000 };
  return access_token;
}

/** Sends one alert. The answer never holds an address or a word of the alert. */
export async function sendAlert(alert: Alert, channels: Channels): Promise<Sent> {
  const ask = channels.ask ?? fetch;
  const send = (url: string, init: RequestInit) =>
    ask(url, { method: "POST", redirect: "error", signal: AbortSignal.timeout(10_000), ...init });
  const json = (body: unknown, headers: Record<string, string> = {}) => ({
    headers: { "content-type": "application/json", ...headers },
    body: JSON.stringify(body),
  });
  try {
    if (alert.channel === "slack") {
      const response = await send(alert.address, json(slackMessage(alert, channels.site)));
      const said = await response.text();
      if (response.ok) return {};
      const gone =
        /no_service|no_active_hooks|channel_is_archived|channel_not_found|invalid_token|no_team|team_disabled|user_not_found|action_prohibited/
          .test(said);
      return { problem: `slack ${response.status}`, gone: gone || response.status === 410 };
    }
    if (alert.channel === "telegram") {
      if (!channels.telegram) return { problem: "not set up" };
      const response = await send(
        `https://api.telegram.org/bot${channels.telegram}/sendMessage`,
        json(telegramMessage(alert, channels.site)),
      );
      await response.body?.cancel();
      // 403: the bot was blocked, or taken out of the group.
      return response.ok ? {} : { problem: `telegram ${response.status}`, gone: response.status === 403 };
    }
    if (alert.phone) {
      if (!channels.fcm) return { problem: "not set up" };
      const response = await send(
        `https://fcm.googleapis.com/v1/projects/${channels.fcm.project_id}/messages:send`,
        json({
          message: {
            fid: alert.address,
            notification: { title: "Tapish", body: alert.text },
            data: { path: alert.path },
            android: { priority: "high", collapse_key: alert.kind, notification: { tag: alert.kind } },
            apns: { payload: { aps: { sound: "default", "thread-id": alert.kind } } },
          },
        }, { authorization: `Bearer ${await googleToken(channels.fcm, ask)}` }),
      );
      const said = await response.text();
      return response.ok ? {} : {
        problem: `fcm ${response.status}`,
        gone: response.status === 404 || said.includes("UNREGISTERED"),
      };
    }
    if (!channels.vapid) return { problem: "not set up" };
    const body = JSON.stringify({ text: alert.text, path: alert.path, tag: `${alert.kind}-${alert.path}` });
    const response = await send(alert.address, {
      headers: {
        ttl: "86400",
        urgency: "high",
        "content-type": "application/octet-stream",
        "content-encoding": "aes128gcm",
        authorization: `vapid t=${await token(
          channels.vapid,
          new URL(alert.address).origin,
        )}, k=${channels.vapid.publicKey}`,
      },
      body: await encrypted(body, alert.p256dh!, alert.auth!),
    });
    await response.body?.cancel();
    return response.ok
      ? {}
      : { problem: `push ${response.status}`, gone: response.status === 404 || response.status === 410 };
  } catch (error) {
    // The message of a failed request can hold the address, which is a secret.
    return { problem: error instanceof Error ? error.name : "error" };
  }
}
