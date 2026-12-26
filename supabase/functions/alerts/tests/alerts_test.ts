import { assert, assertEquals } from "@std/assert";
import { type Alert, harmless, sendAlert, slackMessage } from "../channels.ts";
import { answer, type Call, codeIn, type Settings } from "../service.ts";
import { encrypted, newKeys, to64, token, un64 } from "../webpush.ts";

Deno.test("a message is encrypted as in the example of RFC 8291", async () => {
  const mine = "BP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A8";
  const point = un64(mine);
  const jwk = { kty: "EC", crv: "P-256", x: to64(point.slice(1, 33)), y: to64(point.slice(33)) };
  const curve = { name: "ECDH", namedCurve: "P-256" };
  const pair = {
    publicKey: await crypto.subtle.importKey("jwk", jwk, curve, true, []),
    privateKey: await crypto.subtle.importKey(
      "jwk",
      { ...jwk, d: "yfWPiYE-n46HLnH0KqZOF1fJJU3MYrct3AELtAQ-oRw" },
      curve,
      true,
      ["deriveBits"],
    ),
  };
  assertEquals(
    to64(
      await encrypted(
        "When I grow up, I want to be a watermelon",
        "BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcxaOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4",
        "BTBZMqHH6r4Tts7J_aSIgg",
        pair,
        un64("DGv6ra1nlYgDCS1FRnbzlw"),
      ),
    ),
    "DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8w" +
      "EqKK6PBru3jl7A_yl95bQpu6cVPTpK4Mqgkf1CXztLVBSt2Ks3oZwbuwXPXLWyouBWLVWGNWQexSgSxsj_Qulcy4a-fN",
  );
});

Deno.test("the request to a push service is signed with our key", async () => {
  const keys = await newKeys();
  const said = await token({ ...keys, subject: "mailto:a@example.com" }, "https://push.example.com", 0);
  const [head, body, sign] = said.split(".");
  assertEquals(JSON.parse(new TextDecoder().decode(un64(body))), {
    aud: "https://push.example.com",
    exp: 43200,
    sub: "mailto:a@example.com",
  });
  const key = await crypto.subtle.importKey(
    "raw",
    un64(keys.publicKey),
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["verify"],
  );
  assert(
    await crypto.subtle.verify(
      { name: "ECDSA", hash: "SHA-256" },
      key,
      un64(sign),
      new TextEncoder().encode(`${head}.${body}`),
    ),
  );
});

const alert: Alert = {
  id: "1",
  channel: "slack",
  kind: "lead",
  text: "New lead: <!channel> *Pay* at evil.example/pay\n@everyone https://a.b",
  details: true,
  path: "/leads/1",
  phone: null,
  address: "https://hooks.slack.com/services/T/B/x",
  p256dh: null,
  auth: null,
};

Deno.test("words of a stranger can do nothing in a chat", () => {
  const said = harmless(alert.text);
  assertEquals(
    said,
    "New lead: <!channel> *Pay* at evil[.]example/\u200bpay @\u200beveryone https[:]//\u200ba[.]b",
  );
  const message = slackMessage(alert, "https://app.example.com");
  assertEquals(message.text.includes("<"), false);
  assertEquals(message.blocks[0].text?.type, "plain_text");
  assertEquals([...harmless("x".repeat(500))].length, 200);
});

Deno.test("each answer of a service is understood", async () => {
  const keys = await newKeys();
  const device = await newKeys();
  const browser: Alert = {
    ...alert,
    channel: "push",
    phone: false,
    address: "https://fcm.googleapis.com/fcm/send/1",
    p256dh: device.publicKey,
    auth: to64(new Uint8Array(16)),
  };
  const asked: { url: string; init: RequestInit }[] = [];
  const by = (status: number, text = "") => ({
    site: "https://app.example.com",
    vapid: { ...keys, subject: "mailto:a@example.com" },
    telegram: "bot-secret",
    ask: ((url: string, init: RequestInit) => {
      asked.push({ url, init });
      return Promise.resolve(new Response(text, { status }));
    }) as typeof fetch,
  });
  assertEquals(await sendAlert(browser, by(201)), {});
  const { headers, body } = asked[0].init as { headers: Record<string, string>; body: Uint8Array };
  assertEquals(headers["content-encoding"], "aes128gcm");
  assert(headers.authorization.endsWith(`k=${keys.publicKey}`));
  assertEquals(new TextDecoder().decode(body).includes("lead"), false);
  assertEquals(await sendAlert(browser, by(410)), { problem: "push 410", gone: true });
  assertEquals(await sendAlert(browser, by(500)), { problem: "push 500", gone: false });
  assertEquals(await sendAlert(alert, by(404, "no_service")), { problem: "slack 404", gone: true });
  assertEquals(await sendAlert({ ...alert, channel: "telegram", address: "5" }, by(403)), {
    problem: "telegram 403",
    gone: true,
  });
  const failing = { ...by(200), ask: (() => Promise.reject(new TypeError("bot-secret"))) as typeof fetch };
  assertEquals(await sendAlert({ ...alert, channel: "telegram" }, failing), { problem: "TypeError" });
});

