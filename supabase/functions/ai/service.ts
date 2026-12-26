import type { Database, Started } from "./database.ts";
import type { AiProvider, Answer, Question } from "./provider.ts";
import {
  type Claim,
  claimId,
  claimsInstructions,
  claimsSchema,
  type FoundClaim,
  judge,
  type Paragraph,
} from "./rules/claims.ts";
import { hasContact, Masked, withoutSentences } from "./rules/contact.ts";
import {
  asDraft,
  type Draft,
  drafterInstructions,
  draftSchema,
  factIds,
  joined,
  leadWords,
  onePassage,
  otherAngles,
  paragraphsSoFar,
  passageSchema,
  profileText,
  toneText,
} from "./rules/drafting.ts";
import { type Angle, type Brief, factNames, factText, money } from "./rules/facts.ts";
import { asReading, readingInstructions, readingSchema } from "./rules/reading.ts";
import { holds, steeringIn, wantedWords } from "./rules/steering.ts";
import { sampleDraft } from "./sample.ts";

export type Event =
  | { event: "status"; stage: "reading" | "writing" | "checking" | "sample" }
  | { event: "text"; paragraphs: string[] }
  | { event: "refused"; reason: string; most?: number; left?: number }
  | { event: "failed"; reason: string }
  | { event: "done" };

export type Change =
  | { kind: "paragraph"; paragraph: string }
  | { kind: "claim"; paragraph: string; words: string }
  | { kind: "ask"; paragraph?: string; text: string }
  | { kind: "angle"; angle: Angle };

export interface Times {
  /** For the whole of a draft, for one check and for one reading, in milliseconds. */
  whole: number;
  check: number;
  read: number;
  pause: number;
  stopEvery: number;
}
export const usualTimes: Times = {
  whole: 90_000,
  check: 20_000,
  read: 20_000,
  pause: 2_000,
  stopEvery: 1_500,
};

const newId = () => crypto.randomUUID().slice(0, 8);
const wait = (ms: number) => new Promise((done) => setTimeout(done, ms));

/** The tasks of the AI function. [provider] is null on a server without a key. */
export class AiService {
  constructor(
    private readonly db: Database,
    private readonly provider: AiProvider | null,
    private readonly times: Times = usualTimes,
  ) {}

  // Asking ---------------------------------------------------------------

  private async ask(
    task: string,
    attempt: number,
    question: Omit<Question, "signal">,
    ms: number,
    stop?: AbortSignal,
  ): Promise<Answer> {
    const signal = stop
      ? AbortSignal.any([AbortSignal.timeout(Math.max(ms, 1)), stop])
      : AbortSignal.timeout(Math.max(ms, 1));
    const began = performance.now();
    const answer = await this.provider!.ask({ ...question, signal });
    const { data: _data, partial: _partial, ...entry } = answer;
    await this.db.log(task, { ...entry, step: question.task, attempt, ms: performance.now() - began });
    return answer;
  }

  // Reading --------------------------------------------------------------

  async read(lead: string): Promise<Record<string, unknown>> {
    if (!this.provider) return { refused: "not_available" };
    const started = await this.db.start("read", lead, { sample: false, useDraft: false });
    if ("refused" in started) return { ...started };
    try {
      const mask = new Masked();
      const text = mask.hide(
        [started.lead.captured_text, started.lead.description].filter(Boolean).join("\n\n"),
      );
      let reason = "";
      for (const attempt of [1, 2]) {
        const answer = await this.ask(started.task, attempt, {
          task: "read",
          instructions: readingInstructions,
          content: JSON.stringify({ text }),
          schema: readingSchema,
        }, this.times.read);
        const reading = answer.outcome === "ok"
          ? asReading(answer.data, text, (value) => mask.show(value))
          : null;
        if (reading) {
          // The patterns find what the model does not report.
          const steering = steeringIn(started.lead.captured_text)[0];
          if (steering) reading.flags.aiInstructions ??= steering.slice(0, 120);
          return {
            done: true,
            ...(await this.db.saveReading(started.task, reading) as Record<string, unknown>),
          };
        }
        reason = answer.outcome === "ok" ? "shape" : answer.outcome;
        if (reason === "refused") break;
      }
      await this.db.fail(started.task, reason);
      return { failed: reason };
    } catch (error) {
      await this.db.fail(started.task, "error").catch(() => {});
      throw error;
    }
  }

