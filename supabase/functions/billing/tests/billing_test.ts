import { assertEquals, assertRejects } from "@std/assert";
import { Paddle } from "../paddle.ts";
import type { Refs } from "../provider.ts";
import { answer, type Call, NotAllowed, type Settings } from "../service.ts";
import { hex } from "../signature.ts";
import { periodAfter, Simulated } from "../simulated.ts";
import { readStores } from "../stores.ts";

const workspace = "aaaaaaaa-0000-0000-0000-000000000000";
const purchase = "cccccccc-0000-0000-0000-000000000000";
const none: Refs = {
  provider: null,
  subscription: null,
  customer: null,
  payer: null,
  plan: "free",
  period: null,
  state: "none",
  channel: null,
  until: null,
  price_minor: null,
  currency: null,
  live: false,
};
const pro: Refs = {
  ...none,
  provider: "simulated",
  subscription: "s1",
  plan: "pro",
  period: "month",
  state: "active",
  channel: "web",
  until: "2027-02-01T00:00:00Z",
  price_minor: 1500,
  currency: "USD",
  live: true,
};

/** Plays the database. */
function base(refs: Refs = none, manages = true) {
  const events: Record<string, unknown>[] = [];
  const calls: string[] = [];
  const call: Call = (name, args) => {
    calls.push(name);
    if (name === "billing_refs") return Promise.resolve(refs);
    if (name === "note_purchase") return Promise.resolve(purchase);
    if (name === "purchase_of") {
      return Promise.resolve({
        workspace,
        payer: "p1",
        plan: "pro",
        period: "month",
        name: "Northlight",
        fresh: true,
      });
    }
    if (name === "apply_billing") events.push(args.event as Record<string, unknown>);
    return Promise.resolve({ ok: true });
  };
  const simulated = new Simulated("https://app.example.com/pay.html", () => new Date("2027-01-17T00:00:00Z"));
  const settings: Settings = {
    web: simulated,
    simulated,
    app: "https://app.example.com",
    as: () => () =>
      manages
        ? Promise.resolve({ account: "p1", email: "ana@northlight.example", workspace, name: "Northlight" })
        : Promise.reject(new NotAllowed("no")),
  };
  const ask = async (
    path: string,
    body: unknown,
    more: Partial<Settings> = {},
    headers: HeadersInit = { authorization: "Bearer me" },
  ) => {
    const response = await answer(
      new Request(`https://db.example.com/functions/v1/billing/${path}`, {
        method: "POST",
        headers,
        body: typeof body === "string" ? body : JSON.stringify(body),
      }),
      call,
      { ...settings, ...more },
    );
    return { status: response.status, ...await response.json() };
  };
  return { ask, events, calls };
}

Deno.test("buying ends in a plan only through the payment page", async () => {
  const { ask, events } = base();
  const start = await ask("buy", { workspace, plan: "pro", period: "month" });
  assertEquals(start.url, `https://app.example.com/pay.html?test=${purchase}`);
  assertEquals(events.length, 0);
  assertEquals((await ask("test", { purchase }, {}, {})).minor, 1500);
  assertEquals(events.length, 0);
  await ask("test", { purchase, action: "pay" }, {}, {});
  assertEquals(events.map((e) => [e.workspace, e.payer, e.plan, e.state, e.what]), [
    [workspace, "p1", "pro", "active", undefined],
    [workspace, "p1", "pro", "active", "payment"],
  ]);
  assertEquals(events[0].until, "2027-02-17T00:00:00.000Z");
});

Deno.test("who may not manage, or is not signed in, buys nothing", async () => {
  const { ask, calls } = base(none, false);
  assertEquals((await ask("buy", { workspace, plan: "pro", period: "month" })).status, 403);
  assertEquals((await ask("cancel", { workspace }, {}, {})).status, 401);
  assertEquals(calls, []);
});

Deno.test("a workspace has one plan, and a plan of a store is not changed here", async () => {
  assertEquals((await base(pro).ask("buy", { workspace, plan: "team", period: "month" })).status, 409);
  const store = { ...pro, provider: "stores", channel: "app_store" as const };
  assertEquals((await base(store).ask("cancel", { workspace })).status, 409);
});

Deno.test("up starts now and shows its cost, down waits for the end of the period", async () => {
  const { ask, events } = base(pro);
  const shown = await ask("preview", { workspace, plan: "team", period: "month" });
  // Half of the period is left: half of 39 less half of 15.
  assertEquals([shown.starts, shown.minor], ["now", 1200]);
  assertEquals(events.length, 0);
  await ask("change", { workspace, plan: "team", period: "month" });
  assertEquals([events[0].plan, events[0].until, events[0].price_minor], ["team", pro.until, 3900]);

  const team = base({ ...pro, plan: "team", price_minor: 3900 });
  assertEquals((await team.ask("preview", { workspace, plan: "pro", period: "month" })).starts, "later");
  await team.ask("change", { workspace, plan: "pro", period: "month" });
  assertEquals([team.events[0].plan, team.events[0].next_plan], ["team", "pro"]);
  assertEquals(
    (await base({ ...pro, period: "year" }).ask("change", { workspace, plan: "pro", period: "month" }))
      .status,
    409,
  );
});

