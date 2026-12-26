import type { Call } from "./service.ts";

/** Public job boards whose terms allow it: docs/05_INTEGRATIONS.md, section 4.8. */
export const boards = ["jobicy", "himalayas", "remoteok"] as const;
export type Board = typeof boards[number];

export interface Listing {
  key: string;
  url: string;
  apply_url: string;
  title: string;
  company: string;
  place: string;
  work: string;
  contract: boolean;
  tags: string[];
  pay: Pay | null;
  description: string;
  posted_at: string;
  expires_at: string | null;
}
interface Pay {
  min_minor?: number;
  max_minor?: number;
  currency: string;
  per: "hour" | "day" | "week" | "month" | "year";
}
type Row = Record<string, unknown>;

/** The boards named in the setting JOB_FEEDS_ENABLED. */
export const named = (setting: string | undefined): Board[] =>
  boards.filter((b) => (setting ?? "").toLowerCase().split(/[\s,]+/).includes(b));

const entities: Record<string, string> = {
  amp: "&",
  lt: "<",
  gt: ">",
  quot: '"',
  apos: "'",
  nbsp: " ",
  hellip: "…",
  ndash: "–",
  mdash: "—",
  rsquo: "’",
  lsquo: "‘",
  rdquo: "”",
  ldquo: "“",
  bull: "•",
};

/** The words of a piece of HTML, with its paragraphs and lists. */
export function plain(html: unknown): string {
  if (typeof html !== "string") return "";
  return html.slice(0, 200_000)
    .replace(/<(script|style)\b[\s\S]*?<\/\1\s*>/gi, "")
    .replace(/<li\b[^>]*>/gi, "\n• ")
    .replace(/<br\s*\/?>|<\/(ul|ol)>/gi, "\n")
    .replace(/<\/(p|div|h[1-6]|tr)>/gi, "\n\n")
    .replace(/<[^>]*>/g, "")
    .replace(/&(#x[0-9a-f]+|#\d+|\w+);/gi, (whole, name: string) => {
      if (name[0] !== "#") return entities[name.toLowerCase()] ?? whole;
      const code = name[1].toLowerCase() === "x" ? parseInt(name.slice(2), 16) : parseInt(name.slice(1), 10);
      return code > 31 && code <= 0x10ffff ? String.fromCodePoint(code) : " ";
    })
    // deno-lint-ignore no-control-regex
    .replace(/[\u0000-\u0008\u000b-\u001f\u007f\u200b-\u200f\u202a-\u202e\u2066-\u2069]/g, "")
    // Bullets of a font that only the writer had.
    .replace(/[\ue000-\uf8ff]/g, "• ")
    .replace(/[ \t\u00a0]+/g, " ").replace(/ ?\n ?/g, "\n").replace(/\n{3,}/g, "\n\n").trim().slice(
      0,
      20_000,
    );
}

const line = (value: unknown) => plain(value).replace(/\s+/g, " ").trim();
const list = (value: unknown) =>
  Array.isArray(value)
    ? value.map(line).filter(Boolean).slice(0, 20)
    : typeof value === "string"
    ? [line(value)]
    : [];

/** Remote OK sends UTF-8 that was read as Latin-1. */
export function mended(text: string): string {
  if (!/[\u00c2-\u00f4][\u0080-\u00bf]/.test(text)) return text;
  return text.replace(/[\u00c2-\u00f4][\u0080-\u00bf]+/g, (part) => {
    try {
      return new TextDecoder("utf-8", { fatal: true }).decode(Uint8Array.from(part, (c) => c.charCodeAt(0)));
    } catch {
      return part;
    }
  });
}

/** A link of the board itself, or null. */
function linkOf(value: unknown, host: string): string | null {
  try {
    const url = new URL(String(value));
    const at = url.hostname.toLowerCase();
    return url.protocol === "https:" && (at === host || at.endsWith(`.${host}`)) ? String(value) : null;
  } catch {
    return null;
  }
}

const time = (value: unknown): string | null => {
  const date = new Date(typeof value === "number" ? value * 1000 : String(value));
  return isNaN(date.getTime()) ? null : date.toISOString();
};

