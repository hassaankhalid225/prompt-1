import Anthropic from "@anthropic-ai/sdk";
import type { AiProvider, Answer, Call, Outcome, Question, Reply, Talk, Task } from "./provider.ts";

/** US dollars for a million tokens: in, read from the cache, written to it, out. Checked 2026-12-25. */
const prices: Record<string, [number, number, number, number]> = {
  "claude-opus-5-6": [4, 0.2, 5, 20],
  "claude-opus-5-5": [4, 0.2, 5, 20],
  "claude-opus-5": [5, 0.5, 6.25, 25],
  "claude-opus-4-8": [5, 0.5, 6.25, 25],
  "claude-haiku-5-5": [0.1, 0.01, 0.125, 0.5],
};

export function costMicros(
  model: string,
  tokensIn: number,
  read: number,
  written: number,
  out: number,
): number {
  // A model that is not in the list is counted at the highest price, so a budget is never passed unseen.
  const [a, b, c, d] = prices[model] ?? prices["claude-opus-5"];
  return Math.ceil(tokensIn * a + read * b + written * c + out * d);
}

export interface ClaudeSettings {
  key: string;
  strongModel: string;
  /** Used when the provider no longer knows the strong model. */
  strongFallback: string;
  smallModel: string;
  effort: { strong: "low" | "medium" | "high"; small: "low" | "medium" | "high" };
}

const strongTasks: Task[] = ["draft", "change", "assist_draft", "support"];
const mostTokens: Record<Task, number> = {
  read: 8000,
  draft: 12000,
  change: 12000,
  check: 8000,
  assist_draft: 8000,
  support: 8000,
};
const mostForStep = 8000;

type Usage = {
  input_tokens: number;
  output_tokens: number;
  cache_read_input_tokens?: number | null;
  cache_creation_input_tokens?: number | null;
};
function spentOn(model: string, usage: Usage) {
  const read = usage.cache_read_input_tokens ?? 0;
  const written = usage.cache_creation_input_tokens ?? 0;
  return {
    model,
    tokensIn: usage.input_tokens,
    cacheRead: read,
    cacheWritten: written,
    tokensOut: usage.output_tokens,
    costMicros: costMicros(model, usage.input_tokens, read, written, usage.output_tokens),
  };
}

/**
 * What a request that ended early has cost: what the provider said so far, and for the words that had
 * arrived a guess on the high side. Without any word from it, the question alone is counted.
 */
function spentSoFar(model: string, begun: Usage | null, asked: number, soFar: string, signal: AbortSignal) {
  if (!begun && !signal.aborted) return {};
  return spentOn(model, {
    ...(begun ?? { input_tokens: Math.ceil(asked / 3) }),
    output_tokens: Math.max(begun?.output_tokens ?? 0, Math.ceil(soFar.length / 3)),
  });
}

/** Why a request ended with an error. */
function troubleOf(error: unknown, signal: AbortSignal): { outcome: Outcome; detail?: string } {
  if (signal.aborted) return { outcome: signal.reason === "stopped" ? "stopped" : "timed_out" };
  if (error instanceof Anthropic.APIError) {
    return { outcome: "provider_error", detail: `${error.status ?? "connection"}` };
  }
  return { outcome: "provider_error", detail: error instanceof Error ? error.name : "unknown" };
}

export class ClaudeProvider implements AiProvider {
  constructor(private readonly settings: ClaudeSettings, fetcher?: typeof fetch) {
    // The function has its own rule for trying again.
    this.client = new Anthropic({ apiKey: settings.key, maxRetries: 0, fetch: fetcher });
  }

  private readonly client: Anthropic;

  async ask(question: Question): Promise<Answer> {
    const strong = strongTasks.includes(question.task);
    const answer = await this.send(
      question,
      strong ? this.settings.strongModel : this.settings.smallModel,
      strong,
    );
    return answer === "unknown_model"
      ? await this.send(question, this.settings.strongFallback, strong) as Answer
      : answer;
  }