Deno.test("cancelling keeps the period that was paid for, and nothing of one that was not", async () => {
  const paid = base(pro);
  await paid.ask("cancel", { workspace, reason: "price", words: "" });
  assertEquals([paid.events[0].state, paid.events[0].until], ["cancelled", pro.until]);
  assertEquals(paid.calls.includes("note_leaving"), true);
  const failed = base({ ...pro, state: "problem" });
  await failed.ask("cancel", { workspace });
  assertEquals(failed.events[0].state, "none");
  const back = base({ ...pro, state: "cancelled" });
  await back.ask("resume", { workspace });
  assertEquals(back.events[0].state, "active");
});

Deno.test("without a payment service there is nothing to buy", async () => {
  const { ask } = base();
  assertEquals((await ask("about", {}, { web: null, simulated: undefined })).prices, []);
  assertEquals((await ask("test", { purchase, action: "pay" }, { simulated: undefined })).status, 404);
  assertEquals((await ask("paddle", "{}")).status, 401);
  assertEquals((await ask("stores", "{}")).status, 401);
});

Deno.test("a month after the last day of a long month", () => {
  assertEquals(
    periodAfter(new Date("2027-01-31T10:00:00Z"), "month").toISOString(),
    "2027-02-28T10:00:00.000Z",
  );
  assertEquals(
    periodAfter(new Date("2028-02-29T10:00:00Z"), "year").toISOString(),
    "2029-02-28T10:00:00.000Z",
  );
});

// Paddle ------------------------------------------------------------------------

const subscription = {
  id: "sub_1",
  status: "active",
  customer_id: "ctm_1",
  updated_at: "2027-01-01T10:00:00Z",
  current_billing_period: { starts_at: "2027-01-01T10:00:00Z", ends_at: "2027-02-01T10:00:00Z" },
  scheduled_change: null as unknown,
  items: [{ price: { id: "pri_pro_m", unit_price: { amount: "1500", currency_code: "USD" } } }],
  custom_data: { purchase } as Record<string, unknown> | null,
};
function paddle(answers: Record<string, unknown> = {}) {
  const asked: { method: string; path: string; body: Record<string, unknown> }[] = [];
  const service = new Paddle({
    key: "pdl_sdbx_apikey_1",
    webhookSecret: "secret",
    page: "https://pay.example.com/pay.html",
    prices: {
      "pro month": "pri_pro_m",
      "pro year": "pri_pro_y",
      "team month": "pri_team_m",
      "team year": "pri_team_y",
    },
  }, (input, init) => {
    const path = String(input).replace("https://sandbox-api.paddle.com", "");
    asked.push({ method: init!.method!, path, body: init!.body ? JSON.parse(String(init!.body)) : {} });
    const data = Object.entries(answers).find(([start]) => path.startsWith(start))?.[1];
    return Promise.resolve(
      data ? Response.json({ data }) : Response.json({ error: { code: "not_found" } }, { status: 404 }),
    );
  });
  const told = async (event_type: string, data: unknown, at = "2027-01-01T10:00:05Z", secret = "secret") => {
    const body = JSON.stringify({ event_id: "evt_1", event_type, occurred_at: at, data });
    const now = Date.parse("2027-01-01T10:00:06Z");
    const signature = `ts=${now / 1000};h1=${await hex(secret, `${now / 1000}:${body}`)}`;
    return service.read(new Headers({ "paddle-signature": signature }), body, now);
  };
  return { service, asked, told };
}

Deno.test("paddle: only a signed message counts", async () => {
  const { service, told } = paddle();
  assertEquals(await told("subscription.updated", subscription, undefined, "other"), null);
  assertEquals(await service.read(new Headers(), "{}"), null);
  const [event] = (await told("subscription.updated", subscription))!;
  assertEquals(
    [event.plan, event.period, event.state, event.until, event.price_minor, event.purchase],
    ["pro", "month", "active", "2027-02-01T10:00:00Z", 1500, purchase],
  );
});

Deno.test("paddle: each state of a subscription", async () => {
  const { told } = paddle();
  const of = async (more: object) => (await told("subscription.updated", { ...subscription, ...more }))![0];
  const cancelled = await of({
    scheduled_change: { action: "cancel", effective_at: "2027-02-01T10:00:00Z" },
  });
  assertEquals([cancelled.state, cancelled.until], ["cancelled", "2027-02-01T10:00:00Z"]);
  const problem = await of({ status: "past_due" });
  assertEquals([problem.state, problem.until], ["problem", null]);
  assertEquals((await of({ status: "canceled", current_billing_period: null })).state, "none");
});

