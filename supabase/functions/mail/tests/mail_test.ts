import { assert, assertEquals, assertStringIncludes } from "@std/assert";
import { compose, type Email, type Work } from "../compose.ts";
import { type MailSender, NoSender, ResendSender } from "../sender.ts";
import { answer, type Call, sendDue } from "../service.ts";

const places = {
  sendDomain: "send.example.com",
  replyDomain: "reply.example.com",
  site: "https://app.example.com",
  functionUrl: "https://db.example.com/functions/v1/mail",
};
const work: Work = {
  id: "m1",
  from_name: "Ana Reyes, Northlight",
  from_address: "northlight",
  to: "rosa@clinic.example",
  to_name: "Rosa Diaz",
  subject: "Any questions?",
  body: "Hi Rosa,\n\n<b>Hello</b>",
  reply_key: "r123",
  person: "Ana Reyes",
  person_email: "ana@northlight.example",
  business: "Northlight",
};
const settings = {
  places,
  workerSecret: "w",
  resendSecret: "whsec_" + btoa("resend"),
  inboundSecret: "inbound",
};
const post = (path: string, body: string, headers: Record<string, string> = {}) =>
  new Request(`https://db.example.com/functions/v1/${path}`, { method: "POST", body, headers });

async function sign(secret: string, text: string) {
  const bytes = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    bytes.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    [
      "sign",
    ],
  );
  return new Uint8Array(await crypto.subtle.sign("HMAC", key, bytes.encode(text)));
}
function recorder(answers: Record<string, unknown> = {}) {
  const calls: [string, Record<string, unknown>][] = [];
  const call: Call = (name, args) => {
    calls.push([name, args]);
    const given = answers[name];
    return Promise.resolve(typeof given === "function" ? given() : given ?? null);
  };
  return { calls, call };
}

Deno.test("an answer carries who writes, and no stop link", () => {
  const email = compose(work, places);
  assertEquals(email.from, '"Ana Reyes, Northlight" <northlight@send.example.com>');
  assertEquals(email.replyTo, "r123@reply.example.com");
  assertStringIncludes(email.text, "\n\n--\nAna Reyes · ana@northlight.example");
  assertEquals(email.text.includes("stop"), false);
  assertEquals("List-Unsubscribe" in email.headers, false);
  assertStringIncludes(email.html, "&lt;b&gt;Hello&lt;/b&gt;");
});

Deno.test("a follow-up carries the address, the link and the button of mail apps", () => {
  const email = compose(
    {
      ...work,
      stop_key: "k1",
      stop_kind: "followUps",
      postal: "1 Main Street\nSpringfield",
      references: ["<a>", "<b>"],
    },
    places,
  );
  assertStringIncludes(email.text, "Northlight, 1 Main Street, Springfield");
  assertStringIncludes(email.text, "Unsubscribe from follow-up emails: https://app.example.com/stop/k1");
  assertEquals(email.headers["List-Unsubscribe"], "<https://db.example.com/functions/v1/mail/stop?key=k1>");
  assertEquals(email.headers["In-Reply-To"], "<b>");
  assertStringIncludes(
    compose({ ...work, stop_key: "k", stop_kind: "all" }, places).text,
    "Do not email me again",
  );
});

Deno.test("a name or subject cannot add a header or an address", () => {
  const email = compose(
    { ...work, to_name: 'Rosa" <x@evil.example>', subject: "Hi\r\nBcc: x@evil.example" },
    places,
  );
  assertEquals(email.to, '"Rosa x@evil.example" <rosa@clinic.example>');
  assertEquals(email.subject, "Hi Bcc: x@evil.example");
});

Deno.test("what is due is sent once each, and a failure stops nobody else", async () => {
  let given = [work, { ...work, id: "m2" }];
  const { calls, call } = recorder({ mail_work: () => given.splice(0) });
  const sender: MailSender = {
    simulated: false,
    send: (email: Email) =>
      email.key === "m1" ? Promise.reject(new Error("mail service: 500")) : Promise.resolve("p2"),
  };
  assertEquals(await sendDue(call, sender, places), 1);
  const done = calls.filter(([name]) => name === "mail_done").map((
    [, a],
  ) => [a.message, a.provider, a.problem]);
  assertEquals(done, [["m1", null, "mail service: 500"], ["m2", "p2", null]]);
  given = [];
});

