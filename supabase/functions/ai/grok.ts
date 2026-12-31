import type { AiProvider, Answer, Call, Outcome, Question, Reply, Talk } from "./provider.ts";

/**
 * Grok by xAI, for test servers without a key for Claude. Written from docs.x.ai on 2026-12-30.
 * It speaks "chat completions": nothing is kept there between two requests.
 */
const address = "https://api.x.ai/v1/chat/completions";

/** US dollars for a million tokens: in, read from the cache, out. Only used when an answer names no cost. */
const prices: Record<string, [number, number, number]> = {
  "grok-4.7": [2, 0.5, 6],
  "grok-4.3": [1.25, 0.2, 2.5],
};

export interface GrokSettings {
  key: string;
  strongModel: string;
  smallModel: string;
}

interface Block {
  type: string;
  text?: string;
  id?: string;
  name?: string;
  input?: unknown;
  tool_use_id?: string;
  content?: string;
}
interface Usage {
  prompt_tokens?: number;
  completion_tokens?: number;
  total_tokens?: number;
  prompt_tokens_details?: { cached_tokens?: number } | null;
  cost_in_usd_ticks?: number;
}
interface Part {
  usage?: Usage | null;
  choices?: {
    finish_reason?: string | null;
    delta?: {
      content?: string | null;
      refusal?: string | null;
      tool_calls?: { index?: number; id?: string; function?: { name?: string; arguments?: string } }[];
    };
  }[];
}
interface Ended extends Omit<Answer, "data" | "partial"> {
  text: string;
  calls: { id: string; name: string; words: string }[];
}

/** The assistant keeps a conversation in blocks. Here it becomes the messages that Grok reads. */
export function messagesOf(messages: unknown[]): Record<string, unknown>[] {
  return (messages as { role: string; content: string | Block[] }[]).flatMap(({ role, content }) => {
    if (typeof content === "string") return [{ role, content }];
    const text = content.filter((b) => b.type === "text").map((b) => b.text).join("\n\n");
    if (role === "assistant") {
      const calls = content.filter((b) => b.type === "tool_use").map((b) => ({
        id: b.id,
        type: "function",
        function: { name: b.name, arguments: JSON.stringify(b.input ?? {}) },
      }));
      return [{ role, content: text, ...(calls.length ? { tool_calls: calls } : {}) }];
    }
    return [
      ...content.filter((b) => b.type === "tool_result").map((b) => ({
        role: "tool",
        tool_call_id: b.tool_use_id,
        content: b.content,
      })),
      ...(text ? [{ role, content: text }] : []),
    ];
  });
}

/** Only the kind of error is kept: the words may repeat what was asked. Grok says 400 to a wrong key too. */
function kindOf(words: string): string {
  if (/api key/i.test(words)) return "key";
  if (/credit|spending limit|billing/i.test(words)) return "credit";
  if (/model/i.test(words)) return "model";
  if (/schema|response_format|tool|function/i.test(words)) return "shape";
  if (/reasoning|max_completion_tokens|stream_options/i.test(words)) return "option";
  return "";
}

export class GrokProvider implements AiProvider {
  constructor(private readonly settings: GrokSettings, private readonly fetcher: typeof fetch = fetch) {}

  async ask(question: Question): Promise<Answer> {
    const small = question.task === "read" || question.task === "check";
    const { text, calls: _, ...end } = await this.send(
      small ? this.settings.smallModel : this.settings.strongModel,
      {
        max_completion_tokens: 12000,
        response_format: {
          type: "json_schema",
          json_schema: { name: "answer", strict: true, schema: question.schema },
        },
        messages: [
          { role: "system", content: [question.instructions, question.profile].filter(Boolean).join("\n\n") },
          { role: "user", content: question.content },
        ],
      },
      question,
    );
    if (end.outcome !== "ok") return { ...end, partial: text };
    try {
      return { ...end, partial: text, data: JSON.parse(text) };
    } catch {
      return { ...end, partial: text, outcome: "shape", detail: "not_json" };
    }
  }