Deno.test("paddle: a lower plan waits for the next period", async () => {
  const later = {
    ...subscription,
    custom_data: { keep: "team", keep_minor: 3900, keep_until: "2027-02-01T10:00:00+00:00" },
  };
  const { service, asked, told } = paddle({ "/subscriptions/sub_1": later });
  const event = await service.later({
    ...pro,
    subscription: "sub_1",
    plan: "team",
    price_minor: 3900,
    until: "2027-02-01T10:00:00+00:00",
  }, "pro");
  assertEquals(asked[0].body.proration_billing_mode, "do_not_bill");
  assertEquals([event.plan, event.next_plan, event.price_minor], ["team", "pro", 3900]);
  const next = { starts_at: "2027-02-01T10:00:00Z", ends_at: "2027-03-01T10:00:00Z" };
  const [after] = (await told("subscription.updated", { ...later, current_billing_period: next }))!;
  assertEquals([after.plan, after.next_plan, after.price_minor], ["pro", undefined, 1500]);
});

Deno.test("paddle: a payment brings its plan, and a second one goes back", async () => {
  const { service, asked, told } = paddle({
    "/subscriptions/sub_1": { ...subscription, custom_data: null },
    "/adjustments": { id: "adj_1" },
  });
  const events = (await told("transaction.completed", {
    id: "txn_1",
    subscription_id: "sub_1",
    currency_code: "USD",
    custom_data: { purchase },
    items: [{ price: { id: "pri_pro_m" } }],
    details: { totals: { grand_total: "1800" } },
  }))!;
  assertEquals(events.map((e) => [e.what, e.purchase, e.payment, e.amount]), [
    [undefined, purchase, "txn_1", undefined],
    ["payment", purchase, "txn_1", 1800],
  ]);
  await service.giveBack(events[0]);
  assertEquals(asked.slice(1).map((a) => [a.method, a.path]), [
    ["POST", "/subscriptions/sub_1/cancel"],
    ["POST", "/adjustments"],
  ]);
});

Deno.test("paddle: a no of the service is no plan", async () => {
  await assertRejects(() => paddle().service.change({ ...pro, subscription: "sub_1" }, "team", "month"));
});

// The stores ------------------------------------------------------------------------

Deno.test("the stores: signed messages become the same events", async () => {
  const now = Date.parse("2027-01-01T10:00:00Z");
  const read = async (event: object, secret = "s", sandbox = false) => {
    const body = JSON.stringify({
      api_version: "1.0",
      event: {
        id: "e1",
        event_timestamp_ms: now,
        app_user_id: workspace,
        product_id: "tapish_pro:month",
        original_transaction_id: "GPA.1",
        store: "PLAY_STORE",
        expiration_at_ms: now + 86_400_000,
        environment: "PRODUCTION",
        currency: "USD",
        price_in_purchased_currency: 15,
        ...event,
      },
    });
    return readStores(
      new Headers({
        "x-revenuecat-webhook-signature": `t=${now / 1000},v1=${await hex(secret, `${now / 1000}.${body}`)}`,
      }),
      body,
      "s",
      now,
      sandbox,
    );
  };
  assertEquals(await read({ type: "RENEWAL" }, "other"), null);
  const [bought] = (await read({ type: "INITIAL_PURCHASE" }))!;
  assertEquals([bought.workspace, bought.plan, bought.period, bought.channel, bought.price_minor], [
    workspace,
    "pro",
    "month",
    "play_store",
    1500,
  ]);
  assertEquals((await read({ type: "CANCELLATION", cancel_reason: "UNSUBSCRIBE" }))![0].state, "cancelled");
  assertEquals((await read({ type: "CANCELLATION", cancel_reason: "CUSTOMER_SUPPORT" }))![0].state, "none");
  assertEquals((await read({ type: "BILLING_ISSUE", grace_period_expiration_at_ms: null }))![0].until, null);
  assertEquals(
    (await read({
      type: "EXPIRATION",
      product_id: "tapish_team_year",
      currency: "JPY",
      price_in_purchased_currency: 60000,
    }))![0].price_minor,
    60000,
  );
  assertEquals(await read({ type: "TEST" }), []);
  // A purchase in a test account gives a plan only on a test server.
  const test = { type: "INITIAL_PURCHASE", environment: "SANDBOX" };
  assertEquals(await read(test), []);
  assertEquals(await read({ type: "INITIAL_PURCHASE", store: "TEST_STORE" }), []);
  assertEquals((await read(test, "s", true))!.length, 1);
});
