/** One answer of the assistant. The app looks records up, this side talks to the AI and checks everything. */
import type { AiProvider, Answer, Call, Question, Reply } from "./provider.ts";
import { Masked } from "./rules/contact.ts";
import { type Fact, factNames, factText } from "./rules/facts.ts";
import {
  asAutomation,
  assistantInstructions,
  changes,
  emailInstructions,
  emailSchema,
  lookups,
  openStages,
  ruleTool,
} from "./rules/tools.ts";

export interface About {
  kind: string;
  id: string;
  title: string;
}

export interface Opened {
  task: string;
  role: string;
  plan: string;
  zone: string;
  currency: string;
  facts: Fact[];
  history: { role: "person" | "assistant"; body: string }[];
}

export interface Card {
  id: string;
  kind: string;
  about: About | null;
  fields: Record<string, unknown>;
  before?: Record<string, unknown>;
  read_from?: string;
  links_removed?: number;
}

export interface Finished {
  message: string;
  body: string;
  used: About[];
  stopped: boolean;
  cards: Card[];
}

export interface AssistantDatabase {
  open(
    ask: { workspace: string; chat: string; message: string; words: string; about: About | null },
  ): Promise<Opened | { refused: string; most?: number }>;
  resume(task: string): Promise<Work | null>;
  keep(task: string, work: Work): Promise<void>;
  closedLeads(task: string, leads: string[]): Promise<string[]>;
  target(kind: string, id: string): Promise<Record<string, unknown> | null>;
  log(
    task: string,
    entry: Omit<Answer, "data" | "partial"> & { step: string; attempt: number; ms: number },
  ): Promise<void>;
  isStopping(task: string): Promise<boolean>;
  finish(task: string, result: Finished): Promise<void>;
  giveUp(task: string, reason: string): Promise<void>;
}

/** What is kept between two requests of the app. */
export interface Work {
  opened: Omit<Opened, "history">;
  message: string;
  /** What the person typed, for the rules that depend on it. */
  words: string;
  messages: unknown[];
  refs: Record<string, About>;
  /** Refs that were there before text from outside was read. */
  early: string[];
  about: string | null;
  read: string[];
  cards: Card[];
  lookups: number;
  masked: [string, string][];
  began: number;
  pending: { calls: Call[]; done: Result[] } | null;
}

interface Result {
  type: "tool_result";
  tool_use_id: string;
  content: string;
  is_error?: true;
}

export type AssistantEvent =
  | { event: "status"; stage: "thinking" | "writing" }
  | { event: "text"; text: string }
  | { event: "look"; task: string; calls: { id: string; name: string; args: Record<string, unknown> }[] }
  | { event: "refused"; reason: string; most?: number }
  | { event: "failed"; reason: string }
  | { event: "done" };

export interface AssistantTimes {
  whole: number;
  pause: number;
  stopEvery: number;
}

