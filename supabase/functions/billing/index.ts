import { note } from "../_shared/problem.ts";
import { Paddle } from "./paddle.ts";
import { answer, type Call, NotAllowed } from "./service.ts";
import { Simulated } from "./simulated.ts";

const env = (name: string) => Deno.env.get(name) || undefined;
const keyOf = (dictionary: string, single: string) => {
  const keys = env(dictionary);
  return (keys ? (JSON.parse(keys) as Record<string, string>).default : undefined) ?? env(single) ?? "";
};
const url = env("SUPABASE_URL") ?? "";
const secret = keyOf("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");
const publishable = keyOf("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");

const caller = (apikey: string, authorization?: string): Call => async (name, args) => {
  const response = await fetch(`${url}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: { apikey, ...(authorization ? { authorization } : {}), "content-type": "application/json" },
    body: JSON.stringify(args),
  });
  const text = await response.text();
  if (!response.ok) {
    if (response.status === 401 || response.status === 403) throw new NotAllowed(name);
    throw new Error(`${name}: ${response.status} ${/"code":\s*"(\w+)"/.exec(text)?.[1] ?? ""}`);
  }
  return text === "" ? null : JSON.parse(text);
};

const site = (env("SITE_URL") ?? "http://localhost:8123").replace(/\/$/, "");
const page = env("PAYMENT_PAGE_URL") ?? `${site}/pay.html`;
const key = env("PADDLE_API_KEY");
const paddle = key
  ? new Paddle({
    key,
    webhookSecret: env("PADDLE_WEBHOOK_SECRET"),
    page,
    prices: Object.fromEntries(
      ["pro month", "pro year", "team month", "team year"].flatMap((name) => {
        const id = env(`PADDLE_PRICE_${name.toUpperCase().replace(" ", "_")}`);
        return id ? [[name, id]] : [];
      }),
    ),
  })
  : undefined;
// Only where somebody asked for it: with it, everybody gets a plan without paying.
const simulated = !paddle && env("BILLING_SIMULATED") === "true" ? new Simulated(page) : undefined;
const token = env("PADDLE_CLIENT_TOKEN");

const settings = {
  web: paddle ?? simulated ?? null,
  paddle,
  simulated,
  app: site,
  page: paddle && token ? { token, sandbox: paddle.test } : undefined,
  storeSecret: env("REVENUECAT_WEBHOOK_SECRET"),
  storeSandbox: env("STORES_SANDBOX") === "true",
  as: (authorization: string) => caller(publishable, authorization),
};
const call = caller(secret, secret.startsWith("sb_") ? undefined : `Bearer ${secret}`);

Deno.serve(async (request) => {
  try {
    return await answer(request, call, settings);
  } catch (error) {
    await note(error, "billing", call);
    return Response.json({ error: "server" }, {
      status: 500,
      headers: { "access-control-allow-origin": "*" },
    });
  }
});
