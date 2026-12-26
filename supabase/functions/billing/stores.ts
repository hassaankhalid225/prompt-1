import type { Event } from "./provider.ts";
import { hex, same } from "./signature.ts";

/** What RevenueCat tells about the App Store and Google Play.
 * https://www.revenuecat.com/docs/integrations/webhooks/event-types-and-fields */
interface StoreEvent {
  id: string;
  type: string;
  event_timestamp_ms: number;
  app_user_id: string;
  original_app_user_id?: string;
  product_id: string;
  new_product_id?: string;
  original_transaction_id?: string;
  expiration_at_ms: number | null;
  grace_period_expiration_at_ms?: number | null;
  store?: string;
  currency?: string | null;
  price_in_purchased_currency?: number | null;
  cancel_reason?: string;
  environment?: string;
}

const channels: Record<string, string> = {
  APP_STORE: "app_store",
  PLAY_STORE: "play_store",
  TEST_STORE: "play_store",
};
const isId = (value: unknown): value is string =>
  typeof value === "string" && /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(value);

/** Null when the message does not carry the secret. */
export async function readStores(
  headers: Headers,
  body: string,
  secret: string,
  now = Date.now(),
  sandbox = false,
): Promise<Event[] | null> {
  const signed = headers.get("x-revenuecat-webhook-signature");
  if (signed) {
    const parts = Object.fromEntries(signed.split(",").map((p) => p.split("=")));
    if (
      !(Math.abs(now / 1000 - Number(parts.t)) < 300) ||
      !same(parts.v1 ?? "", await hex(secret, `${parts.t}.${body}`))
    ) return null;
  } else if (!same(headers.get("authorization") ?? "", `Bearer ${secret}`)) return null;

  const e = (JSON.parse(body) as { event: StoreEvent }).event;
  // A purchase in a test account costs nothing, so it buys nothing.
  if (!sandbox && (e.environment !== "PRODUCTION" || e.store === "TEST_STORE")) return [];
  const channel = channels[e.store ?? ""];
  // The app signs in to the store service with the id of the workspace.
  const workspace = [e.app_user_id, e.original_app_user_id].find(isId);
  const product = e.product_id ?? "";
  const plan = /team/.test(product) ? "team" : /pro/.test(product) ? "pro" : null;
  if (!channel || !workspace || !plan || !e.original_transaction_id) return [];
  const till = e.expiration_at_ms;
  const state = {
    INITIAL_PURCHASE: "active",
    RENEWAL: "active",
    UNCANCELLATION: "active",
    SUBSCRIPTION_EXTENDED: "active",
    REFUND_REVERSED: "active",
    // Money given back ends the plan at once.
    CANCELLATION: e.cancel_reason === "CUSTOMER_SUPPORT"
      ? "none"
      : e.cancel_reason === "BILLING_ERROR"
      ? "problem"
      : "cancelled",
    BILLING_ISSUE: "problem",
    EXPIRATION: "none",
  }[e.type];
  if (!state) return [];
  const until = state === "problem" ? e.grace_period_expiration_at_ms : till;
  const digits =
    new Intl.NumberFormat("en", { style: "currency", currency: e.currency ?? "USD" }).resolvedOptions()
      .maximumFractionDigits ?? 2;
  return [{
    id: e.id,
    at: new Date(e.event_timestamp_ms).toISOString(),
    provider: "stores",
    workspace,
    subscription: e.original_transaction_id,
    plan,
    period: /year|annual/.test(product) ? "year" : "month",
    state,
    until: until ? new Date(until).toISOString() : null,
    channel,
    ...(e.currency && e.price_in_purchased_currency
      ? { currency: e.currency, price_minor: Math.round(e.price_in_purchased_currency * 10 ** digits) }
      : {}),
  }];
}
