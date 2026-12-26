import type { Answer } from "./provider.ts";
import type { Brief, Fact } from "./rules/facts.ts";
import type { Claim, Paragraph } from "./rules/claims.ts";
import type { Lead } from "./rules/drafting.ts";
import type { SupportDatabase } from "./support.ts";
import type { About, AssistantDatabase, Finished, Opened, Work } from "./assistant.ts";

/** What public.ai_start answers when the task may run. */
export interface Started {
  task: string;
  lead: Lead;
  lead_version: number;
  currency: string;
  facts: Fact[];
  samples: { id: string; body: string; default: boolean }[];
  draft: {
    paragraphs: Paragraph[];
    brief: Brief;
    decisions: Record<string, { state: string }>;
    instructions: string[];
  } | null;
}
export interface Refused {
  refused: string;
  most?: number;
  left?: number;
}

export interface SavedDraft {
  made: string;
  paragraphs: Paragraph[];
  openings?: Record<string, string>;
  claims: Claim[];
  checked_text: string | null;
  check_failed: string | null;
  instructions?: string[];
  cut?: boolean;
  lead_version: number;
  stopped: boolean;
}

/** The functions of supabase/migrations/20261229000006_ai_and_drafts.sql. */
export interface Database {
  start(
    task: string,
    lead: string,
    options: { brief?: Brief; sample: boolean; useDraft: boolean },
  ): Promise<Started | Refused>;
  log(
    task: string,
    entry: Omit<Answer, "data" | "partial"> & { step: string; attempt: number; ms: number },
  ): Promise<void>;
  fail(task: string, reason: string): Promise<void>;
  isStopping(task: string): Promise<boolean>;
  saveDraft(task: string, result: SavedDraft): Promise<void>;
  saveClaims(
    task: string,
    result: { text: string; claims: Claim[]; checked: { id: string; text: string }[] },
  ): Promise<void>;
  saveReading(task: string, result: { groups: unknown; flags: unknown }): Promise<unknown>;
}

export class NotSignedIn extends Error {}

/** Starts as the person, so that the database checks who they are. Everything after that as the server. */
export class RestDatabase implements Database, AssistantDatabase, SupportDatabase {
  constructor(
    private readonly url: string,
    private readonly keys: { publishable: string; secret: string },
    private readonly authorization: string,
    private readonly instructionsVersion: string,
  ) {}

  private async call(name: string, args: Record<string, unknown>, asPerson = false): Promise<unknown> {
    const key = asPerson ? this.keys.publishable : this.keys.secret;
    const response = await fetch(`${this.url}/rest/v1/rpc/${name}`, {
      method: "POST",
      headers: {
        apikey: key,
        // The new secret keys are no tokens; they go in "apikey" only.
        ...(asPerson
          ? { authorization: this.authorization }
          : key.startsWith("sb_")
          ? {}
          : { authorization: `Bearer ${key}` }),
        "content-type": "application/json",
      },
      body: JSON.stringify(args),
    });
    const text = await response.text();
    if (response.status === 401) throw new NotSignedIn();
    // The answer of the database can hold a text, so only its code goes into the message.
    if (!response.ok) {
      throw new Error(`${name}: ${response.status} ${/"code":\s*"(\w+)"/.exec(text)?.[1] ?? ""}`);
    }
    return text === "" ? null : JSON.parse(text);
  }

  async start(task: string, lead: string, options: { brief?: Brief; sample: boolean; useDraft: boolean }) {
    return await this.call("ai_start", {
      task,
      lead,
      brief: options.brief ?? null,
      sample: options.sample,
      use_draft: options.useDraft,
    }, true) as Started | Refused;
  }
  async log(task: string, e: Parameters<Database["log"]>[1]) {
    await this.call("ai_log_request", {
      task_id: task,
      entry: {
        task: e.step,
        model: e.model,
        tokens_in: e.tokensIn,
        cache_read: e.cacheRead,
        cache_written: e.cacheWritten,
        tokens_out: e.tokensOut,
        cost_micros: e.costMicros,
        outcome: e.outcome,
        detail: e.detail,
        try: e.attempt,
        duration_ms: Math.round(e.ms),
        instructions_version: this.instructionsVersion,
      },
    });
  }
  async fail(task: string, reason: string) {
    await this.call("ai_fail", { task_id: task, reason });
  }
  async isStopping(task: string) {
    return await this.call("ai_stopping", { task_id: task }) as boolean;
  }
  async saveDraft(task: string, result: SavedDraft) {
    await this.call("ai_save_draft", { task_id: task, result });
  }
  async saveClaims(task: string, result: Parameters<Database["saveClaims"]>[1]) {
    await this.call("ai_save_claims", { task_id: task, result });
  }
  async saveReading(task: string, result: { groups: unknown; flags: unknown }) {
    return await this.call("ai_save_reading", { task_id: task, result });
  }

  // Suggested answers of support: supabase/migrations/20270116000026_suggested_answers.sql.

  async suggestStart(ticket: string) {
    return await this.call("suggest_start", { ticket }, true) as { topic: string; words: string } | Refused;
  }
  async suggestDone(ticket: string, result: object, entry: object) {
    await this.call("suggest_done", { ticket, result, entry });
  }

  // The assistant: supabase/migrations/20270108000017_assistant.sql.

  async open(ask: { workspace: string; chat: string; message: string; words: string; about: About | null }) {
    return await this.call("assistant_start", ask, true) as Opened | Refused;
  }
  async resume(task: string) {
    return await this.call("assistant_resume", { task_id: task }, true) as Work | null;
  }
  async keep(task: string, work: Work) {
    await this.call("assistant_keep", { task_id: task, work });
  }
  async closedLeads(task: string, leads: string[]) {
    return await this.call("assistant_closed_leads", { task_id: task, leads }) as string[];
  }
  async target(kind: string, id: string) {
    return await this.call("assistant_target", { kind, id }, true) as Record<string, unknown> | null;
  }
  async finish(task: string, result: Finished) {
    await this.call("assistant_finish", { task_id: task, result });
  }
  async giveUp(task: string, reason: string) {
    await this.call("assistant_fail", { task_id: task, reason });
  }
}
