import type { BillingProvider, Event, Period, Plan, Price, Refs } from "./provider.ts";

/** The prices of docs/04_PRD.md, section 4. Only this stand-in has them; a real service has its own. */
const list: Price[] = [
  { plan: "pro", period: "month", minor: 1500, currency: "USD" },
  { plan: "pro", period: "year", minor: 14400, currency: "USD" },
  { plan: "team", period: "month", minor: 3900, currency: "USD" },
  { plan: "team", period: "year", minor: 37200, currency: "USD" },
];
const priceOf = (plan: Plan, period: Period) => list.find((p) => p.plan === plan && p.period === period)!;

export function periodAfter(from: Date, period: Period): Date {
  const till = new Date(from);
  const months = period === "year" ? 12 : 1;
  till.setUTCMonth(till.getUTCMonth() + months);
  // From 31 January to the last day of February.
  if (till.getUTCDate() !== from.getUTCDate()) till.setUTCDate(0);
  return till;
}

/** Plays the payment service, for tests and for a server without keys. No money moves. */
export class Simulated implements BillingProvider {
  readonly name = "simulated";
  readonly title = "Test payments";
  readonly test = true;
  constructor(private readonly page: string, private readonly now = () => new Date()) {}

  prices() {
    return Promise.resolve(list);
  }
  start(purchase: string) {
    return Promise.resolve(`${this.page}?test=${purchase}`);
  }

  private event(refs: Partial<Refs>, more: Record<string, unknown>): Event {
    const at = this.now().toISOString();
    return {
      id: crypto.randomUUID(),
      at,
      provider: this.name,
      subscription: refs.subscription,
      customer: refs.customer,
      plan: refs.plan,
      period: refs.period,
      until: refs.until,
      price_minor: refs.price_minor,
      currency: refs.currency,
      state: "active",
      channel: refs.channel ?? "web",
      ...more,
    };
  }

  /** What a real service would tell after the payment page. */
  paid(purchase: string, plan: Plan, period: Period, channel = "web"): Event[] {
    const now = this.now();
    const price = priceOf(plan, period);
    const start = this.event({}, {
      subscription: `test_sub_${purchase}`,
      customer: `test_ctm_${purchase}`,
      purchase,
      plan,
      period,
      channel,
      until: periodAfter(now, period).toISOString(),
      price_minor: price.minor,
      currency: price.currency,
      payment: `test_txn_${purchase}`,
    });
    return [start, {
      ...start,
      id: crypto.randomUUID(),
      what: "payment",
      amount: price.minor,
      result: "paid",
    }];
  }

  preview(refs: Refs, plan: Plan, period: Period) {
    const price = priceOf(plan, period);
    const left = Math.max(0, Date.parse(refs.until!) - this.now().getTime());
    const whole = (refs.period === "year" ? 365 : 30) * 86_400_000;
    const back = Math.round(refs.price_minor! * Math.min(1, left / whole));
    const due = refs.period === period ? Math.round(price.minor * Math.min(1, left / whole)) : price.minor;
    return Promise.resolve({ minor: Math.max(0, due - back), currency: price.currency });
  }
  async change(refs: Refs, plan: Plan, period: Period) {
    const until = refs.period === period ? refs.until : periodAfter(this.now(), period).toISOString();
    const due = await this.preview(refs, plan, period);
    const event = this.event(refs, { plan, period, until, price_minor: priceOf(plan, period).minor });
    const payment = {
      ...event,
      id: crypto.randomUUID(),
      what: "payment",
      payment: `test_txn_${crypto.randomUUID()}`,
      amount: due.minor,
      result: "paid",
    };
    return due.minor > 0 ? [event, payment] : [event];
  }
  later(refs: Refs, plan: Plan) {
    return Promise.resolve(this.event(refs, { next_plan: plan, next_period: refs.period }));
  }
  keep(refs: Refs) {
    return Promise.resolve(this.event(refs, {}));
  }
  cancel(refs: Refs) {
    return Promise.resolve(this.event(refs, { state: refs.state === "problem" ? "none" : "cancelled" }));
  }
  resume(refs: Refs) {
    return Promise.resolve(this.event(refs, {}));
  }
  manage() {
    return Promise.resolve(null);
  }
  receipt() {
    return Promise.resolve(null);
  }
  giveBack() {
    return Promise.resolve();
  }
}
