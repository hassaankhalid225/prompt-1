/** The body of docs/prd/02_leads_inbox_scoring.md, section 4.8, as the columns of a lead. */

export interface Problem {
  field: string;
  problem: string;
}
type Json = Record<string, unknown>;

const digitsOf = (currency: string) =>
  new Intl.NumberFormat("en", { style: "currency", currency }).resolvedOptions().maximumFractionDigits ?? 2;
const relationships: Record<string, string> = {
  past_client: "pastClient",
  referral: "referral",
  contacted_me: "contactedMe",
  invited: "invitedMe",
  public_post: "publicPost",
};

/** "1500.00" in the smallest unit of its currency; null when it is no such amount. */
export function minorOf(value: unknown, currency: string): number | null {
  const words = typeof value === "number" ? String(value) : typeof value === "string" ? value.trim() : "";
  const parts = /^(\d{1,12})(?:\.(\d+))?$/.exec(words);
  if (!parts) return null;
  const digits = digitsOf(currency);
  const after = (parts[2] ?? "").replace(/0+$/, "");
  if (after.length > digits) return null;
  return Number(parts[1] + after.padEnd(digits, "0"));
}

export function leadOf(body: Json, now = Date.now()): { fields: Json; problems: Problem[] } {
  const problems: Problem[] = [];
  const fields: Json = {};
  const bad = (field: string, problem: string) => void problems.push({ field, problem });
  const part = (name: string): Json => {
    const value = body[name];
    if (value === undefined || value === null) return {};
    if (typeof value === "object" && !Array.isArray(value)) return value as Json;
    bad(name, "must be an object");
    return {};
  };
  const text = (from: Json, name: string, most: number, column: string, field = name) => {
    const value = from[name];
    if (value === undefined || value === null || value === "") return;
    if (typeof value !== "string") return bad(field, "must be text");
    if (value.length > most) return bad(field, `must be at most ${most} characters`);
    if (value.trim()) fields[column] = value.trim();
  };
  const list = (name: string, most: number, long: number) => {
    const value = body[name];
    if (value === undefined || value === null) return;
    if (
      !Array.isArray(value) || value.length > most ||
      value.some((x) => typeof x !== "string" || x.length > long)
    ) {
      return bad(name, `must be a list of at most ${most} texts of at most ${long} characters`);
    }
    fields[name] = value.map((x: string) => x.trim()).filter(Boolean);
  };

  text(body, "title", 200, "title");
  text(body, "description", 20_000, "description");
  if (!fields.title && !fields.description && !problems.length) {
    bad("title", "title or description is required");
  }
  text(body, "link", 2000, "link");
  if (fields.link && !/^https?:\/\/[^\s]+$/i.test(fields.link as string)) {
    bad("link", "must be a web address");
  }
  const client = part("client");
  text(client, "name", 200, "client_name", "client.name");
  text(client, "company", 200, "client_company", "client.company");
  text(client, "email", 254, "client_email", "client.email");
  if (
    fields.client_email &&
    !/^[^@\s<>,;:"]+@[^@\s<>,;:"]+\.[^@\s<>,;:".]+$/.test(fields.client_email as string)
  ) {
    bad("client.email", "must be an email address");
  }
  text(client, "phone", 40, "client_phone", "client.phone");
  text(client, "country", 2, "client_country", "client.country");
  if (fields.client_country && !/^[A-Z]{2}$/.test(fields.client_country as string)) {
    bad("client.country", "must be a two-letter country code");
  }

  const budget = part("budget");
  if (budget.amount !== undefined && budget.amount !== null) {
    const currency = budget.currency;
    if (typeof currency !== "string" || !Intl.supportedValuesOf("currency").includes(currency)) {
      bad("budget.currency", "must be a three-letter currency code");
    } else {
      const from = minorOf(budget.amount, currency);
      const to = budget.amount_max === undefined || budget.amount_max === null
        ? undefined
        : minorOf(budget.amount_max, currency);
      if (from === null) bad("budget.amount", `must be an amount in ${currency}`);
      if (to === null || (to !== undefined && from !== null && to < from)) {
        bad("budget.amount_max", "must be an amount that is not below budget.amount");
      }
      Object.assign(fields, {
        value_minor: from,
        value_currency: currency,
        budget_max_minor: to ?? undefined,
      });
    }
    if (budget.kind !== undefined && budget.kind !== "fixed" && budget.kind !== "hourly") {
      bad("budget.kind", "must be fixed or hourly");
    } else fields.budget_kind = budget.kind ?? "fixed";
  }
  if (body.deadline !== undefined && body.deadline !== null) {
    const day = typeof body.deadline === "string" && /^\d{4}-\d{2}-\d{2}$/.test(body.deadline)
      ? new Date(`${body.deadline}T00:00Z`)
      : null;
    if (!day || Number.isNaN(day.getTime()) || day.toISOString().slice(0, 10) !== body.deadline) {
      bad("deadline", "must be a date, YYYY-MM-DD");
    } else fields.deadline = body.deadline;
  }
  list("skills", 30, 50);
  list("tags", 20, 30);
  if (body.relationship !== undefined && body.relationship !== null) {
    const known = relationships[String(body.relationship)];
    if (known) fields.relationship = known;
    else bad("relationship", `must be one of ${Object.keys(relationships).join(", ")}`);
  }
  if (body.received_at !== undefined && body.received_at !== null) {
    const at = typeof body.received_at === "string" && /T.*(Z|[+-]\d{2}:?\d{2})$/.test(body.received_at)
      ? Date.parse(body.received_at)
      : NaN;
    if (Number.isNaN(at) || at > now + 300_000) {
      bad("received_at", "must be a past date and time with its offset");
    } else fields.posted_at = new Date(at).toISOString();
  }
  if (!fields.title && fields.client_name) fields.title = `Lead from ${fields.client_name}`;
  fields.title ??= String(fields.description ?? "").split("\n")[0].slice(0, 120);
  fields.captured = [fields.title, fields.description].filter(Boolean).join("\n\n");
  return { fields, problems };
}
