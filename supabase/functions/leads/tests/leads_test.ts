import { assertEquals, assertNotEquals } from "@std/assert";
import { read } from "../engine.ts";
import { answer, type Settings, turnstile } from "../service.ts";
import { sign } from "../signature.ts";
import { leadOf, minorOf } from "../webhook.ts";

const row = {
  id: "l1",
  title: "Enquiry from Sara",
  description: "",
  source: "form",
  captured_text: "We need a Shopify store. Budget: $1,500. \nLocation: Germany",
  tags: [],
  skills: [],
  field_sources: {},
  client_signals: {},
  flags: {},
  from_stranger: true,
};
const work = {
  lead: row,
  currency: "USD",
  month_first: false,
  today: "2027-01-10",
  rules: null,
  skills: ["Shopify"],
};

Deno.test("the rules of the app read and score on the server", () => {
  const { facts, score } = read({ ...work, now: "2027-01-10T10:00:00Z" });
  assertEquals([facts.value_minor, facts.value_currency, facts.client_country], [150000, "USD", "DE"]);
  assertEquals(facts.skills, ["Shopify"]);
  assertEquals(score > 0 && score <= 100, true);
  const poor = read({ ...work, minimum_fixed: 900000, now: "2027-01-10T10:00:00Z" });
  assertEquals(poor.score < score, true);
});

const body = {
  title: "Online shop for a bakery",
  client: { name: "Lena", email: "lena@example.com", country: "DE" },
  budget: { kind: "fixed", amount: "1500.00", currency: "EUR" },
  deadline: "2027-02-15",
  skills: ["Shopify"],
  relationship: "contacted_me",
  something: "else",
};

Deno.test("the body of a webhook becomes a lead", () => {
  const { fields, problems } = leadOf(body);
  assertEquals(problems, []);
  assertEquals([fields.value_minor, fields.client_email, fields.relationship], [
    150000,
    "lena@example.com",
    "contactedMe",
  ]);
  assertEquals("something" in fields, false);
  assertEquals([minorOf("10.5", "JPY"), minorOf(10, "JPY"), minorOf("1.234", "KWD"), minorOf("-1", "EUR")], [
    null,
    10,
    1234,
    null,
  ]);
});

Deno.test("every problem is named", () => {
  const { problems } = leadOf({
    client: { email: "x", country: "Germany" },
    budget: { amount: 5 },
    deadline: "2027-02-31",
    tags: "a",
    relationship: "friend",
  });
  assertEquals(problems.map((p) => p.field), [
    "title",
    "client.email",
    "client.country",
    "budget.currency",
    "deadline",
    "tags",
    "relationship",
  ]);
});

const hook = "11111111-1111-4111-8111-111111111111";
const said: Array<[string, Record<string, unknown>]> = [];
const call = (name: string, args: Record<string, unknown>) => {
  said.push([name, args]);
  if (name === "hook_open") {
    return Promise.resolve(
      args.token === "right-token" ? { signed: true, secret: "s", state: "open" } : null,
    );
  }
  if (name === "hook_take") {
    return Promise.resolve(args.fields ? { status: "created", lead_id: "l9" } : { status: "test_ok" });
  }
  if (name === "intake_work") return Promise.resolve([]);
  if (name === "form_page") return Promise.resolve(args.form === "f" ? { state: "open" } : null);
  if (name === "form_entry") return Promise.resolve({ state: "thanks" });
  return Promise.resolve(null);
};
const settings: Settings = { networkKey: "k", read, site: "https://app.example", workerSecret: "w" };
const send = async (headers: Record<string, string>, text = JSON.stringify(body)) => {
  const response = await answer(
    new Request(`https://x/functions/v1/leads/hook/${hook}`, {
      method: "POST",
      headers: { "content-type": "application/json", authorization: "Bearer right-token", ...headers },
      body: text,
    }),
    call,
    settings,
  );
  return [response.status, await response.json()];
};
const signed = async (time = Math.floor(Date.now() / 1000), key = "k1", text = JSON.stringify(body)) => ({
  "idempotency-key": key,
  "x-tapish-signature": `t=${time},v1=${await sign("s", String(time), key, text)}`,
});

Deno.test("a webhook needs its token and its signature", async () => {
  assertEquals((await send({ authorization: "Bearer wrong-token" }))[0], 401);
  assertEquals((await send({}))[0], 401);
  assertEquals((await send(await signed(1)))[0], 401);
  assertEquals((await send({ ...await signed(), "idempotency-key": "another" }))[0], 401);
  assertEquals((await send(await signed(), JSON.stringify({ title: "changed" })))[0], 401);
  assertEquals((await send({ ...await signed(), "content-type": "text/plain" }))[0], 415);
  const [status, made] = await send(await signed());
  assertEquals([status, made.lead_url], [201, "https://app.example/leads/l9"]);
  assertEquals((await send({ ...await signed(), "x-tapish-test": "1" }))[1], { status: "test_ok" });
  assertEquals((await send(await signed(undefined, "k1", "[]"), "[]"))[0], 400);
  assertEquals((await send(await signed(undefined, "k1", "{}"), "{}"))[0], 422);
});

Deno.test("a form: the network is scrambled and a person check is asked once", async () => {
  const post = (more: Partial<Settings> = {}) =>
    answer(
      new Request("https://x/functions/v1/leads/form", {
        method: "POST",
        headers: { "x-forwarded-for": "9.9.9.9, 1.1.1.1" },
        body: JSON.stringify({ form: "f", entry: { seconds: "7", answers: {} }, check: "abc" }),
      }),
      call,
      { ...settings, ...more },
    );
  await post();
  let entry = said.findLast(([name]) => name === "form_entry")![1];
  assertEquals([entry.person, (entry.entry as { seconds: number }).seconds], ["none", 7]);
  assertNotEquals(entry.network, "9.9.9.9");
  await post({ check: () => Promise.resolve("passed") });
  entry = said.findLast(([name]) => name === "form_entry")![1];
  assertEquals(entry.person, "passed");
  const page = await answer(new Request("https://x/leads/form?key=no"), call, settings);
  assertEquals(page.status, 404);
  await page.body?.cancel();
});

Deno.test("the person check says none when its service is away", async () => {
  assertEquals(await turnstile("s", () => Promise.reject(new Error()))("x", ""), "none");
  assertEquals(
    await turnstile("s", () => Promise.resolve(Response.json({ success: false })))("x", ""),
    "failed",
  );
  assertEquals(await turnstile("s")("", ""), "failed");
});

Deno.test("only the clock starts the reader", async () => {
  const ask = (secret: string) =>
    answer(
      new Request("https://x/functions/v1/leads", { method: "POST", headers: { "x-worker-secret": secret } }),
      call,
      settings,
    );
  assertEquals((await ask("no")).status, 401);
  assertEquals(await (await ask("w")).json(), { read: 0 });
});