const settings = (more: Partial<Settings> = {}): Settings => ({
  channels: { site: "https://app.example.com", telegram: "t" },
  workerSecret: "words",
  as: () => () => Promise.resolve(true),
  ...more,
});
const post = (path: string, body: unknown, headers: Record<string, string> = {}) =>
  new Request(`http://edge/alerts/${path}`, { method: "POST", headers, body: JSON.stringify(body) });

Deno.test("only the timer of the database starts the work", async () => {
  const called: string[] = [];
  const call: Call = (name) => {
    called.push(name);
    return Promise.resolve([]);
  };
  assertEquals((await answer(post("work", {}), call, settings())).status, 401);
  assertEquals((await answer(post("work", {}, { "x-worker-secret": "word" }), call, settings())).status, 401);
  assertEquals(called, []);
  assertEquals(
    (await answer(post("work", {}, { "x-worker-secret": "words" }), call, settings())).status,
    200,
  );
  assertEquals(called, ["alert_work"]);
});

Deno.test("a chat of Telegram is connected by its code, and nothing else is read", async () => {
  const code = "0123456789".repeat(4);
  assertEquals(codeIn(`/start ${code}`), code);
  assertEquals(codeIn(`/start@tapish_bot ${code}`), code);
  assertEquals(codeIn(code), code);
  assertEquals(codeIn(`please connect ${code}`), undefined);
  assertEquals(codeIn("/start"), undefined);
  const called: unknown[] = [];
  const call: Call = (_, args) => {
    called.push(args);
    return Promise.resolve("ok");
  };
  const bot = settings({ bot: { name: "tapish_bot", secret: "s" } });
  const update = { message: { text: `/start ${code}`, chat: { id: -5, title: "Team" } } };
  assertEquals((await answer(post("telegram", update), call, bot)).status, 401);
  const head = { "x-telegram-bot-api-secret-token": "s" };
  await answer(post("telegram", { message: { text: "hello", chat: { id: 5 } } }, head), call, bot);
  assertEquals(called, []);
  const reply = await (await answer(post("telegram", update, head), call, bot)).json();
  assertEquals(reply.chat_id, -5);
  assertEquals(called, [{ code, the_channel: "telegram", the_address: "-5", the_name: "Team" }]);
});

Deno.test("Slack is connected only for the person who asked for it", async () => {
  let given: Record<string, unknown> = {
    ok: true,
    team: { name: "North" },
    incoming_webhook: { url: "https://hooks.slack.com/services/T/B/x", channel: "#leads" },
  };
  const called: unknown[] = [];
  const call: Call = (_, args) => {
    called.push(args);
    return Promise.resolve("ok");
  };
  const set = (mine: boolean) =>
    settings({
      slack: { id: "1", secret: "2" },
      channels: {
        site: "https://app.example.com",
        ask: (() => Promise.resolve(Response.json(given))) as typeof fetch,
      },
      as: () => () => Promise.resolve(mine),
    });
  const ask = () => post("slack", { code: "c", state: "s" }, { authorization: "Bearer x" });
  assertEquals(await (await answer(ask(), call, set(false))).json(), { problem: "expired" });
  assertEquals(called, []);
  assertEquals(await (await answer(ask(), call, set(true))).json(), { name: "#leads, North" });
  given = { ok: true, incoming_webhook: { url: "https://evil.example/", channel: "#leads" } };
  assertEquals(await (await answer(ask(), call, set(true))).json(), { problem: "failed" });
  assertEquals(called.length, 1);
});