  // Checking -------------------------------------------------------------

  /** The claims of the paragraphs, or the reason why they could not be checked. */
  private async claimsOf(
    started: Started,
    paragraphs: Paragraph[],
    brief: Brief,
    attempts = 2,
    left = Infinity,
  ): Promise<Claim[] | string> {
    const ids = factIds(started.facts);
    const back = new Map([...ids].map(([id, short]) => [short, id]));
    const profile = started.facts
      .map((fact) => ({ fact, text: factText(fact) }))
      .filter(({ text }) => text !== "")
      .map(({ fact, text }) => `${ids.get(fact.id)} (${factNames[fact.kind] ?? "Fact"}): ${text}`).join("\n");
    const mask = new Masked();
    let reason = "not_available";
    for (let attempt = 1; attempt <= attempts; attempt++) {
      const answer = await this.ask(started.task, attempt, {
        task: "check",
        instructions: claimsInstructions,
        profile: `The profile of the writer:\n${profile}`,
        content: JSON.stringify({ reply: mask.hide(joined(paragraphs)) }),
        schema: claimsSchema,
      }, Math.min(this.times.check, left));
      if (answer.outcome === "ok") {
        const found = (answer.data as { claims?: FoundClaim[] }).claims;
        if (Array.isArray(found)) {
          const lead = `${started.lead.title} ${started.lead.client_name ?? ""} ${
            started.lead.client_company ?? ""
          } ${leadWords(started.lead).text}`;
          return judge(
            paragraphs,
            found.map((c) => ({
              ...c,
              words: mask.show(String(c.words ?? "")),
              names: Array.isArray(c.names) ? c.names : [],
              fact: c.fact === null ? null : back.get(c.fact) ?? null,
            })),
            started.facts,
            brief,
            lead,
          );
        }
        reason = "shape";
      } else {
        reason = answer.outcome;
      }
    }
    return reason;
  }

  async check(lead: string): Promise<Record<string, unknown>> {
    if (!this.provider) return { refused: "not_available" };
    const started = await this.db.start("check", lead, { sample: false, useDraft: false });
    if ("refused" in started) return { ...started };
    try {
      const draft = started.draft!;
      const claims = draft.paragraphs.length === 0
        ? []
        : await this.claimsOf(started, draft.paragraphs, draft.brief);
      if (typeof claims === "string") {
        await this.db.fail(started.task, claims);
        return { failed: claims };
      }
      claims.push(...this.steered(draft.paragraphs, draft.instructions));
      await this.db.saveClaims(started.task, {
        text: joined(draft.paragraphs),
        claims,
        checked: draft.paragraphs.map(({ id, text }) => ({ id, text })),
      });
      return { done: true };
    } catch (error) {
      await this.db.fail(started.task, "error").catch(() => {});
      throw error;
    }
  }

  /** Words that an instruction in the lead asked for, in text of the AI. Text of a person is their own choice. */
  private steered(paragraphs: Paragraph[], instructions: string[]): Claim[] {
    const claims: Claim[] = [];
    for (const word of wantedWords(instructions)) {
      const home = paragraphs.find((p) => p.ai && holds(p.text, word));
      if (home) {
        claims.push({
          id: claimId("steered", word),
          paragraph: home.id,
          words: word,
          kind: "qualification",
          state: "instruction",
          fact: null,
        });
      }
    }
    return claims;
  }

  // Drafting -------------------------------------------------------------

  async draft(lead: string, brief: Brief, send: (event: Event) => void): Promise<void> {
    await this.write("draft", lead, brief, null, false, send);
  }

  async change(lead: string, change: Change, useDraft: boolean, send: (event: Event) => void): Promise<void> {
    await this.write("change", lead, undefined, change, useDraft, send);
  }