const periods: Record<string, Pay["per"]> = {
  hourly: "hour",
  hour: "hour",
  daily: "day",
  weekly: "week",
  monthly: "month",
  annual: "year",
  yearly: "year",
};
function payOf(min: unknown, max: unknown, currency: unknown, period: unknown): Pay | null {
  const code = String(currency ?? "").toUpperCase();
  const per = periods[String(period ?? "").toLowerCase()];
  if (!per || !/^[A-Z]{3}$/.test(code)) return null;
  const digits = new Intl.NumberFormat("en", { style: "currency", currency: code }).resolvedOptions()
    .maximumFractionDigits ?? 2;
  const minor = (n: unknown) => {
    const amount = Number(n);
    return n !== null && amount > 0 && amount < 1e10 ? Math.round(amount * 10 ** digits) : undefined;
  };
  const [low, high] = [minor(min), minor(max)];
  if (low === undefined && high === undefined) return null;
  return {
    ...(low !== undefined ? { min_minor: low } : {}),
    ...(high !== undefined && high !== low ? { max_minor: high } : {}),
    currency: code,
    per,
  };
}

export function fromJobicy(row: Row): Listing | null {
  const url = linkOf(row.url, "jobicy.com");
  const posted = time(row.pubDate);
  if (!url || !posted || !row.id) return null;
  const work = list(row.jobType);
  return {
    key: String(row.id),
    url,
    apply_url: url,
    title: line(row.jobTitle),
    company: line(row.companyName),
    place: line(row.jobGeo),
    work: work.join(", "),
    contract: /contract|freelance/i.test(work.join(" ")),
    tags: list(row.jobIndustry),
    pay: payOf(row.salaryMin, row.salaryMax, row.salaryCurrency, row.salaryPeriod),
    description: plain(row.jobDescription) || line(row.jobExcerpt),
    posted_at: posted,
    expires_at: row.expiryDate ? time(row.expiryDate) : null,
  };
}

export function fromHimalayas(row: Row): Listing | null {
  const url = linkOf(row.guid, "himalayas.app");
  const apply = linkOf(row.applicationLink, "himalayas.app") ?? url;
  const posted = time(row.pubDate);
  if (!url || !apply || !posted) return null;
  return {
    key: new URL(url).pathname.slice(0, 300),
    url,
    apply_url: apply,
    title: line(row.title),
    company: line(row.companyName),
    place: list(row.locationRestrictions).join(", "),
    work: line(row.employmentType),
    contract: /contract|freelance|temporary/i.test(line(row.employmentType)),
    tags: list(row.categories).map((tag) => tag.replace(/-/g, " ")),
    pay: payOf(row.minSalary, row.maxSalary, row.currency, row.salaryPeriod),
    description: plain(row.description) || line(row.excerpt),
    posted_at: posted,
    expires_at: row.expiryDate ? time(row.expiryDate) : null,
  };
}

export function fromRemoteOk(row: Row): Listing | null {
  const url = linkOf(row.url, "remoteok.com");
  const posted = time(row.date);
  if (!url || !posted || !row.id) return null;
  const tags = list(row.tags);
  return {
    key: String(row.id),
    url,
    apply_url: url,
    title: mended(line(row.position)),
    company: mended(line(row.company)),
    place: mended(line(row.location)),
    work: "",
    contract: tags.some((tag) => /^(contract|freelance)/i.test(tag)),
    tags,
    pay: payOf(row.salary_min || null, row.salary_max || null, "USD", "annual"),
    description: plain(mended(String(row.description ?? ""))),
    posted_at: posted,
    expires_at: null,
  };
}

export class BoardTrouble extends Error {}