Deno.test("Resend gets the key against sending twice", async () => {
  let seen: RequestInit | undefined;
  const sender = new ResendSender("secret", (_url, init) => {
    seen = init;
    return Promise.resolve(Response.json({ id: "p1" }));
  });
  assertEquals(await sender.send(compose(work, places)), "p1");
  assertEquals((seen!.headers as Record<string, string>)["idempotency-key"], "m1");
  assertEquals(JSON.parse(seen!.body as string).reply_to, "r123@reply.example.com");
});

Deno.test("only the scheduler starts the sending", async () => {
  const { call } = recorder({ mail_work: [], booking_mail_work: [] });
  assertEquals((await answer(post("mail", "{}"), call, new NoSender(), settings)).status, 401);
  assertEquals(
    (await answer(post("mail", "{}", { "x-worker-secret": "x" }), call, new NoSender(), settings)).status,
    401,
  );
  assertEquals(
    (await answer(post("mail", "{}", { "x-worker-secret": "w" }), call, new NoSender(), settings)).status,
    200,
  );
  assertEquals(
    (await answer(post("mail", "{}", { "x-worker-secret": "" }), call, new NoSender(), { places })).status,
    401,
  );
});

Deno.test("a notice of the mail service needs its signature", async () => {
  const { calls, call } = recorder();
  const at = `${Math.floor(Date.now() / 1000)}`;
  const body = JSON.stringify({
    type: "email.bounced",
    data: { email_id: "p1", bounce: { type: "Permanent" } },
  });
  const good = btoa(String.fromCharCode(...await sign("resend", `e1.${at}.${body}`)));
  const headers = { "svix-id": "e1", "svix-timestamp": at, "svix-signature": `v1,xxx v1,${good}` };
  assertEquals(
    (await answer(post("mail/events", body + " ", headers), call, new NoSender(), settings)).status,
    401,
  );
  const old = { ...headers, "svix-timestamp": "1000" };
  assertEquals((await answer(post("mail/events", body, old), call, new NoSender(), settings)).status, 401);
  assertEquals(calls.length, 0);
  assertEquals(
    (await answer(post("mail/events", body, headers), call, new NoSender(), settings)).status,
    200,
  );
  assertEquals(calls, [
    ["mail_event", { event: "e1", provider: "p1", kind: "bounced" }],
    ["booking_mail_event", { provider: "p1", kind: "bounced" }],
  ]);
});

Deno.test("a reply is stored, and its copy goes to the person", async () => {
  const sent: Email[] = [];
  const sender: MailSender = { simulated: false, send: (e) => (sent.push(e), Promise.resolve("x")) };
  const { calls, call } = recorder({
    mail_receive: {
      kept: true,
      copy: { to: "ana@northlight.example", from_name: "Rosa", reply_to: "rosa@clinic.example" },
    },
  });
  const at = `${Math.floor(Date.now() / 1000)}`;
  const body = JSON.stringify({
    id: "i1",
    to: "r123@reply.example.com",
    from: "rosa@clinic.example",
    subject: "Re: Hi",
    text: "Yes",
  });
  const hex = [...await sign("inbound", `${at}.${body}`)].map((b) => b.toString(16).padStart(2, "0")).join(
    "",
  );
  const headers = { "x-mail-timestamp": at, "x-mail-signature": hex };
  assertEquals((await answer(post("mail/inbound", body), call, sender, settings)).status, 401);
  assertEquals((await answer(post("mail/inbound", body, headers), call, sender, settings)).status, 200);
  assertEquals(calls[0][1].reply_key, "r123");
  assertEquals(sent[0].replyTo, "rosa@clinic.example");
  assert(sent[0].text.startsWith("Yes"));
  const nobody = recorder();
  assertEquals(
    (await answer(post("mail/inbound", body, headers), nobody.call, sender, settings)).status,
    404,
  );
});

Deno.test("the stop link works from the page and from a mail app", async () => {
  const { calls, call } = recorder({ stop_link: { state: "stopped" } });
  await answer(post("mail/stop?key=k1", "List-Unsubscribe=One-Click"), call, new NoSender(), settings);
  await answer(post("mail/stop", '{"link":"k1","action":"look"}'), call, new NoSender(), settings);
  assertEquals(calls.map(([, a]) => a.action), ["stop", "look"]);
  assertEquals(
    (await answer(post("mail/stop", '{"link":"k1","action":"x"}'), call, new NoSender(), settings)).status,
    400,
  );
  assertEquals(
    (await answer(new Request("https://x.example/mail/stop?key=k1"), call, new NoSender(), settings)).status,
    405,
  );
});