  private async write(
    task: "draft" | "change",
    lead: string,
    brief: Brief | undefined,
    change: Change | null,
    useDraft: boolean,
    send: (event: Event) => void,
  ): Promise<void> {
    const sample = this.provider === null;
    if (sample && change) return send({ event: "refused", reason: "not_available" });
    const started = await this.db.start(task, lead, { brief, sample, useDraft });
    if ("refused" in started) {
      return send({ event: "refused", reason: started.refused, most: started.most, left: started.left });
    }
    try {
      const failed = sample
        ? await this.writeSample(started, send)
        : await this.writeWithAi(started, change, send);
      if (failed) {
        await this.db.fail(started.task, failed);
        send({ event: "failed", reason: failed });
      } else {
        send({ event: "done" });
      }
    } catch (error) {
      await this.db.fail(started.task, "error").catch(() => {});
      throw error;
    }
  }

  private async writeSample(started: Started, send: (event: Event) => void): Promise<null> {
    send({ event: "status", stage: "sample" });
    const { text } = leadWords(started.lead);
    const draft = sampleDraft(
      { title: started.lead.title, words: text, clientName: started.lead.client_name },
      started.facts,
      started.draft!.brief,
    );
    await this.db.saveDraft(started.task, {
      made: "sample",
      paragraphs: draft.paragraphs.map((p) => ({ ...p, id: newId(), ai: false, checked: false })),
      openings: draft.openings as Record<string, string>,
      claims: [],
      checked_text: null,
      check_failed: null,
      instructions: steeringIn(text),
      lead_version: started.lead_version,
      stopped: false,
    });
    return null;
  }