/** Asks one board through its own public interface. [open] are the listings that people keep. */
export async function ask(
  board: Board,
  open: string[],
  options: { key?: string; fetch?: typeof fetch; agent: string },
): Promise<{ listings: Listing[]; closed: string[] }> {
  const get = async (url: string, missing?: number[]): Promise<{ status: number; body: Row }> => {
    const answer = await (options.fetch ?? fetch)(url, {
      headers: {
        "user-agent": options.agent,
        accept: "application/json",
        ...(options.key ? { authorization: `Bearer ${options.key}` } : {}),
      },
      signal: AbortSignal.timeout(20_000),
    });
    if (missing?.includes(answer.status)) {
      await answer.body?.cancel();
      return { status: answer.status, body: {} };
    }
    if (!answer.ok) {
      await answer.body?.cancel();
      throw new BoardTrouble(`status ${answer.status}`);
    }
    return { status: answer.status, body: await answer.json() };
  };
  const rows = (value: unknown) => Array.isArray(value) ? value as Row[] : [];
  const found = <T>(items: (T | null)[]) => items.filter((x): x is T => x !== null);

  if (board === "jobicy") {
    const listings: Listing[] = [];
    let cursor: string | null = null;
    // The board shows the last 7 days.
    for (let page = 0; page < 10; page++) {
      const at: string = cursor ? `&cursor=${encodeURIComponent(cursor)}` : "";
      const { body } = await get(`https://jobicy.com/api/jobs?count=100${at}`);
      listings.push(...found(rows(body.jobs).map(fromJobicy)));
      cursor = typeof body.nextCursor === "string" ? body.nextCursor : null;
      if (!cursor) break;
    }
    const closed: string[] = [];
    const here = new Set(listings.map((l) => l.key));
    const ask = open.filter((id) => !here.has(id) && /^\d+$/.test(id));
    for (let i = 0; i < ask.length; i += 50) {
      const { body } = await get(`https://jobicy.com/api/jobs/status?ids=${ask.slice(i, i + 50).join(",")}`);
      closed.push(...closedOf(body));
    }
    return { listings, closed };
  }
  if (board === "himalayas") {
    const listings: Listing[] = [];
    // Contract work only: the whole feed has more than 100,000 jobs.
    for (let page = 1; page <= 10; page++) {
      const { body } = await get(
        `https://himalayas.app/jobs/api/search?employment_type=Contractor,Temporary&sort=recent&ai_training=hide&page=${page}`,
      );
      const jobs = rows(body.jobs);
      listings.push(...found(jobs.map(fromHimalayas)));
      if (!jobs.length) break;
    }
    const here = new Set(listings.map((l) => l.key));
    const closed: string[] = [];
    for (const key of open.filter((k) => !here.has(k) && k.startsWith("/companies/")).slice(0, 20)) {
      const { status } = await get(`https://himalayas.app/jobs/api${key}`, [404, 410]);
      if (status !== 200) closed.push(key);
    }
    return { listings, closed };
  }
  const { body } = await get("https://remoteok.com/api");
  return { listings: found(rows(body).map(fromRemoteOk)), closed: [] };
}

function closedOf(body: Row): string[] {
  const jobs = body.jobs ?? body.results ?? body.data ?? body.statuses;
  if (Array.isArray(jobs)) {
    return (jobs as Row[]).filter((j) => j.status === "closed").map((j) => String(j.id ?? j.jobId));
  }
  return jobs && typeof jobs === "object"
    ? Object.entries(jobs as Row).filter(([, v]) => v === "closed" || (v as Row)?.status === "closed").map((
      [id],
    ) => id)
    : [];
}

/** Asks the boards that are due and runs the searches that are due. */
export async function runBoards(
  call: Call,
  read: (work: Record<string, unknown>) => { score: number },
  options: { enabled: Board[]; keys?: Partial<Record<Board, string>>; fetch?: typeof fetch; agent: string },
  now = () => new Date(),
): Promise<{ boards: number; searches: number }> {
  const due = await call("board_work", { enabled: options.enabled }) as { board: Board; open: string[] }[];
  await Promise.all(due.map(async ({ board, open }) => {
    try {
      const { listings, closed } = await ask(board, open, { ...options, key: options.keys?.[board] });
      for (let i = 0; i < Math.max(listings.length, 1); i += 200) {
        await call("board_take", { board, listings: listings.slice(i, i + 200), closed: i ? [] : closed });
      }
    } catch (error) {
      const problem = error instanceof BoardTrouble
        ? error.message
        : error instanceof Error
        ? error.name
        : "error";
      await call("board_take", { board, listings: [], problem });
    }
  }));
  let searches = 0;
  for (; searches < 50; searches++) {
    const work = await call("search_work", {}) as
      | { search: string; to: string; listings: { listing: string; lead: Row }[] }
      | null;
    if (!work) break;
    const { listings, search, to, ...rules } = work;
    const scores = listings.map(({ listing, lead }) => ({
      listing,
      score: read({ ...rules, lead, now: now().toISOString() }).score,
    }));
    await call("search_done", { search, to, scores });
  }
  return { boards: due.length, searches };
}
