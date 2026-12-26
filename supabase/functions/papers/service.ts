/** Calls a function of supabase/migrations/20270103000011_papers_projects_money.sql. */
export type Call = (name: string, args: Record<string, unknown>) => Promise<unknown>;
export type Print = (job: unknown) => Promise<Uint8Array<ArrayBuffer>>;

interface Job {
  stored?: string;
  paper?: unknown;
  record?: unknown;
  number: string;
  client?: string | null;
  version: number;
}

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
  "access-control-allow-methods": "GET, OPTIONS",
};
const none = (status: number, error: string) => Response.json({ error }, { status, headers: cors });

const encode = (file: Uint8Array) => {
  let text = "";
  for (let at = 0; at < file.length; at += 8192) text += String.fromCharCode(...file.subarray(at, at + 8192));
  return btoa(text);
};

/** "INV-0007_Acme-Ltd_v2.pdf", as fileName in packages/paper. */
export function fileName(job: Pick<Job, "number" | "client" | "version">): string {
  const plain = (text: string) =>
    text.replace(/[^A-Za-z0-9._-]+/g, "-").replace(/-+/g, "-").replace(/^[-.]+|[-.]+$/g, "");
  const who = plain(job.client ?? "").slice(0, 40).replace(/-$/, "");
  return [plain(job.number), who, job.version > 1 ? `v${job.version}` : ""].filter(Boolean).join("_") +
    ".pdf";
}

/** GET ?key=...&want=sent|signed answers with the file. The first one that is made is kept. */
export async function answer(request: Request, call: Call, print: Print): Promise<Response> {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "GET") return none(405, "method");
  const query = new URL(request.url).searchParams;
  const link = query.get("key") ?? "";
  const want = query.get("want") ?? "sent";
  if (!/^[0-9a-f]{64}$/.test(link) || !["sent", "signed"].includes(want)) return none(400, "link");
  const job = await call("paper_job", { link, want }) as Job | null;
  if (!job) return none(404, "unknown");
  let file = job.stored;
  if (!file) {
    const made = encode(await print({ paper: job.paper, ...(job.record ? { record: job.record } : {}) }));
    file = await call("keep_paper_file", { link, want, no: job.version, file: made }) as string | undefined;
    // It was changed while the file was made.
    if (!file) return none(409, "changed");
  }
  return new Response(Uint8Array.from(atob(file.replace(/\s/g, "")), (c) => c.charCodeAt(0)), {
    headers: {
      ...cors,
      "content-type": "application/pdf",
      "content-disposition": `inline; filename="${fileName(job)}"`,
      "cache-control": "private, no-store",
      "x-content-type-options": "nosniff",
      "x-robots-tag": "noindex",
    },
  });
}
