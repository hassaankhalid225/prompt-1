import {
  BillingFailed,
  type BillingProvider,
  type Buyer,
  type Event,
  type Period,
  type Plan,
  type Price,
  type Refs,
} from "./provider.ts";
import { hex, same } from "./signature.ts";

export interface PaddleSettings {
  key: string;
  webhookSecret?: string;
  /** The id of each price in the catalog, such as "pro month". */
  prices: Record<string, string>;
  /** The page with Paddle.js. */
  page: string;
}

interface Subscription {
  id: string;
  status: string;
  customer_id: string;
  updated_at?: string;
  current_billing_period: { starts_at: string; ends_at: string } | null;
  scheduled_change: { action: string; effective_at: string } | null;
  items: { price: { id: string; unit_price?: { amount: string; currency_code: string } } }[];
  custom_data: { purchase?: string; keep?: Plan; keep_minor?: number; keep_until?: string } | null;
}
interface Transaction {
  id: string;
  subscription_id: string | null;
  currency_code: string;
  billed_at: string | null;
  custom_data: { purchase?: string } | null;
  items: { price: { id: string } }[];
  details: { totals: { grand_total: string } };
}

/** https://developer.paddle.com/api-reference */
export class Paddle implements BillingProvider {
  readonly name = "paddle";
  readonly title = "Paddle";
  readonly test: boolean;
  private readonly root: string;
  private known: Promise<Price[]> | null = null;

  constructor(private readonly settings: PaddleSettings, private readonly ask: typeof fetch = fetch) {
    this.test = settings.key.includes("_sdbx_");
    this.root = this.test ? "https://sandbox-api.paddle.com" : "https://api.paddle.com";
  }

