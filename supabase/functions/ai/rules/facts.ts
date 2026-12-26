/** The facts of the profile, as the drafts and the claims check see them. */

export interface Fact {
  id: string;
  kind: string;
  fields: Record<string, unknown>;
  use: "yes" | "ask";
}

export interface Brief {
  length?: "short" | "standard" | "detailed";
  limit?: number;
  angle?: Angle;
  /** The id of a writing sample, or one of the built-in tones. */
  tone?: string;
  points?: string[];
  /** What the person changed from how the facts start. */
  ticked?: string[];
  unticked?: string[];
}

export type Angle = "problem" | "similar" | "question" | "plan";

const rates = new Set(["hourlyRate", "minimumProject", "targetProject", "rateNote"]);

export function isTicked(fact: Fact, brief: Brief): boolean {
  if (brief.ticked?.includes(fact.id)) return true;
  if (brief.unticked?.includes(fact.id)) return false;
  return fact.use === "yes" && !rates.has(fact.kind);
}

export function money(minor: number, currency: string): string {
  const digits =
    new Intl.NumberFormat("en", { style: "currency", currency }).resolvedOptions().maximumFractionDigits ?? 2;
  return `${currency} ${
    (minor / 10 ** digits).toLocaleString("en", { minimumFractionDigits: 0, maximumFractionDigits: digits })
  }`;
}

/** One plain line for each fact. */
export function factText(fact: Fact): string {
  const f = fact.fields;
  const text = (key: string) => typeof f[key] === "string" ? f[key] as string : "";
  switch (fact.kind) {
    case "hourlyRate":
      return `Hourly rate: ${money(Number(f.minor), String(f.currency))}`;
    case "minimumProject":
      return `Smallest project: ${money(Number(f.minor), String(f.currency))}`;
    case "targetProject":
      return `Usual project: ${money(Number(f.minor), String(f.currency))}`;
    case "experience":
      return `Years of experience: ${f.years ?? ""}`;
    case "place":
      return [text("city"), text("country")].filter(Boolean).join(", ");
    case "sampleWork":
      return [text("title"), text("description"), text("url")].filter(Boolean).join(". ");
    case "client":
      // "Describe them, do not name them" gives the description only.
      return f.permission === "name" ? text("name") : f.permission === "describe" ? text("description") : "";
    case "result": {
      const numbers = (Array.isArray(f.numbers) ? f.numbers : []) as { label?: string; value?: string }[];
      return [
        text("title"),
        text("text"),
        numbers.map((n) => `${n.label ?? ""}: ${n.value ?? ""}`).join("; "),
        f.year ? `Year: ${f.year}` : "",
        text("url"),
      ].filter(Boolean).join(". ");
    }
    default:
      return text("name") || text("text") || Object.values(f).filter((v) => typeof v === "string").join(". ");
  }
}

export const factNames: Record<string, string> = {
  role: "Role",
  about: "About",
  experience: "Experience",
  place: "Place",
  timeZone: "Time zone",
  skill: "Skill",
  service: "Service",
  result: "Past result",
  client: "Client",
  sampleWork: "Sample work",
  language: "Language",
  hourlyRate: "Rate",
  minimumProject: "Rate",
  targetProject: "Rate",
  rateNote: "Rate",
};