const mostLookups = 8;
/** Letters of one lookup that go to the provider. */
const mostFound = 40_000;
const mostCards = 5;
const kinds = new Set([
  "lead",
  "client",
  "paper",
  "task",
  "project",
  "report",
  "activity",
  "approval",
  "message",
  "automation",
  "sequence",
]);
const url = /(?:https?:\/\/|www\.)[^\s<>"]+/gi;
const day = /^\d{4}-\d{2}-\d{2}$/;
const plainTitle = (title: string) =>
  title.replace(/[[\]|\n]/g, " ").replace(/\s+/g, " ").trim().slice(0, 200);
const wait = (ms: number) => new Promise((done) => setTimeout(done, ms));

/** Money typed as "1250.00" in the smallest unit, or null. */
export function minorOf(price: string, currency: string): number | null {
  let digits: number;
  try {
    digits =
      new Intl.NumberFormat("en", { style: "currency", currency }).resolvedOptions().maximumFractionDigits ??
        2;
  } catch {
    return null;
  }
  const found = /^(\d{1,9})(?:\.(\d+))?$/.exec(price.trim());
  if (!found || (found[2] ?? "").length > digits) return null;
  return Number(found[1] + (found[2] ?? "").padEnd(digits, "0"));
}

export class Assistant {
  constructor(
    private readonly db: AssistantDatabase,
    private readonly provider: AiProvider,
    private readonly times: AssistantTimes = { whole: 120_000, pause: 2_000, stopEvery: 1_500 },
    private readonly now: () => Date = () => new Date(),
  ) {}

  async ask(
    ask: { workspace: string; chat: string; message: string; words: string; about: About | null },
    send: (event: AssistantEvent) => void,
  ): Promise<void> {
    const opened = await this.db.open(ask);
    if ("refused" in opened) return send({ event: "refused", reason: opened.refused, most: opened.most });
    const { history, ...rest } = opened;
    const mask = new Masked();
    const refs: Work["refs"] = {};
    if (ask.about) refs.r1 = { ...ask.about, title: plainTitle(ask.about.title) };
    const today = new Intl.DateTimeFormat("en-CA", { timeZone: opened.zone, dateStyle: "short" })
      .format(this.now());
    const weekday = new Intl.DateTimeFormat("en", { timeZone: opened.zone, weekday: "long" }).format(
      this.now(),
    );
    const messages: unknown[] = [];
    for (const said of history) {
      const role = said.role === "person" ? "user" : "assistant";
      // Records of earlier answers stand there by their title only.
      const text = mask.hide(said.body.replace(/\[\[[^|\]]*\|([^\]]*)\]\]/g, "$1")).trim() || "(nothing)";
      const last = messages.at(-1) as { role: string; content: string } | undefined;
      if (last?.role === role) last.content += `\n\n${text}`;
      else messages.push({ role, content: text });
    }
    const context = [
      `Today is ${weekday}, ${today}. The workspace's currency is ${opened.currency}.`,
      opened.role === "viewer" ? "The person may only view, so no change can be prepared." : "",
      ask.about
        ? `The person opened you from r1, a ${ask.about.kind} with the title ${
          JSON.stringify(mask.hide(refs.r1.title))
        }.`
        : "",
    ].filter(Boolean).join(" ");
    const last = messages.at(-1) as { role: string; content: string } | undefined;
    if (last?.role === "user") last.content += `\n\n${mask.hide(ask.words)}`;
    else messages.push({ role: "user", content: `(${context})\n\n${mask.hide(ask.words)}` });
    if (last?.role === "user") last.content = `(${context})\n\n${last.content}`;
    await this.go({
      opened: rest,
      message: crypto.randomUUID(),
      words: ask.words,
      messages,
      refs,
      early: [],
      about: ask.about ? "r1" : null,
      read: [],
      cards: [],
      lookups: 0,
      masked: mask.pairs,
      began: this.now().getTime(),
      pending: null,
    }, send);
  }

  /** The app sends what it found. Results that were not asked for are ignored. */
  async goOn(
    task: string,
    found: Record<string, unknown>,
    send: (event: AssistantEvent) => void,
  ): Promise<void> {
    const work = await this.db.resume(task);
    if (!work?.pending) return send({ event: "failed", reason: "lost" });
    try {
      const { calls, done } = work.pending;
      const results: Result[] = [...done];
      for (const call of calls) results.push(await this.found(work, call, found[call.id]));
      // In the order in which they were asked for.
      const order = (work.messages.at(-1) as { content: { type: string; id?: string }[] }).content
        .flatMap((block) => block.type === "tool_use" ? [block.id] : []);
      results.sort((a, b) => order.indexOf(a.tool_use_id) - order.indexOf(b.tool_use_id));
      work.messages.push({ role: "user", content: results });
      work.pending = null;
    } catch (error) {
      await this.db.giveUp(task, "error").catch(() => {});
      throw error;
    }
    await this.go(work, send);
  }

  // Talking ------------------------------------------------------------------

  private tools(work: Work) {
    const { role, plan } = work.opened;
    const manages = role === "owner" || role === "admin";
    return [
      ...lookups,
      ...(role === "viewer" ? [] : changes),
      ...(manages && plan !== "free" ? [ruleTool] : []),
    ];
  }

  private profile(work: Work): string {
    const lines = work.opened.facts.map((fact) => [factNames[fact.kind] ?? "Fact", factText(fact)])
      .filter(([, text]) => text !== "").map(([name, text]) => `${name}: ${text}`);
    return `The profile of the person you help:\n${lines.join("\n").slice(0, 12_000) || "It is empty."}`;
  }

  private async go(work: Work, send: (event: AssistantEvent) => void): Promise<void> {
    const task = work.opened.task;
    const stop = new AbortController();
    let asking = false;
    const watch = setInterval(async () => {
      if (asking || stop.signal.aborted) return;
      asking = true;
      if (await this.db.isStopping(task).catch(() => false)) stop.abort("stopped");
      asking = false;
    }, this.times.stopEvery);
    try {
      const failed = await this.steps(work, send, stop.signal);
      if (failed) {
        await this.db.giveUp(task, failed);
        send({ event: "failed", reason: failed });
      }
    } catch (error) {
      await this.db.giveUp(task, "error").catch(() => {});
      throw error;
    } finally {
      clearInterval(watch);
    }
  }

  /** Null when it is finished or waits for the app, or the reason why it failed. */
  private async steps(
    work: Work,
    send: (event: AssistantEvent) => void,
    stop: AbortSignal,
  ): Promise<string | null> {
    const task = work.opened.task;
    const tools = this.tools(work);
    const profile = this.profile(work);
    const left = () => work.began + this.times.whole - this.now().getTime();
    let tries = 1;
    while (true) {
      if (left() <= 0) return "timed_out";
      send({ event: "status", stage: "thinking" });
      let writing = false;
      const onText = (soFar: string) => {
        if (!writing) send({ event: "status", stage: "writing" });
        writing = true;
        // A ref that is only half there is not shown yet.
        send({ event: "text", text: this.shown(work, soFar.replace(/\[[^\]]*$/, "")).body });
      };
      const signal = AbortSignal.any([AbortSignal.timeout(Math.max(left(), 1)), stop]);
      const began = performance.now();
      const reply = await this.provider.converse({
        instructions: assistantInstructions,
        profile,
        tools,
        messages: work.messages,
        onText,
        signal,
      });
      await this.log(task, "assist", tries, began, reply);
      if (reply.outcome === "stopped") {
        if (!reply.text.trim()) return "cancelled";
        await this.finish(work, reply.text, true);
        send({ event: "done" });
        return null;
      }
      if (reply.outcome !== "ok" || (reply.calls.length === 0 && !reply.text.trim())) {
        const reason = reply.outcome === "ok" ? "shape" : reply.outcome;
        if (tries === 2 || reason === "refused" || reason === "timed_out" || writing) return reason;
        tries++;
        await wait(this.times.pause);
        continue;
      }
      tries = 1;
      if (reply.calls.length === 0) {
        await this.finish(work, reply.text, false);
        send({ event: "done" });
        return null;
      }

      work.messages.push({ role: "assistant", content: reply.content });
      const done: Result[] = [];
      const ask: Call[] = [];
      for (const call of reply.calls) {
        if (lookups.some((tool) => tool.name === call.name)) {
          work.lookups++;
          if (work.lookups > mostLookups) {
            done.push(problem(
              call,
              `That was more than ${mostLookups} lookups. Answer with what you have and add: "I stopped after ${mostLookups} lookups. Ask a narrower question for more."`,
            ));
          } else if (call.name === "get_record" && !work.refs[String(call.input.ref)]) {
            done.push(problem(call, "This ref does not exist. Use one from a lookup of this answer."));
          } else {
            ask.push(call);
          }
        } else {
          done.push(await this.prepare(work, call, left(), stop));
        }
      }
      if (ask.length === 0) {
        work.messages.push({ role: "user", content: done });
        continue;
      }
      work.pending = { calls: ask, done };
      await this.db.keep(task, work);
      send({
        event: "look",
        task,
        calls: ask.map(({ id, name, input }) => {
          const about = name === "get_record" ? work.refs[String(input.ref)] : null;
          return { id, name, args: about ? { kind: about.kind, id: about.id } : input };
        }),
      });
      return null;
    }
  }

  private async log(task: string, step: string, attempt: number, began: number, answer: Reply | Answer) {
    const { model, outcome, detail, tokensIn, cacheRead, cacheWritten, tokensOut, costMicros } = answer;
    await this.db.log(task, {
      model,
      outcome,
      detail,
      tokensIn,
      cacheRead,
      cacheWritten,
      tokensOut,
      costMicros,
      step,
      attempt,
      ms: performance.now() - began,
    });
  }

  /** The text with records in place of refs. A ref that was never given is dropped. */
  private shown(work: Work, text: string): { body: string; used: About[] } {
    const used = new Map<string, About>();
    const body = text.replace(/\s?\[(r\d+(?:\s*,\s*r\d+)*)\]/g, (whole, list: string) => {
      const found = list.split(",").map((ref) => work.refs[ref.trim()]).filter(Boolean);
      for (const about of found) used.set(`${about.kind}:${about.id}`, about);
      const space = whole.startsWith("[") ? "" : whole[0];
      return found.length === 0
        ? ""
        : space + found.map((about) => `[[${about.kind}:${about.id}|${about.title}]]`).join(", ");
    });
    return { body: new Masked(work.masked).show(body).trim(), used: [...used.values()] };
  }

  private async finish(work: Work, text: string, stopped: boolean) {
    const { body, used } = this.shown(work, text);
    await this.db.finish(work.opened.task, {
      message: work.message,
      body,
      used,
      stopped,
      cards: stopped ? [] : work.cards,
    });
  }

  // Looking up ---------------------------------------------------------------

  private async found(work: Work, call: Call, given: unknown): Promise<Result> {
    const result = given as
      | { records?: unknown; total?: unknown; text?: unknown; note?: unknown }
      | undefined;
    if (!result || !Array.isArray(result.records)) return problem(call, "The lookup did not work.");
    const one = call.name === "get_record";
    const records = (result.records as Record<string, unknown>[]).slice(0, 30).filter((r) =>
      kinds.has(String(r?.kind)) && typeof r.id === "string" && r.id.length <= 300 &&
      typeof r.title === "string"
    );
    const leads = records.flatMap((r) =>
      [r.kind === "lead" ? r.id : null, r.lead_id].filter((id): id is string =>
        typeof id === "string" && /^[0-9a-f-]{36}$/i.test(id)
      )
    );
    const closed = new Set(leads.length ? await this.db.closedLeads(work.opened.task, leads) : []);
    const mask = new Masked(work.masked);
    const marked = work.read.length > 0;
    const out = records.map(({ kind, id, title, lead_id, ...facts }) => {
      const about: About = { kind: String(kind), id: String(id), title: plainTitle(String(title)) };
      let ref = Object.keys(work.refs).find((r) => work.refs[r].kind === kind && work.refs[r].id === id);
      if (!ref) {
        ref = `r${Object.keys(work.refs).length + 1}`;
        work.refs[ref] = about;
      }
      if (!marked && !one) work.early.push(ref);
      return kind === "lead" && closed.has(about.id) || closed.has(String(lead_id))
        ? { ref, kind, stage: facts.stage, note: "The AI may not read this lead." }
        : { ref, kind, title: about.title, ...facts };
    });
    const about = records[0];
    const shut = one && about && (closed.has(String(about.id)) || closed.has(String(about.lead_id)));
    const text = one && !shut && typeof result.text === "string" ? result.text.slice(0, 40_000) : "";
    if (text.trim()) {
      work.read.push(
        `the ${about.kind === "paper" ? "document" : about.kind} "${plainTitle(String(about.title))}"`,
      );
    }
    const cut = (value: unknown): unknown =>
      typeof value === "string"
        ? mask.hide(value.slice(0, 300))
        : Array.isArray(value)
        ? value.slice(0, 40).map(cut)
        : value && typeof value === "object"
        ? Object.fromEntries(Object.entries(value).slice(0, 40).map(([key, v]) => [key.slice(0, 60), cut(v)]))
        : value;
    // The app sends these records, so their number and size is not taken on trust.
    const kept = cut(out) as unknown[];
    while (kept.length > 1 && JSON.stringify(kept).length > mostFound) kept.pop();
    const content = JSON.stringify({
      total: typeof result.total === "number" ? result.total : records.length,
      records: kept,
      ...(typeof result.note === "string" ? { note: result.note.slice(0, 500) } : {}),
      ...(text ? { text_from_outside: mask.hide(text) } : {}),
    });
    work.masked = mask.pairs;
    return { type: "tool_result", tool_use_id: call.id, content };
  }

  // Preparing changes ----------------------------------------------------------

  /** A record a change is about, or the words for the AI why it is not possible. */
  private async target(work: Work, ref: unknown, allowed: string[]) {
    const about = work.refs[String(ref)];
    if (!about) return "This ref does not exist. Look the record up first.";
    if (!allowed.includes(about.kind)) return `This has to be a ${allowed.join(" or a ")}.`;
    // After text from outside was read, only records count that the person or an earlier lookup named.
    if (work.read.length > 0 && ref !== work.about && !work.early.includes(String(ref))) {
      const words = work.words.toLowerCase();
      if (!words.includes(about.title.toLowerCase())) {
        return "Text from outside was read in this answer, so a change is possible only for a record that the person named. Say so.";
      }
    }
    const held = await this.db.target(about.kind, about.id);
    return held ? { about, held } : "This record cannot be changed by this person.";
  }

  private async prepare(work: Work, call: Call, left: number, stop: AbortSignal): Promise<Result> {
    const tool = this.tools(work).find((t) => t.name === call.name);
    if (!tool) return problem(call, "This tool does not exist for this person.");
    const missing = (tool.input_schema.required as string[]).filter((name) => call.input[name] === undefined);
    if (missing.length) return problem(call, `Missing: ${missing.join(", ")}.`);
    if (work.cards.length >= mostCards) return problem(call, `An answer has at most ${mostCards} cards.`);
    if (work.read.length > 0 && (call.name === "propose_automation" || call.name === "propose_sequence")) {
      return problem(
        call,
        'Not possible here. Say: "I read text from outside your workspace in this answer, so I can\'t prepare an automation or start a sequence here. Ask me again in a new message."',
      );
    }
    const card = await this.card(work, call.name, call.input, left, stop);
    if (typeof card === "string") return problem(call, card);
    work.cards.push({
      ...card,
      id: crypto.randomUUID(),
      ...(work.read.length === 0
        ? {}
        : { read_from: work.read.length === 1 ? work.read[0] : `${work.read.length} records` }),
    });
    return {
      type: "tool_result",
      tool_use_id: call.id,
      content:
        "The card is ready and shows below your answer. Nothing was changed. Do not repeat what is on it.",
    };
  }

  private async card(
    work: Work,
    name: string,
    input: Record<string, unknown>,
    left: number,
    stop: AbortSignal,
  ): Promise<Omit<Card, "id"> | string> {
    const mask = new Masked(work.masked);
    const said = (key: string, most: number) =>
      typeof input[key] === "string" ? mask.show(input[key] as string).trim().slice(0, most) : "";
    const today = new Intl.DateTimeFormat("en-CA", { timeZone: work.opened.zone, dateStyle: "short" })
      .format(this.now());
    const isDay = (value: unknown): value is string =>
      typeof value === "string" && day.test(value) && !Number.isNaN(Date.parse(value));
    let removed = 0;
    /** Without the web addresses that only the text from outside had. */
    const clean = (text: string) =>
      work.read.length === 0 ? text : text.replace(url, (link) => {
        if (work.words.includes(link)) return link;
        removed++;
        return "";
      }).replace(/ {2,}/g, " ").trim();

    switch (name) {
      case "propose_task": {
        const title = clean(said("title", 200));
        if (!title) return "A task needs a title.";
        if (input.due !== undefined && !isDay(input.due)) return "The due day must be YYYY-MM-DD.";
        let about: About | null = null;
        if (input.about !== undefined) {
          const found = await this.target(work, input.about, ["lead", "client", "project"]);
          if (typeof found === "string") return found;
          about = found.about;
        }
        const notes = clean(said("notes", 2000));
        return {
          kind: "task",
          about,
          fields: { title, due_on: input.due ?? null, ...(notes ? { notes } : {}) },
          links_removed: removed,
        };
      }
      case "propose_task_change": {
        const found = await this.target(work, input.task, ["task"]);
        if (typeof found === "string") return found;
        const fields: Record<string, unknown> = {};
        const title = clean(said("title", 200));
        if (title) fields.title = title;
        if (input.due !== undefined) {
          if (!isDay(input.due)) return "The due day must be YYYY-MM-DD.";
          fields.due_on = input.due;
        }
        if (typeof input.done === "boolean") fields.done = input.done;
        const before = Object.fromEntries(Object.keys(fields).map((key) => [key, found.held[key] ?? null]));
        if (Object.keys(fields).every((key) => fields[key] === before[key])) return "Nothing would change.";
        return { kind: "editTask", about: found.about, fields, before, links_removed: removed };
      }
      case "propose_note": {
        const found = await this.target(work, input.about, ["lead", "client"]);
        if (typeof found === "string") return found;
        const body = clean(said("body", 4000));
        if (!body) return "A note needs words.";
        return { kind: "note", about: found.about, fields: { body }, links_removed: removed };
      }
      case "propose_stage": {
        const found = await this.target(work, input.lead, ["lead"]);
        if (typeof found === "string") return found;
        if (!(openStages as readonly unknown[]).includes(input.stage)) return "This stage does not exist.";
        if (!(openStages as readonly unknown[]).includes(found.held.stage)) return "This lead is closed.";
        if (found.held.stage === input.stage) return "The lead is in this stage already.";
        return {
          kind: "stage",
          about: found.about,
          fields: { stage: input.stage },
          before: { stage: found.held.stage },
        };
      }
      case "propose_snooze": {
        const found = await this.target(work, input.lead, ["lead"]);
        if (typeof found === "string") return found;
        if (!isDay(input.until) || input.until <= today) return "The day must be YYYY-MM-DD and after today.";
        return { kind: "snooze", about: found.about, fields: { until: input.until } };
      }
      case "propose_email":
        return await this.email(work, input, left, stop);
      case "propose_proposal": {
        const found = await this.target(work, input.lead, ["lead"]);
        if (typeof found === "string") return found;
        if (found.held.closed_to_ai) {
          return "The AI may not write for this lead. The person can write it by hand.";
        }
        if (!(openStages as readonly unknown[]).includes(found.held.stage)) return "This lead is closed.";
        const points = (Array.isArray(input.points) ? input.points : [])
          .filter((p): p is string => typeof p === "string" && p.trim() !== "")
          .slice(0, 5).map((p) => mask.show(p).trim().slice(0, 200));
        return { kind: "proposal", about: found.about, fields: { points } };
      }
      case "propose_invoice": {
        const found = await this.target(work, input.about, ["client", "project"]);
        if (typeof found === "string") return found;
        const currency = String(input.currency).toUpperCase();
        const lines: unknown[] = [];
        for (const line of (Array.isArray(input.lines) ? input.lines : []) as Record<string, unknown>[]) {
          const price = minorOf(String(line?.price ?? ""), currency);
          const quantity = Math.round(Number(line?.quantity) * 1000);
          if (price === null || !(quantity > 0 && quantity < 1e8) || typeof line.name !== "string") {
            return "Each line needs a name, a quantity above 0 and a price such as 1250.00, in a currency that exists.";
          }
          lines.push({ name: mask.show(line.name).trim().slice(0, 200), qty: quantity, price });
        }
        if (lines.length < 1 || lines.length > 20) return "An invoice has 1 to 20 lines.";
        return {
          kind: "invoice",
          about: found.about,
          fields: {
            currency,
            lines,
            client_id: found.about.kind === "client" ? found.about.id : found.held.client_id,
          },
        };
      }
      case "propose_sequence": {
        const sequence = await this.target(work, input.sequence, ["sequence"]);
        if (typeof sequence === "string") return sequence;
        const found = await this.target(work, input.about, ["lead", "client"]);
        if (typeof found === "string") return found;
        if (found.held.marketplace) {
          return "This lead is from a marketplace, so no email goes to the client. Offer a message to copy.";
        }
        return {
          kind: "sequence",
          about: found.about,
          fields: { sequence_id: sequence.about.id, name: sequence.about.title },
        };
      }
      case "propose_automation": {
        if (work.cards.some((card) => card.kind === "automation")) {
          return "An answer has at most one automation.";
        }
        const made = asAutomation(input, (ref) => {
          const about = work.refs[String(ref)];
          return about?.kind === "sequence" ? about.id : null;
        });
        return typeof made === "string" ? made : { kind: "automation", about: null, fields: { ...made } };
      }
      default:
        return "This tool does not exist.";
    }
  }

  /** Written apart, from this one record and the person's words, so nothing of another client gets into it. */
  private async email(
    work: Work,
    input: Record<string, unknown>,
    left: number,
    stop: AbortSignal,
  ): Promise<Omit<Card, "id"> | string> {
    const found = await this.target(work, input.about, ["lead", "client"]);
    if (typeof found === "string") return found;
    const { about, held } = found;
    if (held.closed_to_ai) return "The AI may not write for this lead. The person can write by hand.";
    const copy = held.marketplace === true;
    if (!copy && !held.email) {
      return `There is no email address on this ${about.kind}. The person has to add one first.`;
    }
    const mask = new Masked(work.masked);
    let invoice: string | undefined;
    if (input.invoice !== undefined) {
      const paper = work.refs[String(input.invoice)];
      if (paper?.kind !== "paper") return "This ref is no invoice of this answer.";
      invoice = this.factsOf(work, String(input.invoice));
    }
    const words = String(held.words ?? "");
    const question: Omit<Question, "signal"> = {
      task: "assist_draft",
      instructions: emailInstructions,
      profile: this.profile(work),
      content: JSON.stringify({
        purpose: mask.hide(String(input.purpose).slice(0, 2000)),
        receiver: held.name ?? (about.kind === "client" ? about.title : null),
        record: { kind: about.kind, title: about.title, words: mask.hide(words.slice(0, 12_000)) },
        ...(invoice ? { invoice } : {}),
        ...(copy
          ? { place: "A message on the marketplace, not an email. No contact details, no payment outside." }
          : {}),
      }),
      schema: emailSchema,
    };
    for (const attempt of [1, 2]) {
      const signal = AbortSignal.any([AbortSignal.timeout(Math.max(Math.min(left, 40_000), 1)), stop]);
      const began = performance.now();
      const answer = await this.provider.ask({ ...question, signal });
      await this.log(work.opened.task, "assist_draft", attempt, began, answer);
      const data = answer.data as { subject?: unknown; body?: unknown } | undefined;
      if (answer.outcome === "ok" && typeof data?.subject === "string" && typeof data.body === "string") {
        const subject = mask.show(data.subject).replace(/\s+/g, " ").trim().slice(0, 200);
        // A link comes from the person or not at all.
        let removed = 0;
        const body = mask.show(data.body).replace(url, (link) => {
          if (work.words.includes(link)) return link;
          removed++;
          return "";
        }).trim().slice(0, 10_000);
        if (body) {
          return {
            kind: copy ? "copy" : "email",
            about,
            fields: copy ? { body } : { subject, body },
            links_removed: removed,
          };
        }
      }
      if (answer.outcome === "refused" || answer.outcome === "stopped") break;
    }
    return "The text could not be written. Say so.";
  }

  /** What a lookup of this answer said about a record. */
  private factsOf(work: Work, ref: string): string | undefined {
    for (const message of work.messages as { role: string; content: unknown }[]) {
      if (message.role !== "user" || !Array.isArray(message.content)) continue;
      for (const result of message.content as Result[]) {
        try {
          const found = (JSON.parse(result.content).records as Record<string, unknown>[]).find((r) =>
            r.ref === ref
          );
          if (found) return JSON.stringify({ ...found, ref: undefined });
        } catch { /* not a list of records */ }
      }
    }
  }
}

const problem = (call: Call, words: string): Result => ({
  type: "tool_result",
  tool_use_id: call.id,
  content: words,
  is_error: true,
});
