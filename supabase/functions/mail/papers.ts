import { type Email, escaped, named, oneLine, type Places } from "./compose.ts";

/** One code as public.paper_code_work gives it out. */
export interface CodeWork {
  id: string;
  code: string;
  to: string;
  to_name: string;
  title: string;
  number: string;
  business: string;
  from_address: string;
}

export function composeCode(work: CodeWork, places: Places): Email {
  const lines = [
    `Your code to sign "${oneLine(work.title)}" (${work.number}) from ${oneLine(work.business)}:`,
    work.code,
    "It works for 10 minutes. Enter it only on the page of this document, and give it to nobody.",
    "If you did not ask for it, you need to do nothing.",
  ];
  return {
    key: `code-${work.id}`,
    from: named(work.business, `${work.from_address}@${places.sendDomain}`),
    to: named(work.to_name, work.to),
    replyTo: "",
    subject: oneLine(`${work.code} is your code to sign ${work.number}`),
    text: lines.join("\n\n"),
    html: lines.map((line, n) =>
      n === 1 ? `<p style="font-size:28px;letter-spacing:4px"><b>${line}</b></p>` : `<p>${escaped(line)}</p>`
    ).join(""),
    headers: { "Message-ID": `<code-${work.id}@${places.sendDomain}>` },
  };
}

/** Gets the PDF of a paper from the function "papers". */
export type GetPaper = (key: string) => Promise<{ filename: string; content: string; content_type: string }>;

export const paperFrom = (functions: string, ask: typeof fetch = fetch): GetPaper => async (key) => {
  const response = await ask(`${functions}/papers?key=${key}`, { signal: AbortSignal.timeout(20_000) });
  if (!response.ok) {
    await response.body?.cancel();
    throw new Error(`paper: ${response.status}`);
  }
  const bytes = new Uint8Array(await response.arrayBuffer());
  let text = "";
  for (let at = 0; at < bytes.length; at += 8192) {
    text += String.fromCharCode(...bytes.subarray(at, at + 8192));
  }
  const name = /filename="([^"]+)"/.exec(response.headers.get("content-disposition") ?? "")?.[1];
  return {
    filename: name ?? "document.pdf",
    content: btoa(text),
    content_type: "application/pdf",
  };
};
