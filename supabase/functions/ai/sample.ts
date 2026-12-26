/**
 * The drafter of a server without an AI key. It fills fixed sentences with the lead's title and ticked facts, so
 * the result is no text of an AI and says so. app/lib/features/studio/domain/sample_drafter.dart does the same in
 * the demo; test/studio/sample_drafter_test.dart and tests/sample_test.ts hold both to one list of cases.
 */
import { type Angle, type Brief, type Fact, isTicked } from "./rules/facts.ts";
import type { Paragraph } from "./rules/claims.ts";

export interface SampleDraft {
  paragraphs: { part: Paragraph["part"]; text: string }[];
  openings: Partial<Record<Angle, string>>;
}

const list = (words: string[]) =>
  words.length < 2 ? words.join("") : `${words.slice(0, -1).join(", ")} and ${words.at(-1)}`;

/** A result as a sentence can carry it: without its year and its link. */
function told(result: Fact): string {
  const { title, text, numbers } = result.fields as {
    title?: string;
    text?: string;
    numbers?: { label: string; value: string }[];
  };
  return [title, text, (numbers ?? []).map((n) => `${n.label}: ${n.value}`).join("; ")]
    .map((part) => (part ?? "").replace(/\n+/g, " ").replace(/\.+$/, "")).filter(Boolean).join(". ");
}

export function sampleDraft(
  lead: { title: string; words: string; clientName: string | null },
  facts: Fact[],
  brief: Brief,
): SampleDraft {
  const ticked = facts.filter((fact) => isTicked(fact, brief));
  const named = (kind: string) =>
    ticked.filter((f) => f.kind === kind).map((f) => String(f.fields.name ?? ""));
  const text = `${lead.title} ${lead.words}`.toLowerCase();
  const all = [...named("skill"), ...named("service")].filter(Boolean);
  const matching = all.filter((name) => text.includes(name.toLowerCase()));
  const skills = (matching.length ? matching : all).slice(0, 2);
  const result = ticked.find((fact) => fact.kind === "result");
  const resultText = result ? told(result) : null;
  const long = brief.length === "standard" || brief.length === "detailed";
  const need = `You need this: ${lead.title.trim().replace(/[.!?]+$/, "")}.`;
  const openings: Record<Angle, string> = {
    problem:
      `${need} I would begin with the part that matters most to you and agree on what "done" means before anything else.`,
    similar: `${need} It is close to work I have done before, so I know where jobs like this get stuck.`,
    question: `${need} One question decides how I would do it: what has to work on the first day?`,
    plan: `${need} I would do it in three steps, and you see something working after each one.`,
  };
  const angle = brief.angle ?? "problem";
  const first = lead.clientName?.trim().split(/\s+/)[0];
  const greeting = first ? `Hi ${first},\n` : "";
  const point = brief.points?.[0]?.trim();
  const steps = [
    "1. We write down what must work first. You get a short plan with the order of the work.",
    "2. I build that part and show it to you. You try it and say what to change.",
    "3. I finish the rest, hand everything over and explain how to use it.",
  ];
  const paragraphs: SampleDraft["paragraphs"] = [
    { part: "problem", text: greeting + openings[angle] },
    {
      part: "approach",
      text: long
        ? `This is how I would do it:\n${steps.join("\n")}`
        : "I would first write a short plan with you, then build the most important part and show it to you early.",
    },
  ];
  if (long) {
    paragraphs.push({
      part: "approach",
      text:
        "Before the first step I would like to see what you have already: texts, designs, access and anything that was tried before. That way we use what works and only build what is missing.",
    });
  }
  if (brief.length === "detailed") {
    paragraphs.push({
      part: "approach",
      text:
        "Along the way you hear from me at every step: what is finished, what comes next and what I need from you. When something in the plan has to change, we talk about it first, so that neither the time nor the result is a surprise at the end.",
    });
  }
  if (point) paragraphs.push({ part: "approach", text: /[.!?]$/.test(point) ? point : `${point}.` });
  const proof = [
    skills.length ? `I work with ${list(skills)}.` : "",
    resultText && (long || angle === "similar") ? `A result from before: ${resultText}.` : "",
  ].filter(Boolean).join(" ");
  if (proof) paragraphs.push({ part: "proof", text: proof });
  paragraphs.push({
    part: "next",
    text: angle === "question" ? "So, what has to work on the first day?" : "What should be ready first?",
  });
  const others: SampleDraft["openings"] = {};
  for (const other of ["problem", "similar", "question", "plan"] as Angle[]) {
    if (other === angle || (other === "similar" && !result) || (other === "plan" && !long)) continue;
    others[other] = greeting + openings[other];
  }
  return { paragraphs, openings: others };
}
