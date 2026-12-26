/** One email as public.mail_work gives it out. */
export interface Work {
  id: string;
  from_name: string;
  from_address: string;
  to: string;
  to_name?: string;
  subject: string;
  body: string;
  reply_key: string;
  stop_key?: string;
  /** "followUps" stops what goes by itself; "all" stops every email. */
  stop_kind?: "followUps" | "all";
  signature?: string;
  person?: string;
  person_email?: string;
  business: string;
  postal?: string;
  free?: boolean;
  references?: string[];
  /** The key of the paper whose PDF goes with it. */
  paper?: string | null;
}

export interface Places {
  /** Where emails leave from, such as send.example.com. */
  sendDomain: string;
  /** Where replies arrive, such as reply.example.com. */
  replyDomain: string;
  /** The app, for the page behind a stop link. */
  site: string;
  /** This function, for the button of a mail app. */
  functionUrl: string;
  /** Who reads reports, when set. */
  support?: string;
}

/** An email as the mail service takes it. */
export interface Email {
  key: string;
  from: string;
  to: string;
  replyTo: string;
  subject: string;
  text: string;
  html: string;
  headers: Record<string, string>;
  attachments?: { filename: string; content: string; content_type: string }[];
}

export const oneLine = (text: string) => text.replace(/\s*[\r\n]+\s*/g, " ").trim();
/** A display name in quotes cannot end early or carry a second address. */
export const named = (name: string, address: string) => {
  const plain = oneLine(name).replace(/["\\<>]/g, "").trim();
  return plain ? `"${plain}" <${address}>` : address;
};
/** Words that a stranger may have written: a mail app must not turn a part of them into a link. */
export const unlinked = (text: string) =>
  text.replace(/:\/\//g, ":\u2060//").replace(/(?<=[\p{L}\p{N}_-])\.(?=\p{L}{2})/gu, "\u2060.");
export const escaped = (text: string) =>
  text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");

const stopWords = { followUps: "Unsubscribe from follow-up emails", all: "Do not email me again" };

/** Adds the ending that nobody can take off (Rules M1, M8 and M17). */
export function compose(work: Work, places: Places): Email {
  const who = [work.person ?? work.from_name, work.person_email].filter(Boolean).join(" · ");
  const lines: { text: string; link?: string }[] = [];
  if (work.stop_key) {
    lines.push({
      text: [work.business, ...(work.postal ?? "").split(/\s*\n\s*/)].filter(Boolean).join(", "),
    });
    lines.push({
      text: stopWords[work.stop_kind ?? "followUps"],
      link: `${places.site}/stop/${work.stop_key}`,
    });
  }
  if (places.support) {
    lines.push({
      text: "Report this email",
      link: `mailto:${places.support}?subject=${encodeURIComponent(`Report of email ${work.id}`)}`,
    });
  }
  if (work.free) lines.push({ text: "Sent with Tapish" });

  const top = [work.body.trimEnd(), work.signature?.trim()].filter(Boolean).join("\n\n");
  const text = [top, "--", who, ...lines.map((l) => l.link ? `${l.text}: ${l.link}` : l.text)].join("\n")
    .replace("\n--\n", "\n\n--\n");
  const html = `<div style="white-space:pre-wrap">${escaped(top)}</div>` +
    `<p style="color:#666;font-size:12px">${
      [
        escaped(who),
        ...lines.map((l) => l.link ? `<a href="${escaped(l.link)}">${l.text}</a>` : escaped(l.text)),
      ]
        .join("<br>")
    }</p>`;

  const headers: Record<string, string> = { "Message-ID": `<${work.id}@${places.sendDomain}>` };
  if (work.references?.length) {
    headers["In-Reply-To"] = oneLine(work.references.at(-1)!);
    headers["References"] = work.references.map(oneLine).join(" ");
  }
  if (work.stop_key) {
    headers["List-Unsubscribe"] = `<${places.functionUrl}/stop?key=${work.stop_key}>`;
    headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click";
  }
  return {
    key: work.id,
    from: named(work.from_name, `${work.from_address}@${places.sendDomain}`),
    to: named(work.to_name ?? "", work.to),
    replyTo: `${work.reply_key}@${places.replyDomain}`,
    subject: oneLine(work.subject),
    text,
    html,
    headers,
  };
}
