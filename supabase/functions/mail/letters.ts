import { type Email, escaped, oneLine, type Places, unlinked } from "./compose.ts";

/** One email as public.letter_work gives it out. */
export interface LetterWork {
  id: string;
  to: string;
  subject: string;
  body: string[];
  button: string | null;
  path: string | null;
  /** Links under the text, each with its address on our site. */
  footer: { text: string; path: string }[] | null;
  /** The key for the unsubscribe button of a mail app. Null: this email cannot be stopped. */
  choice?: string | null;
}

export function composeLetter(work: LetterWork, places: Places): Email {
  const link = work.path ? places.site + work.path : null;
  const more = (work.footer ?? []).map((f) => ({ text: f.text, url: places.site + f.path }));
  // Titles of leads, names and notes stand in these words.
  const body = work.body.map(unlinked);
  const signed = `Tapish${places.support ? `, ${places.support}` : ""}`;
  return {
    key: `letter-${work.id}`,
    from: `"Tapish" <account@${places.sendDomain}>`,
    to: work.to,
    replyTo: places.support ?? "",
    subject: oneLine(work.subject),
    text: [
      ...body,
      ...(link ? [`${work.button}: ${link}`] : []),
      signed,
      ...more.map((m) => `${m.text}: ${m.url}`),
    ].join("\n\n"),
    html: [
      ...body.map((line) => `<p>${escaped(line)}</p>`),
      ...(link
        ? [
          `<p><a href="${escaped(link)}" style="display:inline-block;padding:12px 18px;border-radius:8px;` +
          `background:#14181F;color:#FFFFFF;text-decoration:none">${escaped(work.button ?? "Open")}</a></p>`,
        ]
        : []),
      `<p>${escaped(signed)}</p>`,
      ...more.map((m) => `<p style="font-size:12px"><a href="${escaped(m.url)}">${escaped(m.text)}</a></p>`),
    ].join(""),
    headers: {
      "Message-ID": `<letter-${work.id}@${places.sendDomain}>`,
      ...(work.choice
        ? {
          "List-Unsubscribe": `<${places.functionUrl}/choices?key=${work.choice}>`,
          "List-Unsubscribe-Post": "List-Unsubscribe=One-Click",
        }
        : {}),
    },
  };
}
