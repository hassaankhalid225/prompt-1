import { textOf } from "../_shared/read.ts";
import type { Paddle } from "./paddle.ts";
import {
  BillingFailed,
  type BillingProvider,
  type Buyer,
  type Event,
  type Period,
  type Plan,
  type Refs,
} from "./provider.ts";
import type { Simulated } from "./simulated.ts";
import { readStores } from "./stores.ts";

export type Call = (name: string, args: Record<string, unknown>) => Promise<unknown>;

export interface Settings {
  /** Null when plans cannot be bought on the web. */
  web: BillingProvider | null;
  paddle?: Paddle;
  simulated?: Simulated;
  /** The settings of Paddle.js for the payment page. The token is public. */
  page?: { token: string; sandbox: boolean };
  /** Where the app is. The payment page may stand on another address. */
  app: string;
  storeSecret?: string;
  /** Test purchases of the phone stores count too. */
  storeSandbox?: boolean;
  /** Calls the database as the person of this request. Throws NotAllowed. */
  as: (authorization: string) => Call;
}
export class NotAllowed extends Error {}

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
  "access-control-allow-methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) => Response.json(body, { status, headers: cors });
const isId = (value: unknown): value is string =>
  typeof value === "string" && /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(value);
const isPlan = (value: unknown): value is Plan => value === "pro" || value === "team";
const isPeriod = (value: unknown): value is Period => value === "month" || value === "year";
const rank = { free: 0, pro: 1, team: 2 };

/** Stores what a payment service told. */
export async function take(events: Event[], call: Call, provider: BillingProvider | null): Promise<void> {
  let second = false;
  for (const event of events) {
    const { purchase, ...rest } = event;
    if (typeof purchase === "string" && isId(purchase) && !event.workspace) {
      const bought = await call("purchase_of", { purchase }) as { workspace: string; payer: string } | null;
      if (bought) Object.assign(rest, { workspace: bought.workspace, payer: bought.payer });
    }
    // The payment of a second plan is not one of this workspace.
    if (second) continue;
    const said = await call("apply_billing", { event: rest }) as { second?: boolean };
    if (said.second) {
      second = true;
      // Without a payment in it another message follows that has one.
      if (event.payment) await provider?.giveBack(event);
    }
  }
}