  private async call<T>(method: string, path: string, body?: unknown): Promise<T> {
    const response = await this.ask(this.root + path, {
      method,
      signal: AbortSignal.timeout(20_000),
      headers: {
        authorization: `Bearer ${this.settings.key}`,
        "content-type": "application/json",
        "paddle-version": "1",
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const text = await response.text();
    if (!response.ok) {
      const code = /"code":\s*"(\w+)"/.exec(text)?.[1] ?? "";
      throw new BillingFailed(`paddle ${method} ${path.split("/")[1]}: ${response.status} ${code}`);
    }
    return (JSON.parse(text) as { data: T }).data;
  }

  private priceId(plan: Plan, period: Period): string {
    const id = this.settings.prices[`${plan} ${period}`];
    if (!id) throw new BillingFailed("no such price");
    return id;
  }

  private planOf(price: string): { plan: Plan; period: Period } | null {
    const found = Object.entries(this.settings.prices).find(([, id]) => id === price)?.[0].split(" ");
    return found ? { plan: found[0] as Plan, period: found[1] as Period } : null;
  }

  prices(): Promise<Price[]> {
    this.known ??= this.call<{ id: string; unit_price: { amount: string; currency_code: string } }[]>(
      "GET",
      `/prices?id=${Object.values(this.settings.prices).join(",")}&status=active`,
    ).then((rows) =>
      rows.flatMap((row) => {
        const of = this.planOf(row.id);
        return of
          ? [{ ...of, minor: Number(row.unit_price.amount), currency: row.unit_price.currency_code }]
          : [];
      })
    ).catch((error) => {
      this.known = null;
      throw error;
    });
    return this.known;
  }

  async start(purchase: string, plan: Plan, period: Period, _buyer: Buyer): Promise<string> {
    // The page fills in nothing about the person: they type their email to the seller themselves.
    const made = await this.call<{ id: string; checkout: { url: string | null } | null }>(
      "POST",
      "/transactions",
      {
        items: [{ price_id: this.priceId(plan, period), quantity: 1 }],
        custom_data: { purchase },
        checkout: { url: this.settings.page },
      },
    );
    return made.checkout?.url ?? `${this.settings.page}?_ptxn=${made.id}`;
  }

  async preview(refs: Refs, plan: Plan, period: Period) {
    const shown = await this.call<{
      currency_code: string;
      immediate_transaction: { details: { totals: { grand_total: string } } } | null;
    }>("PATCH", `/subscriptions/${refs.subscription}/preview`, {
      items: [{ price_id: this.priceId(plan, period), quantity: 1 }],
      proration_billing_mode: "prorated_immediately",
    });
    return {
      minor: Number(shown.immediate_transaction?.details.totals.grand_total ?? 0),
      currency: shown.currency_code,
    };
  }

  private async patch(refs: Refs, fields: Record<string, unknown>): Promise<Event> {
    return this.said(await this.call<Subscription>("PATCH", `/subscriptions/${refs.subscription}`, fields));
  }

  async change(refs: Refs, plan: Plan, period: Period) {
    return [
      await this.patch(refs, {
        items: [{ price_id: this.priceId(plan, period), quantity: 1 }],
        proration_billing_mode: "prorated_immediately",
        on_payment_failure: "prevent_change",
        custom_data: {},
      }),
    ];
  }

  // The next bill is for the lower plan. What the person paid for is noted on the subscription.
  later(refs: Refs, plan: Plan) {
    return this.patch(refs, {
      items: [{ price_id: this.priceId(plan, refs.period!), quantity: 1 }],
      proration_billing_mode: "do_not_bill",
      custom_data: { keep: refs.plan, keep_minor: refs.price_minor, keep_until: refs.until },
    });
  }

  keep(refs: Refs) {
    return this.patch(refs, {
      items: [{ price_id: this.priceId(refs.plan as Plan, refs.period!), quantity: 1 }],
      proration_billing_mode: "do_not_bill",
      custom_data: {},
    });
  }

  async cancel(refs: Refs) {
    return this.said(
      await this.call<Subscription>("POST", `/subscriptions/${refs.subscription}/cancel`, {
        // A period that was not paid for has nothing left to keep.
        effective_from: refs.state === "problem" ? "immediately" : "next_billing_period",
      }),
    );
  }

  resume(refs: Refs) {
    return this.patch(refs, { scheduled_change: null });
  }

  async manage(refs: Refs) {
    const made = await this.call<{
      urls: {
        general: { overview: string };
        subscriptions: { update_subscription_payment_method: string }[];
      };
    }>("POST", `/customers/${refs.customer}/portal-sessions`, { subscription_ids: [refs.subscription] });
    return made.urls.subscriptions[0]?.update_subscription_payment_method ?? made.urls.general.overview;
  }

  async receipt(payment: string) {
    return (await this.call<{ url: string }>("GET", `/transactions/${payment}/invoice`)).url;
  }

  async giveBack(event: Event) {
    if (event.subscription) {
      await this.call("POST", `/subscriptions/${event.subscription}/cancel`, {
        effective_from: "immediately",
      });
    }
    if (event.payment) {
      await this.call("POST", "/adjustments", {
        action: "refund",
        type: "full",
        transaction_id: event.payment,
        reason: "The workspace has a plan already",
      });
    }
  }

  /** The state of a subscription in our words. */
  private said(s: Subscription, id?: string, at?: string): Event {
    const item = this.planOf(s.items[0]?.price.id ?? "");
    if (!item) throw new BillingFailed("unknown price");
    const moment = at ?? s.updated_at ?? new Date().toISOString();
    const till = s.current_billing_period?.ends_at ?? null;
    const cancels = s.scheduled_change?.action === "cancel";
    const state = s.status === "past_due"
      ? "problem"
      : s.status === "active" || s.status === "trialing"
      ? cancels ? "cancelled" : "active"
      : "none";
    const kept = s.custom_data?.keep && s.custom_data.keep_until &&
      Date.parse(s.custom_data.keep_until) > Date.parse(moment) &&
      Date.parse(s.custom_data.keep_until) === Date.parse(till ?? "");
    const price = s.items[0].price.unit_price;
    return {
      id: id ?? `${s.id}:${moment}`,
      at: moment,
      provider: this.name,
      subscription: s.id,
      customer: s.customer_id,
      ...(kept
        ? {
          plan: s.custom_data!.keep,
          period: item.period,
          next_plan: item.plan,
          next_period: item.period,
          price_minor: s.custom_data!.keep_minor,
        }
        : { ...item, ...(price ? { price_minor: Number(price.amount) } : {}) }),
      ...(price ? { currency: price.currency_code } : {}),
      state,
      // The seven days after a failed payment are counted by the database.
      until: state === "problem" ? null : cancels ? s.scheduled_change!.effective_at : till,
      channel: "web",
      purchase: s.custom_data?.purchase,
    };
  }

  /** Null when the signature is not right. https://developer.paddle.com/webhooks/signature-verification */
  async read(headers: Headers, body: string, now = Date.now()): Promise<Event[] | null> {
    const parts = (headers.get("paddle-signature") ?? "").split(";").map((p) => p.split("="));
    const at = parts.find(([k]) => k === "ts")?.[1];
    if (!this.settings.webhookSecret || !at || Math.abs(now / 1000 - Number(at)) > 60) return null;
    const wanted = await hex(this.settings.webhookSecret, `${at}:${body}`);
    if (!parts.some(([k, v]) => k === "h1" && same(v, wanted))) return null;
    const told = JSON.parse(body) as {
      event_id: string;
      event_type: string;
      occurred_at: string;
      data: unknown;
    };
    if (told.event_type.startsWith("subscription.")) {
      return [this.said(told.data as Subscription, told.event_id, told.occurred_at)];
    }
    if (told.event_type === "transaction.completed" || told.event_type === "transaction.payment_failed") {
      const t = told.data as Transaction;
      const failed = told.event_type !== "transaction.completed";
      const payment: Event = {
        id: told.event_id,
        at: told.occurred_at,
        provider: this.name,
        what: "payment",
        payment: t.id,
        subscription: t.subscription_id,
        purchase: t.custom_data?.purchase,
        amount: Number(t.details.totals.grand_total),
        currency: t.currency_code,
        result: failed ? "failed" : "paid",
        ...this.planOf(t.items[0]?.price.id ?? ""),
      };
      // A first try that failed belongs to no plan yet; a change of a card costs nothing.
      if (failed && !t.subscription_id || payment.amount === 0 || !payment.plan) return [];
      if (failed || !t.subscription_id) return [payment];
      // The purchase stands on the payment for certain, so the plan is read together with it.
      const plan = this.said(await this.call<Subscription>("GET", `/subscriptions/${t.subscription_id}`));
      return [{ ...plan, purchase: plan.purchase ?? payment.purchase, payment: t.id }, payment];
    }
    if (told.event_type === "adjustment.created" || told.event_type === "adjustment.updated") {
      const a = told.data as {
        action: string;
        type?: string;
        status: string;
        transaction_id: string;
        subscription_id: string | null;
        currency_code: string;
      };
      if (a.action !== "refund" || a.status !== "approved" || a.type === "partial" || !a.subscription_id) {
        return [];
      }
      return [{
        id: told.event_id,
        at: told.occurred_at,
        provider: this.name,
        what: "payment",
        payment: a.transaction_id,
        subscription: a.subscription_id,
        amount: 0,
        currency: a.currency_code,
        result: "refunded",
      }];
    }
    return [];
  }
}
