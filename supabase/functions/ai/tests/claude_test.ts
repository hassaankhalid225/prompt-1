import { assert, assertEquals } from "@std/assert";
import { ClaudeProvider } from "../claude.ts";

const events = [
  {
    type: "message_start",
    message: {
      id: "m",
      type: "message",
      role: "assistant",
      model: "claude-opus-5-6",
      content: [],
      stop_reason: null,
      stop_sequence: null,
      usage: { input_tokens: 1000, output_tokens: 1, cache_read_input_tokens: 500 },
    },
  },
  { type: "content_block_start", index: 0, content_block: { type: "text", text: "" } },
  { type: "content_block_delta", index: 0, delta: { type: "text_delta", text: "x".repeat(300) } },
];

/** Answers with these events and then with nothing more until the request is stopped. */
const slow = (sent: object[]): typeof fetch => (_, init) =>
  Promise.resolve(
    new Response(
      new ReadableStream({
        start(out) {
          for (const event of sent) {
            const { type } = event as { type: string };
            out.enqueue(new TextEncoder().encode(`event: ${type}\ndata: ${JSON.stringify(event)}\n\n`));
          }
          init?.signal?.addEventListener("abort", () => out.error(new DOMException("stopped", "AbortError")));
        },
      }),
      { headers: { "content-type": "text/event-stream" } },
    ),
  );
const provider = (fetcher: typeof fetch) =>
  new ClaudeProvider({
    key: "k",
    strongModel: "claude-opus-5-6",
    strongFallback: "claude-opus-5-5",
    smallModel: "claude-haiku-5-5",
    effort: { strong: "low", small: "low" },
  }, fetcher);

Deno.test("a request that is stopped is paid for all the same", async () => {
  const stop = new AbortController();
  const answer = await provider(slow(events)).ask({
    task: "draft",
    instructions: "i",
    content: "c",
    schema: {},
    signal: stop.signal,
    onText: () => stop.abort("stopped"),
  });
  assertEquals([answer.outcome, answer.tokensIn, answer.cacheRead, answer.tokensOut], [
    "stopped",
    1000,
    500,
    100,
  ]);
  assertEquals(answer.costMicros, 1000 * 4 + 500 * 0.2 + 100 * 20);

  const early = new AbortController();
  setTimeout(() => early.abort("stopped"), 20);
  const step = await provider(slow([])).converse({
    instructions: "i".repeat(3000),
    profile: "",
    tools: [],
    messages: [],
    signal: early.signal,
  });
  assertEquals(step.outcome, "stopped");
  assert(step.tokensIn >= 1000 && step.costMicros >= 4000);
});

Deno.test("a request that the provider turned down costs nothing", async () => {
  const answer = await provider(() => Promise.resolve(Response.json({ type: "error" }, { status: 529 }))).ask(
    {
      task: "read",
      instructions: "i",
      content: "c",
      schema: {},
      signal: new AbortController().signal,
    },
  );
  assertEquals([answer.outcome, answer.costMicros], ["provider_error", 0]);
});