  private async send(question: Question, model: string, strong: boolean): Promise<Answer | "unknown_model"> {
    let soFar = "";
    let begun: Usage | null = null;
    const ended = (outcome: Outcome, more: Partial<Answer> = {}): Answer => ({
      outcome,
      partial: soFar,
      model,
      tokensIn: 0,
      cacheRead: 0,
      cacheWritten: 0,
      tokensOut: 0,
      costMicros: 0,
      ...more,
    });
    try {
      const stream = this.client.beta.messages.stream({
        model,
        max_tokens: mostTokens[question.task],
        thinking: { type: "adaptive" },
        output_config: {
          effort: strong ? this.settings.effort.strong : this.settings.effort.small,
          format: { type: "json_schema", schema: question.schema },
        },
        // A request declined by mistake can be answered by another Claude model. The small model has no such thing.
        ...(strong ? { betas: ["server-side-fallback-2026-07-01"], fallbacks: "default" as const } : {}),
        system: [
          { type: "text", text: question.instructions, cache_control: { type: "ephemeral" } },
          ...(question.profile
            ? [{
              type: "text" as const,
              text: question.profile,
              cache_control: { type: "ephemeral" as const },
            }]
            : []),
        ],
        messages: [{ role: "user", content: question.content }],
      }, { signal: question.signal });
      for await (const event of stream) {
        if (event.type === "message_start") begun = event.message.usage;
        if (event.type === "message_delta" && begun) {
          begun = { ...begun, output_tokens: event.usage.output_tokens };
        }
        if (event.type === "content_block_start" && event.content_block.type === "text") soFar = "";
        if (event.type === "content_block_delta" && event.delta.type === "text_delta") {
          soFar += event.delta.text;
          question.onText?.(soFar);
        }
      }
      const message = await stream.finalMessage();
      const spent = spentOn(message.model, message.usage);
      if (message.stop_reason === "refusal") {
        const details = message.stop_details;
        return ended("refused", {
          ...spent,
          detail: details && "category" in details ? details.category ?? undefined : undefined,
        });
      }
      // Cut off, or not in the shape that was asked for: the whole answer is thrown away.
      if (message.stop_reason !== "end_turn") {
        return ended("shape", { ...spent, detail: message.stop_reason ?? undefined });
      }
      const text = message.content.filter((block) => block.type === "text").at(-1)?.text ?? "";
      try {
        return ended("ok", { ...spent, data: JSON.parse(text) });
      } catch {
        return ended("shape", { ...spent, detail: "not_json" });
      }
    } catch (error) {
      if (error instanceof Anthropic.NotFoundError && strong && model !== this.settings.strongFallback) {
        return "unknown_model";
      }
      const { outcome, detail } = troubleOf(error, question.signal);
      const asked = question.instructions.length + (question.profile?.length ?? 0) + question.content.length;
      return ended(outcome, { ...spentSoFar(model, begun, asked, soFar, question.signal), detail });
    }
  }

  async converse(talk: Talk): Promise<Reply> {
    const reply = await this.step(talk, this.settings.strongModel);
    return reply === "unknown_model" ? await this.step(talk, this.settings.strongFallback) as Reply : reply;
  }

  private async step(talk: Talk, model: string): Promise<Reply | "unknown_model"> {
    let soFar = "";
    let begun: Usage | null = null;
    const ended = (outcome: Outcome, more: Partial<Reply> = {}): Reply => ({
      outcome,
      text: soFar,
      calls: [],
      model,
      tokensIn: 0,
      cacheRead: 0,
      cacheWritten: 0,
      tokensOut: 0,
      costMicros: 0,
      ...more,
    });
    try {
      const stream = this.client.beta.messages.stream({
        model,
        max_tokens: mostForStep,
        thinking: { type: "adaptive" },
        // Looking things up and saying what was found needs little thinking.
        output_config: { effort: "low" },
        betas: ["server-side-fallback-2026-07-01"],
        fallbacks: "default",
        // The steps of one answer repeat everything before them.
        cache_control: { type: "ephemeral" },
        tools: talk.tools,
        system: [
          { type: "text", text: talk.instructions, cache_control: { type: "ephemeral" } },
          { type: "text", text: talk.profile, cache_control: { type: "ephemeral" } },
        ],
        messages: talk.messages as Anthropic.Beta.Messages.BetaMessageParam[],
      }, { signal: talk.signal });
      for await (const event of stream) {
        if (event.type === "message_start") begun = event.message.usage;
        if (event.type === "message_delta" && begun) {
          begun = { ...begun, output_tokens: event.usage.output_tokens };
        }
        if (event.type === "content_block_start" && event.content_block.type === "text" && soFar) {
          soFar += "\n\n";
        }
        if (event.type === "content_block_delta" && event.delta.type === "text_delta") {
          soFar += event.delta.text;
          talk.onText?.(soFar);
        }
      }
      const message = await stream.finalMessage();
      const spent = spentOn(message.model, message.usage);
      if (message.stop_reason === "refusal") {
        const details = message.stop_details;
        return ended("refused", {
          ...spent,
          detail: details && "category" in details ? details.category ?? undefined : undefined,
        });
      }
      // Calls of an answer that ended in any other way may be cut short, so none of them is run.
      if (message.stop_reason !== "end_turn" && message.stop_reason !== "tool_use") {
        return ended("shape", { ...spent, detail: message.stop_reason ?? undefined });
      }
      const calls: Call[] = [];
      if (message.stop_reason === "tool_use") {
        for (const block of message.content) {
          if (block.type === "tool_use") {
            calls.push({ id: block.id, name: block.name, input: (block.input ?? {}) as Call["input"] });
          }
        }
      }
      return ended("ok", { ...spent, content: message.content, calls });
    } catch (error) {
      if (error instanceof Anthropic.NotFoundError && model !== this.settings.strongFallback) {
        return "unknown_model";
      }
      const { outcome, detail } = troubleOf(error, talk.signal);
      const asked = talk.instructions.length + talk.profile.length + JSON.stringify(talk.messages).length;
      return ended(outcome, { ...spentSoFar(model, begun, asked, soFar, talk.signal), detail });
    }
  }
}
