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

// These run on words of strangers, so none of them may look at a part of a line more than once.
const from = /^[ \t>*]*(?:From|Von|De|Da|Van|Från|Fra)[ *]*:/i;
const label = /^[ \t>*]*[\p{L}\- ]{2,20}[ *]*:/u;
const longest = 500;

function starts(line: string): boolean {
  if (line.length > 200) return false;
  const text = line.replace(/^[ \t>]+/, "").trimEnd();
  return text.length >= 5 && text.startsWith("--") && text.endsWith("--") ||
    /^Begin forwarded message:$/i.test(text) || /^_{10,}$/.test(text);
}

function addressIn(words: string): string | null {
  for (const part of words.split(/[\s<>"'()[\],;:]+/)) {
    const [name, host, more] = part.split("@");
    if (name && host && more === undefined && /[^.]\.[^.]+$/.test(host.slice(-80))) return part;
  }
  return null;
}

/** Who wrote an email first that a person forwarded by hand, and the text without the lines about it. */
export function firstSender(text: string): { first: { email: string; name: string } | null; text: string } {
  const none = { first: null, text };
  const all = text.split("\n");
  const head = all.findIndex(starts);
  if (head < 0) return none;
  let rest = all.slice(head + 1);
  while (rest.length && !rest[0].trim()) rest = rest.slice(1);
  // The line is among the first ones, or it belongs to the words of the email.
  const said = rest.slice(0, 5).find((l) => from.test(l.slice(0, 60)))?.slice(0, longest);
  if (!said) return none;
  const words = said.slice(said.indexOf(":") + 1).trim();
  const email = addressIn(words);
  if (!email) return none;
  const name = words.slice(0, words.indexOf(email)).replace(/mailto:|[<>"[\]*(]/g, "").trim();
  let at = 0;
  while (at < rest.length && rest[at].trim() && label.test(rest[at].slice(0, 60))) at++;
  return {
    first: { email: email.toLowerCase(), name: name.includes("@") ? "" : name },
    text: [all.slice(0, head).join("\n").trim(), rest.slice(at).join("\n").trim()].filter(Boolean).join(
      "\n\n",
    ),
  };
}

export const intakeKey = (to: string): string | null =>
  /^leads-([a-z0-9]+)@/i.exec(to)?.[1].toLowerCase() ?? null;

/** The arguments of public.intake_mail. */
export function intake(mail: Record<string, unknown>, key: string) {
  const word = (name: string) => typeof mail[name] === "string" ? mail[name] as string : "";
  const { first, text } = firstSender(word("text").slice(0, 20_000));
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
