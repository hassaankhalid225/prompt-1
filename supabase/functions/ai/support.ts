import articles from "./articles.json" with { type: "json" };
import type { AiProvider } from "./provider.ts";
import { Masked } from "./rules/contact.ts";
import { steeringIn } from "./rules/steering.ts";
import { articlesText, asSuggestion, supportInstructions, supportSchema } from "./rules/support.ts";

export interface SupportDatabase {
  suggestStart(ticket: string): Promise<{ refused: string } | { topic: string; words: string }>;
  suggestDone(ticket: string, result: object, entry: object): Promise<void>;
}

const topics: Record<string, string> = {
  problem: "Something is not working",
  howto: "How to do something",
  plan: "Plan or payment",
  idea: "An idea",
};

/** Writes a suggestion for the staff. It has no tools and sends nothing. */
export async function suggest(
  db: SupportDatabase,
  provider: AiProvider | null,
  ticket: string,
  ms = 60_000,
): Promise<Record<string, unknown>> {
  if (!provider) return { refused: "not_available" };
  const started = await db.suggestStart(ticket);
  if ("refused" in started) return { refused: started.refused };
  const began = performance.now();
  const answer = await provider.ask({
    task: "support",
    instructions: supportInstructions,
    profile: articlesText(articles),
    content: JSON.stringify({
      topic: topics[started.topic] ?? started.topic,
      message: new Masked().hide(started.words),
    }),
    schema: supportSchema(articles),
    signal: AbortSignal.timeout(ms),
  });
  const result = {
    ...(answer.outcome === "ok" ? asSuggestion(answer.data, articles) : { why: "failed" }),
    ...(steeringIn(started.words).length > 0 ? { aimed: true } : {}),
  };
  await db.suggestDone(ticket, result, {
    model: answer.model,
    tokens_in: answer.tokensIn,
    cache_read: answer.cacheRead,
    cache_written: answer.cacheWritten,
    tokens_out: answer.tokensOut,
    cost_micros: answer.costMicros,
    outcome: answer.outcome,
    detail: answer.detail,
    duration_ms: Math.round(performance.now() - began),
  });
  return { done: true };
}
