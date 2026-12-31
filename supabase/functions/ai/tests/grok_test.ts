import { assert, assertEquals } from "@std/assert";
import { GrokProvider, messagesOf } from "../grok.ts";

let asked: Record<string, unknown> = {};
const says = (...parts: unknown[]): typeof fetch => (_, init) => {
  asked = JSON.parse(String(init?.body));
  const all = parts.map((p) => `data: ${JSON.stringify(p)}\n\n`).join("") + "data: [DONE]\n\n";
  // Cut in the middle of lines, as a network does.
  const bytes = new TextEncoder().encode(all);
  return Promise.resolve(
    new Response(
      new ReadableStream({
        start(out) {
          for (let i = 0; i < bytes.length; i += 7) out.enqueue(bytes.slice(i, i + 7));
          out.close();
        },
      }),
    ),
  );
};
const grok = (fetcher: typeof fetch) =>
  new GrokProvider({ key: "k", strongModel: "grok-4.7", smallModel: "grok-4.3" }, fetcher);
const word = (content: string) => ({ choices: [{ delta: { content } }] });
const end = (finish_reason: string) => ({ choices: [{ delta: {}, finish_reason }] });
const usage = {
  choices: [],
  usage: {
    prompt_tokens: 1000,
    completion_tokens: 100,
    total_tokens: 1300,
    prompt_tokens_details: { cached_tokens: 400 },
  },
};
const question = (more = {}) => ({
  task: "draft" as const,
  instructions: "i",
  profile: "p",
  content: "c",
  schema: { type: "object" },
  signal: new AbortController().signal,
  ...more,
});

Deno.test("an answer in the shape that was asked for, and what it cost", async () => {
  const seen: string[] = [];
  const answer = await grok(says(word('{"a":'), word('"é"}'), end("stop"), usage))
    .ask(question({ onText: (t: string) => seen.push(t) }));
  assertEquals([answer.outcome, answer.data, seen], ["ok", { a: "é" }, ['{"a":', '{"a":"é"}']]);
  assertEquals([answer.tokensIn, answer.cacheRead, answer.tokensOut], [600, 400, 300]);
  assertEquals(answer.costMicros, 600 * 2 + 400 * 0.5 + 300 * 6);
  assertEquals((asked.response_format as { json_schema: unknown }).json_schema, {
    name: "answer",
    strict: true,
    schema: { type: "object" },
  });
  const told = { choices: [], usage: { ...usage.usage, cost_in_usd_ticks: 25_000_000 } };
  assertEquals((await grok(says(word("{}"), end("stop"), told)).ask(question())).costMicros, 2500);
  await grok(says(word("{}"), end("stop"))).ask(question({ task: "read" }));
  assertEquals(asked.model, "grok-4.3");
});

Deno.test("an answer that is cut, declined, wrong or stopped is not used", async () => {
  assertEquals((await grok(says(word("{"), end("length"))).ask(question())).outcome, "shape");
  assertEquals((await grok(says(word("no"), end("stop"))).ask(question())).detail, "not_json");
  assertEquals((await grok(says(end("content_filter"))).ask(question())).outcome, "refused");
  const down = await grok(() => Promise.resolve(new Response("secret", { status: 429 }))).ask(question());
  assertEquals([down.outcome, down.detail, down.costMicros], ["provider_error", "429", 0]);
  const wrong = await grok(() =>
    Promise.resolve(Response.json({ error: "Incorrect API key provided." }, { status: 400 }))
  ).ask(question());
  assertEquals(wrong.detail, "400 key");
  const stop = new AbortController();
  stop.abort("stopped");
  const stopped = await grok(() => Promise.reject(new DOMException("x", "AbortError")))
    .ask(question({ signal: stop.signal }));
  assert(stopped.outcome === "stopped" && stopped.costMicros > 0);
});

Deno.test("a conversation with tools goes there and back", async () => {
  const call = (index: number, more: object) => ({
    choices: [{ delta: { tool_calls: [{ index, ...more }] } }],
  });
  const reply = await grok(says(
    word("Looking"),
    call(0, { id: "1", function: { name: "find", arguments: '{"q":' } }),
    call(0, { function: { arguments: '"x"}' } }),
    call(1, { id: "2", function: { name: "count", arguments: "" } }),
    end("tool_calls"),
  )).converse({
    instructions: "i",
    profile: "p",
    tools: [{ name: "find", description: "d", input_schema: { type: "object" } }],
    messages: [{ role: "user", content: "hi" }],
    signal: new AbortController().signal,
  });
  assertEquals(reply.calls, [{ id: "1", name: "find", input: { q: "x" } }, {
    id: "2",
    name: "count",
    input: {},
  }]);
  const next = messagesOf([
    { role: "assistant", content: reply.content },
    { role: "user", content: [{ type: "tool_result", tool_use_id: "1", content: "one" }] },
  ]);
  assertEquals(next, [
    {
      role: "assistant",
      content: "Looking",
      tool_calls: [
        { id: "1", type: "function", function: { name: "find", arguments: '{"q":"x"}' } },
        { id: "2", type: "function", function: { name: "count", arguments: "{}" } },
      ],
    },
    { role: "tool", tool_call_id: "1", content: "one" },
  ]);
  const cut = await grok(
    says(call(0, { id: "1", function: { name: "find", arguments: '{"q' } }), end("tool_calls")),
  )
    .converse({
      instructions: "",
      profile: "",
      tools: [],
      messages: [],
      signal: new AbortController().signal,
    });
  assertEquals([cut.outcome, cut.calls], ["shape", []]);
});
