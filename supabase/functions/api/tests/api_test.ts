import { assertEquals, assertMatch } from "@std/assert";
import { isPublic, type Net, poster, signed } from "../send.ts";
import { answer, type Call, sendDue } from "../service.ts";

const ask = (path: string, more: RequestInit = {}) =>
  new Request(`http://edge/api/${path}`, { headers: { authorization: "Bearer tap_live_x" }, ...more });

Deno.test("a request goes to the database as it is", async () => {
  let asked: Record<string, unknown> = {};
  const call: Call = (_, args) => {
    asked = args;
    return Promise.resolve({ code: 200, body: { data: [] } });
  };
  const post = () => Promise.resolve({ code: 200 });
  const reply = await answer(ask("v1/leads?limit=2"), call, { post });
  assertEquals(reply.status, 200);
  assertEquals(reply.headers.get("access-control-allow-origin"), null);
  assertEquals(asked, {
    token: "tap_live_x",
    method: "GET",
    path: ["leads"],
    query: { limit: "2" },
    body: null,
    idempotency: null,
  });
});

Deno.test("what is not JSON or is too large is refused, and a limit names its time", async () => {
  const post = () => Promise.resolve({ code: 200 });
  const call: Call = () =>
    Promise.resolve({ code: 429, body: { error: "rate_limited", retry_after_seconds: 12 } });
  const send = (body: string) => answer(ask("v1/leads", { method: "POST", body }), call, { post });
  assertEquals((await send("{")).status, 400);
  assertEquals((await send(`"${"x".repeat(270_000)}"`)).status, 413);
  assertEquals((await send("{}")).headers.get("retry-after"), "12");
  assertEquals((await answer(ask("leads"), call, { post })).status, 404);
  assertEquals(
    (await answer(ask("work", { method: "POST" }), call, { post, workerSecret: "s" })).status,
    401,
  );
});

Deno.test("only addresses of the public internet are called", () => {
  for (const ip of ["93.184.216.34", "2606:2800:220:1:248:1893:25c8:1946", "172.32.0.1", "100.128.0.1"]) {
    assertEquals(isPublic(ip), true, ip);
  }
  for (
    const ip of [
      "127.0.0.1",
      "10.1.2.3",
      "172.16.0.1",
      "192.168.1.1",
      "169.254.169.254",
      "100.64.0.1",
      "0.0.0.0",
      "224.0.0.1",
      "::1",
      "::",
      "fe80::1",
      "fd00::1",
      "::ffff:127.0.0.1",
      "::ffff:7f00:1",
      "64:ff9b::a00:1",
      "2002:7f00:1::",
      "2001:db8::1",
      "2001::1",
      "words",
      "1.2.3",
    ]
  ) assertEquals(isPublic(ip), false, ip);
});

/** A connection that answers with [reply]. */
function fake(reply: string, ips: string[] = ["93.184.216.34"]) {
  const seen = { sent: "", opened: [] as string[], closed: false };
  let left: Uint8Array | null = new TextEncoder().encode(reply);
  const conn = {
    write: (bytes: Uint8Array) => {
      seen.sent += new TextDecoder().decode(bytes);
      return Promise.resolve(bytes.length);
    },
    read: (into: Uint8Array) => {
      if (!left) return Promise.resolve(null);
      into.set(left);
      const n = left.length;
      left = null;
      return Promise.resolve(n);
    },
    close: () => seen.closed = true,
  } as unknown as Deno.Conn;
  const net: Net = {
    resolve: (_, kind) => Promise.resolve(ips.filter((ip) => ip.includes(":") === (kind === "AAAA"))),
    open: (ip) => {
      seen.opened.push(ip);
      return Promise.resolve(conn);
    },
  };
  return { net, seen };
}

Deno.test("the connection goes to the address that was checked", async () => {
  const { net, seen } = fake("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok");
  const result = await poster(net)("https://hooks.example.com/a?b=1", '{"a":"é"}', { "x-one": "1" });
  assertEquals(result, { code: 200, reply: "ok" });
  assertEquals(seen.opened, ["93.184.216.34"]);
  assertEquals(seen.closed, true);
  assertMatch(
    seen.sent,
    /^POST \/a\?b=1 HTTP\/1\.1\r\nhost: hooks\.example\.com\r\nx-one: 1\r\ncontent-length: 10\r\n/,
  );
});

Deno.test("one private address among several is enough to refuse", async () => {
  const { net, seen } = fake("", ["93.184.216.34", "10.0.0.5"]);
  assertEquals(await poster(net)("https://hooks.example.com/", "{}", {}), { problem: "private" });
  assertEquals(await poster(net)("https://[::1]/", "{}", {}), { problem: "private" });
  assertEquals(await poster(net)("https://169.254.169.254/latest", "{}", {}), { problem: "private" });
  // A number is an address too, however it is written.
  assertEquals(await poster(net)("https://2130706433/", "{}", {}), { problem: "private" });
  assertEquals(await poster(net)("https://hooks.example.com:8443/", "{}", {}), { problem: "address" });
  assertEquals(await poster(net)("http://hooks.example.com/", "{}", {}), { problem: "address" });
  assertEquals(seen.opened, []);
});

Deno.test("a redirect is not followed, chunks are joined, silence ends", async () => {
  const moved = fake("HTTP/1.1 302 Found\r\nLocation: http://127.0.0.1/\r\nContent-Length: 0\r\n\r\n");
  assertEquals(await poster(moved.net)("https://a.example.com/", "{}", {}), { code: 302, reply: "" });
  assertEquals(moved.seen.opened.length, 1);
  const parts = fake("HTTP/1.1 500 No\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n2\r\nde\r\n0\r\n\r\n");
  assertEquals((await poster(parts.net)("https://a.example.com/", "{}", {})).reply?.trim(), "abcde");
  const quiet: Net = { resolve: () => Promise.resolve(["93.184.216.34"]), open: () => new Promise(() => {}) };
  assertEquals(await poster(quiet, { limit: 20 })("https://a.example.com/", "{}", {}), {
    problem: "timeout",
  });
  const odd = fake("hello");
  assertEquals(await poster(odd.net)("https://a.example.com/", "{}", {}), { problem: "answer" });
});

Deno.test("an event is signed with each valid secret and its result is noted", async () => {
  // printf '1799064000.{}' | openssl dgst -sha256 -hmac one
  const marks = (await signed(["one", "two"], "{}", 1799064000)).split(",");
  assertEquals(marks.length, 3);
  assertEquals(marks[1], "v1=be8fa251278609ff7a7274b26bb116f749e730e49800a02af1314a325bcd0a63");
  const noted: Record<string, unknown>[] = [];
  let given = false;
  const call: Call = (name, args) => {
    if (name === "hook_sent") noted.push(args);
    if (name !== "hook_work" || given) return Promise.resolve(name === "hook_work" ? [] : null);
    given = true;
    return Promise.resolve([{
      id: "d1",
      address: "https://a.example.com/",
      body: { event: "lead.created" },
      secrets: ["one"],
    }]);
  };
  let headers: Record<string, string> = {};
  const sent = await sendDue(call, (_, __, all) => {
    headers = all;
    return Promise.resolve({ code: 204, reply: "" });
  }, () => 1799064000_000);
  assertEquals(sent, 1);
  assertEquals(headers["tapish-event"], "lead.created");
  assertMatch(headers["tapish-signature"], /^t=1799064000,v1=[0-9a-f]{64}$/);
  assertEquals(noted, [{ delivery: "d1", code: 204, ms: 0, reply: "", problem: null }]);
});