export async function answer(request: Request, call: Call, settings: Settings): Promise<Response> {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "POST") return json({ error: "method" }, 405);
  const what = new URL(request.url).pathname.split("/").at(-1);
  const text = await textOf(request, 500_000);
  if (text === null) return json({ error: "too_long" }, 413);
  const { web } = settings;

  // The services ------------------------------------------------------------
  if (what === "paddle") {
    const events = await settings.paddle?.read(request.headers, text);
    if (!events) return json({ error: "signature" }, 401);
    await take(events, call, settings.paddle!);
    return json({ ok: true });
  }
  if (what === "stores") {
    const events = settings.storeSecret
      ? await readStores(request.headers, text, settings.storeSecret, undefined, settings.storeSandbox)
      : null;
    if (!events) return json({ error: "signature" }, 401);
    await take(events, call, null);
    return json({ ok: true });
  }

  let body: Record<string, unknown> = {};
  try {
    body = text ? JSON.parse(text) : {};
  } catch {
    return json({ error: "not_json" }, 400);
  }

  // The payment page ----------------------------------------------------------
  if (what === "page") {
    return json({ app: settings.app, ...(settings.page ?? { test: settings.simulated !== undefined }) });
  }
  if (what === "test") {
    if (!settings.simulated || !isId(body.purchase)) return json({ error: "purchase" }, 404);
    const purchase = await call("purchase_of", { purchase: body.purchase }) as
      | { name: string; plan: Plan; period: Period; fresh: boolean }
      | null;
    if (!purchase?.fresh) return json({ error: "purchase" }, 404);
    const price = (await settings.simulated.prices()).find((p) =>
      p.plan === purchase.plan && p.period === purchase.period
    );
    if (body.action === "pay") {
      const channel = ["app_store", "play_store"].includes(String(body.channel))
        ? String(body.channel)
        : "web";
      await take(
        settings.simulated.paid(body.purchase, purchase.plan, purchase.period, channel),
        call,
        settings.simulated,
      );
    }
    return json({ name: purchase.name, ...price });
  }

  // The app -------------------------------------------------------------------
  const authorization = request.headers.get("authorization");
  if (!authorization) return json({ error: "not_signed_in" }, 401);
  if (what === "about") {
    if (!web) return json({ prices: [] });
    return json({ provider: web.title, test: web.test, prices: await web.prices() });
  }
  if (!isId(body.workspace)) return json({ error: "workspace" }, 400);
  let buyer: Buyer;
  try {
    buyer = await settings.as(authorization)("billing_person", { workspace: body.workspace }) as Buyer;
  } catch (error) {
    if (error instanceof NotAllowed) return json({ error: "no_permission" }, 403);
    throw error;
  }
  const refs = await call("billing_refs", { workspace: body.workspace }) as Refs;
  const { plan, period } = body;
  const ours = web !== null && refs.live && refs.provider === web.name;

  try {
    switch (what) {
      case "buy": {
        // A purchase in a phone app is started here too, so that the test store knows its workspace.
        if (!web || !isPlan(plan) || !isPeriod(period)) return json({ error: "plan" }, 400);
        if (refs.live) return json({ error: "has_plan" }, 409);
        const purchase = await call("note_purchase", {
          workspace: buyer.workspace,
          account: buyer.account,
          plan,
          period,
          provider: web.name,
        }) as string;
        return json({ url: await web.start(purchase, plan, period, buyer), purchase });
      }
      case "preview":
      case "change": {
        if (!ours || !isPlan(plan) || !isPeriod(period)) return json({ error: "plan" }, 400);
        const higher = rank[plan] > rank[refs.plan] ||
          (plan === refs.plan && refs.period === "month" && period === "year");
        // Moving to a shorter period, or down and to another period, is cancelling and buying again.
        const lower = rank[plan] < rank[refs.plan] && period === refs.period;
        if (refs.state !== "active" || !(higher || lower)) return json({ error: "change" }, 409);
        if (what === "preview") {
          return json(
            higher
              ? { starts: "now", ...await web!.preview(refs, plan, period) }
              : { starts: "later", at: refs.until },
          );
        }
        await take(
          higher ? await web!.change(refs, plan, period) : [await web!.later(refs, plan)],
          call,
          web,
        );
        return json({ ok: true });
      }
      case "keep":
      case "resume":
      case "cancel": {
        if (!ours) return json({ error: "plan" }, 409);
        if (what === "cancel" && refs.state === "cancelled") return json({ ok: true });
        if (what === "resume" && refs.state !== "cancelled") return json({ error: "change" }, 409);
        await take([await web![what](refs)], call, web);
        if (what === "cancel" && (body.reason || body.words)) {
          await call("note_leaving", {
            plan: refs.plan,
            reason: String(body.reason ?? ""),
            words: String(body.words ?? ""),
          });
        }
        return json({ ok: true });
      }
      case "manage":
        if (!ours) return json({ error: "plan" }, 409);
        return json({ url: await web!.manage(refs) });
      case "receipt": {
        if (!web || !isId(body.payment)) return json({ error: "payment" }, 400);
        const found = await call("receipt_of", { payment: body.payment }) as {
          workspace: string;
          outside: string;
        } | null;
        if (found?.workspace !== buyer.workspace) return json({ error: "payment" }, 404);
        return json({ url: await web.receipt(found.outside) });
      }
    }
  } catch (error) {
    if (!(error instanceof BillingFailed)) throw error;
    console.error(error.message);
    return json({ error: "service" }, 502);
  }
  return json({ error: "path" }, 404);
}