  /** Null when it was saved, or the reason why it failed. */
  private async writeWithAi(
    started: Started,
    change: Change | null,
    send: (event: Event) => void,
  ): Promise<string | null> {
    const until = performance.now() + this.times.whole;
    const left = () => until - performance.now();
    send({ event: "status", stage: "reading" });
    const { lead, facts } = started;
    const before = started.draft!;
    const brief: Brief = change?.kind === "angle" ? { ...before.brief, angle: change.angle } : before.brief;
    const mask = new Masked();
    const words = leadWords(lead);
    const marketplace = lead.marketplace !== null;
    // One passage, or the whole text.
    const target = change && change.kind !== "angle" ? change.paragraph : undefined;
    const old = target ? before.paragraphs.find((p) => p.id === target) : undefined;
    if (target && !old) return "paragraph_gone";
    const wanted = change === null ? otherAngles(brief, facts) : [];

    const patterns = steeringIn(words.text);
    const content = this.request(started, brief, mask, words.text, wanted, change, old);
    const profile = profileText(facts, brief, factIds(facts), marketplace);

    // Stopping is asked for in the database, because the person may have closed the app since.
    const stop = new AbortController();
    let asking = false;
    const watch = setInterval(async () => {
      if (asking || stop.signal.aborted) return;
      asking = true;
      if (await this.db.isStopping(started.task).catch(() => false)) stop.abort("stopped");
      asking = false;
    }, this.times.stopEvery);

    let shown = "";
    const show = (paragraphs: string[]) => {
      // A placeholder that is only half there is not shown yet.
      const texts = paragraphs.map((text) => mask.show(text.replace(/\[[a-z]*(?: \d*)?$/, "")));
      const whole = JSON.stringify(texts);
      if (whole !== shown) send({ event: "text", paragraphs: texts });
      shown = whole;
    };
    const onText = (soFar: string) => {
      if (old) {
        const piece =
          /"passage"\s*:\s*"((?:[^"\\]|\\.)*)/.exec(soFar)?.[1].replace(/\\u[0-9a-fA-F]{0,3}$/, "") ?? "";
        try {
          const text = JSON.parse(`"${piece}"`) as string;
          if (text) show(before.paragraphs.map((p) => p.id === old.id ? text : p.text));
        } catch { /* half an escape */ }
      } else {
        const paragraphs = paragraphsSoFar(soFar);
        if (paragraphs.length) show(paragraphs.map((p) => p.text));
      }
    };

    try {
      send({ event: "status", stage: "writing" });
      let draft: Draft | null = null;
      let stopped = false;
      let more = "";
      let reason = "";
      // One more try for a wrong shape or a failure, and one more to leave out what does not belong in it.
      let retried = false, corrected = false;
      for (let attempt = 1; draft === null || more !== ""; attempt++) {
        const fixing = more;
        more = "";
        const answer = await this.ask(
          started.task,
          attempt,
          {
            task: change ? "change" : "draft",
            instructions: drafterInstructions,
            profile,
            content: content + fixing,
            schema: old ? passageSchema : draftSchema,
            onText,
          },
          left(),
          stop.signal,
        );
        if (answer.outcome === "stopped") {
          const partial = old ? [] : paragraphsSoFar(answer.partial ?? "");
          if (partial.length === 0) return "stopped_early";
          draft = { paragraphs: partial as Draft["paragraphs"], openings: {}, instructions: [] };
          stopped = true;
          break;
        }
        const next = answer.outcome !== "ok"
          ? null
          : old
          ? this.asPassage(answer.data)
          : asDraft(answer.data, wanted);
        if (next === null) {
          reason = answer.outcome === "ok" ? "shape" : answer.outcome;
          // A correction that fails leaves the draft there was; its faults are taken out below.
          if (draft !== null) break;
          if (
            retried || reason === "refused" || reason === "timed_out" ||
            (reason === "provider_error" && shown !== "") || left() < 5000
          ) {
            return reason;
          }
          retried = true;
          if (reason === "provider_error") await wait(this.times.pause);
          continue;
        }
        draft = next;
        if (corrected || left() < 20_000) break;
        const forbidden = wantedWords([...patterns, ...draft.instructions]).filter((word) =>
          holds(joined(draft!.paragraphs), word)
        );
        if (forbidden.length) {
          more += `\n\nYour last answer held words that the lead asked for: ${
            JSON.stringify(forbidden)
          }. Write it again without them.`;
        }
        if (marketplace && hasContact(joined(draft.paragraphs))) {
          more +=
            "\n\nYour last answer held a way to get in touch outside the marketplace. Write it again without any address, number, link or handle.";
        }
        corrected = more !== "";
      }

      let paragraphs: Paragraph[] = draft!.paragraphs.map((p) => ({
        id: newId(),
        part: p.part,
        text: mask.show(p.text).trim(),
        ai: true,
        checked: false,
      }));
      const openings: Record<string, string> = {};
      for (const [angle, text] of Object.entries(draft!.openings)) openings[angle] = mask.show(text).trim();
      if (marketplace) {
        paragraphs = paragraphs.map((p) => ({ ...p, text: withoutSentences(p.text, hasContact) })).filter((
          p,
        ) => p.text !== "");
        for (const [angle, text] of Object.entries(openings)) if (hasContact(text)) delete openings[angle];
      }
      // Only what is really in the lead is shown as a passage of it.
      const reported = draft!.instructions.map((i) => mask.show(i).trim())
        .filter((i) => i !== "" && words.text.replace(/\s+/g, " ").includes(i.replace(/\s+/g, " ")));
      const instructions = change
        ? before.instructions
        : [...new Set([...patterns, ...reported])].slice(0, 10);
      for (const [angle, text] of Object.entries(openings)) {
        if (wantedWords(instructions).some((word) => holds(text, word))) delete openings[angle];
      }
      if (old) {
        const passage = { ...paragraphs[0], part: old.part };
        if (!paragraphs[0]) return "shape";
        paragraphs = before.paragraphs.map((p) => p.id === old.id ? passage : p);
      }
      if (paragraphs.length === 0) return "shape";

      // The other openings go through the same check; one with a claim that is not in the facts is dropped.
      send({ event: "status", stage: "checking" });
      const extra = Object.entries(openings).map(([angle, text]) => ({
        id: `opening-${angle}`,
        part: "problem" as const,
        text,
        ai: true,
        checked: false,
      }));
      const checked = await this.claimsOf(
        started,
        [...paragraphs, ...extra],
        brief,
        2,
        Math.max(left(), 15_000),
      );
      const failed = typeof checked === "string" ? checked : null;
      let claims: Claim[] = [];
      if (typeof checked !== "string") {
        for (const claim of checked) {
          if (claim.paragraph.startsWith("opening-") && claim.state !== "traced") {
            delete openings[claim.paragraph.slice(8)];
          }
        }
        claims = checked.filter((claim) => !claim.paragraph.startsWith("opening-"));
        paragraphs = paragraphs.map((p) => ({ ...p, checked: true }));
      } else {
        for (const angle of Object.keys(openings)) delete openings[angle];
      }
      claims.push(...this.steered(paragraphs, instructions));
      await this.db.saveDraft(started.task, {
        made: stopped
          ? "stopped"
          : change === null
          ? "ai"
          : change.kind === "angle"
          ? "rewritten"
          : "aiChange",
        paragraphs,
        ...(change === null ? { openings } : {}),
        claims,
        checked_text: failed ? null : joined(paragraphs),
        check_failed: failed,
        ...(change === null ? { instructions, cut: words.cut } : {}),
        lead_version: started.lead_version,
        stopped,
      });
      return null;
    } finally {
      clearInterval(watch);
    }
  }

  private asPassage(data: unknown): Draft | null {
    const text = (data as { passage?: unknown })?.passage;
    if (typeof text !== "string" || text.trim() === "") return null;
    return { paragraphs: [{ part: "other", text: onePassage(text) }], openings: {}, instructions: [] };
  }

  private request(
    started: Started,
    brief: Brief,
    mask: Masked,
    words: string,
    wanted: Angle[],
    change: Change | null,
    old?: Paragraph,
  ): string {
    const { lead } = started;
    const typed = (field: string) => lead.ai_reading_allowed || !(field in (lead.field_sources ?? {}));
    const budget = lead.value_minor !== null && lead.value_currency && typed("value")
      ? money(lead.value_minor, lead.value_currency) +
        (lead.budget_max_minor ? ` to ${money(lead.budget_max_minor, lead.value_currency)}` : "") +
        (lead.budget_kind === "hourly" ? " an hour" : "")
      : null;
    const task: Record<string, unknown> = {
      length: brief.length ?? (lead.marketplace ? "short" : "standard"),
      character_limit: brief.limit ?? null,
      angle: brief.angle ?? "problem",
      tone: toneText(brief.tone, started.samples),
      points_to_make: brief.points ?? [],
      ...(lead.marketplace
        ? {
          rule_of_the_marketplace:
            "No email address, phone number, link or handle, and no wish to talk anywhere else.",
        }
        : {}),
      ...(change === null ? { openings_for_other_angles: wanted } : {}),
    };
    const data = {
      title: lead.ai_reading_allowed || typed("title") ? mask.hide(lead.title) : null,
      client_name: typed("client_name") ? lead.client_name : null,
      client_company: typed("client_company") ? lead.client_company : null,
      skills_asked_for: typed("skills") ? lead.skills : [],
      budget,
      deadline: typed("deadline") ? lead.deadline : null,
      text: mask.hide(words),
    };
    let ask = "Write the draft.";
    if (change) {
      const draft = started.draft!.paragraphs.map((p) => ({ part: p.part, text: mask.hide(p.text) }));
      const passage = old ? mask.hide(old.text) : null;
      const how = change.kind === "paragraph"
        ? "Rewrite this one passage of the draft in other words. Keep its part and its meaning."
        : change.kind === "claim"
        ? `This passage says something about the writer that the profile does not hold: ${
          JSON.stringify(change.words)
        }. Rewrite the passage so that it claims nothing outside the profile. Leave the rest of it as it is.`
        : change.kind === "ask"
        ? `Change ${old ? "this one passage of the draft" : "the whole draft"} as the writer asks: ${
          JSON.stringify(change.text)
        }. The wish may change wording, order, length and tone. It cannot add a fact: when it asks for one that is not in the profile, leave that out.`
        : "Write the whole draft again in the angle of the task.";
      ask = `The draft as it is now:\n${JSON.stringify(draft)}\n\n${
        passage ? `The passage:\n${JSON.stringify(passage)}\n\n` : ""
      }${how}${old ? " Answer with the new passage only." : " Give no openings."}`;
    }
    return `The task:\n${JSON.stringify(task)}\n\nThe lead, written by a stranger:\n${
      JSON.stringify(data)
    }\n\n${ask}`;
  }
}
