/** An email to the address of a workspace where every email is a lead. */

// The same names as Marketplaces in packages/lead_engine; a test compares them.
const marketplaces: Record<string, string> = {
  "upwork.com": "Upwork",
  "fiverr.com": "Fiverr",
  "freelancer.com": "Freelancer.com",
  "peopleperhour.com": "PeoplePerHour",
  "guru.com": "Guru",
  "toptal.com": "Toptal",
  "workana.com": "Workana",
  "contra.com": "Contra",
  "malt.com": "Malt",
  "malt.fr": "Malt",
  "malt.de": "Malt",
  "malt.es": "Malt",
  "malt.uk": "Malt",
};

export function marketplaceOf(address: string): string {
  const host = address.toLowerCase().split("@").at(-1) ?? "";
  const parts = host.split(".");
  for (let at = 0; at < parts.length - 1; at++) {
    const name = marketplaces[parts.slice(at).join(".")];
    if (name) return name;
  }
  return "";
}

const start = /^[ \t>]*(?:-{2,}[^\n]*-{2,}|Begin forwarded message:|_{10,})[ \t]*$/im;
const from = /^[ \t>*]*(?:From|Von|De|Da|Van|Från|Fra)[ *]*:[ *]*(.+)$/im;
const line = /^[ \t>*]*[\p{L}\- ]{2,20}[ *]*:.*$/u;

/** Who wrote an email first that a person forwarded by hand, and the text without the lines about it. */
export function firstSender(text: string): { first: { email: string; name: string } | null; text: string } {
  const head = start.exec(text);
  if (!head) return { first: null, text };
  const rest = text.slice(head.index + head[0].length);
  const found = from.exec(rest);
  // The line is among the first ones, or it belongs to the words of the email.
  if (!found || rest.slice(0, found.index).trim().split("\n").length > 4) return { first: null, text };
  const email = /[^\s<>"'()[\],;:]+@[^\s<>"'()[\],;:]+\.[^\s<>"'()[\],;:.]+/.exec(found[1])?.[0];
  if (!email) return { first: null, text };
  const name = found[1].slice(0, found[1].indexOf(email)).replace(/mailto:|[<>"[\]*(]/g, "").trim();
  const lines = rest.trimStart().split("\n");
  while (lines.length && lines[0].trim() && line.test(lines[0])) lines.shift();
  return {
    first: { email: email.toLowerCase(), name: name.includes("@") ? "" : name },
    text: [text.slice(0, head.index).trim(), lines.join("\n").trim()].filter(Boolean).join("\n\n"),
  };
}

export const intakeKey = (to: string): string | null =>
  /^leads-([a-z0-9]+)@/i.exec(to)?.[1].toLowerCase() ?? null;

/** The arguments of public.intake_mail. */
export function intake(mail: Record<string, unknown>, key: string) {
  const word = (name: string) => typeof mail[name] === "string" ? mail[name] as string : "";
  const { first, text } = firstSender(word("text"));
  return {
    address_key: key,
    mail: {
      id: word("id"),
      sender: word("from"),
      name: word("name"),
      subject: word("subject"),
      text,
      proven: mail.proven === true,
      bulk: mail.bulk === true,
      automatic: mail.automatic === true,
      spam: mail.spam === true,
      marketplace: marketplaceOf(word("from")),
      first,
    },
  };
}