  async converse(talk: Talk): Promise<Reply> {
    const { calls: asked, ...end } = await this.send(this.settings.strongModel, {
      max_completion_tokens: 8000,
      ...(talk.tools.length
        ? {
          tools: talk.tools.map((tool) => ({
            type: "function",
            function: { name: tool.name, description: tool.description, parameters: tool.input_schema },
          })),
        }
        : {}),
      messages: [
        { role: "system", content: [talk.instructions, talk.profile].filter(Boolean).join("\n\n") },
        ...messagesOf(talk.messages),
      ],
    }, talk);
    // Calls of an answer that ended in any other way may be cut short, so none of them is run.
    if (end.outcome !== "ok") return { ...end, calls: [] };
    const calls: Call[] = [];
    for (const { id, name, words } of asked) {
      try {
        calls.push({ id, name, input: JSON.parse(words || "{}") });
      } catch {
        return { ...end, calls: [], outcome: "shape", detail: "not_json" };
      }
    }
    return {
      ...end,
      calls,
      content: [
        ...(end.text ? [{ type: "text", text: end.text }] : []),
        ...calls.map((call) => ({ type: "tool_use", ...call })),
      ],
    };
  }

  private async send(
    model: string,
    body: Record<string, unknown>,
    { signal, onText }: { signal: AbortSignal; onText?: (soFar: string) => void },
  ): Promise<Ended> {
    let text = "";
    let finish: string | null = null;
    let refused = false;
    let usage: Usage | null = null;
    let answered = false;
    const calls: Ended["calls"] = [];
    const asked = JSON.stringify(body);
    const ended = (outcome: Outcome, detail?: string): Ended => {
      // Without a count from the provider, what ran until the end came is guessed on the high side.
      const guess = !usage && (answered || signal.aborted);
      const all = usage?.prompt_tokens ?? (guess ? Math.ceil(asked.length / 3) : 0);
      const read = usage?.prompt_tokens_details?.cached_tokens ?? 0;
      // The thinking is in the total, but not always in completion_tokens.
      const out = usage
        ? Math.max(usage.completion_tokens ?? 0, (usage.total_tokens ?? 0) - all)
        : guess
        ? Math.ceil(text.length / 3)
        : 0;
      const [a, b, c] = prices[model] ?? prices["grok-4.7"];
      const ticks = usage?.cost_in_usd_ticks;
      return {
        outcome,
        detail,
        text,
        calls,
        model,
        tokensIn: Math.max(0, all - read),
        cacheRead: read,
        cacheWritten: 0,
        tokensOut: out,
        // A dollar has 10^10 ticks.
        costMicros: Math.ceil(ticks ? ticks / 1e4 : (all - read) * a + read * b + out * c),
      };
    };
    const take = (line: string) => {
      if (!line.startsWith("data:")) return;
      const words = line.slice(5).trim();
      if (!words || words === "[DONE]") return;
      const part = JSON.parse(words) as Part;
      usage = part.usage ?? usage;
      const choice = part.choices?.[0];
      finish = choice?.finish_reason ?? finish;
      if (choice?.delta?.refusal) refused = true;
      for (const call of choice?.delta?.tool_calls ?? []) {
        const at = call.index ?? calls.length;
        calls[at] ??= { id: "", name: "", words: "" };
        calls[at].id ||= call.id ?? "";
        calls[at].name ||= call.function?.name ?? "";
        calls[at].words += call.function?.arguments ?? "";
      }
      if (choice?.delta?.content) {
        text += choice.delta.content;
        onText?.(text);
      }
    };
    try {
      const answer = await this.fetcher(address, {
        method: "POST",
        headers: { authorization: `Bearer ${this.settings.key}`, "content-type": "application/json" },
        body: JSON.stringify({
          model,
          stream: true,
          stream_options: { include_usage: true },
          reasoning_effort: "low",
          ...body,
        }),
        signal,
      });
      if (!answer.ok || !answer.body) {
        return ended(
          "provider_error",
          `${answer.status} ${kindOf(await answer.text().catch(() => ""))}`.trim(),
        );
      }
      answered = true;
      let rest = "";
      for await (const piece of answer.body.pipeThrough(new TextDecoderStream())) {
        const lines = (rest + piece).split("\n");
        rest = lines.pop()!;
        lines.forEach(take);
      }
      take(rest);
    } catch (error) {
      if (signal.aborted) return ended(signal.reason === "stopped" ? "stopped" : "timed_out");
      return ended("provider_error", error instanceof Error ? error.name : "unknown");
    }
    if (refused || finish === "content_filter") return ended("refused");
    if (finish === "stop" || finish === "end_turn" || finish === "tool_calls") return ended("ok");
    return ended("shape", finish ?? undefined);
  }
}
