// What the worker says about one email. No package is needed here, so it is tested with
// "node --test".

/** The first Authentication-Results field, which Cloudflare adds before the worker runs.
 *  Any later field can come from the sender. */
export function results(raw) {
  const head = raw.split(/\r?\n\r?\n/, 1)[0].replace(/\r?\n[ \t]+/g, " ");
  const field = /^authentication-results:(.*)$/im.exec(head)?.[1].trim() ?? "";
  return /^mx\.cloudflare\.net(?:\s+\d+)?\s*;/i.test(field) ? field : null;
}

/** Whether the address in From is really the sender's. */
export function proven(raw, from) {
  // Words in quotes or brackets are free text.
  const field = results(raw)?.replace(/"(?:\\.|[^"\\])*"/g, "").replace(/\([^()]*\)/g, "");
  // A quote that is left over means that the words were not read as they were meant.
  if (!field || /["()\\]/.test(field)) return false;
  const domain = from.toLowerCase().split("@").at(-1);
  const parts = field.toLowerCase().split(";").map((p) => p.trim());
  const value = (part, name) => new RegExp(`(?:^|\\s)${name}=@?([^\\s;]+)`).exec(part)?.[1];
  const dmarc = parts.find((p) => p.startsWith("dmarc="));
  if (dmarc && value(dmarc, "dmarc") === "pass") {
    const of = value(dmarc, "header\\.from");
    return of === undefined || of === domain || domain.endsWith(`.${of}`);
  }
  if (dmarc && value(dmarc, "dmarc") === "fail") return false;
  // Without a DMARC record: a signature of the same domain.
  return parts.some((p) => {
    const by = value(p, "dkim") === "pass" ? value(p, "header\\.d") : undefined;
    return by !== undefined && by.includes(".") && (domain === by || domain.endsWith(`.${by}`));
  });
}

/** Words of a quoted earlier email stay: the app folds them. */
export function toReport(mail, envelope, raw) {
  const header = (name) => mail.headers.find((h) => h.key === name)?.value ?? "";
  const plain = mail.text?.trim() || (mail.html ?? "").slice(0, 200_000)
    .replace(/<(style|script)[\s\S]*?<\/\1>/gi, "").replace(/<(br|\/p|\/div)[^>]*>/gi, "\n")
    .replace(/<[^>]+>/g, "").replace(/&nbsp;/g, " ").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&amp;/g, "&").trim();
  const from = mail.from?.address || envelope.from;
  return {
    id: mail.messageId || `${envelope.from}-${mail.date ?? ""}`,
    header: mail.messageId ?? "",
    to: envelope.to,
    from,
    name: mail.from?.name ?? "",
    subject: mail.subject ?? "",
    text: plain.slice(0, 20000),
    proven: proven(raw, from),
    bulk: header("list-id") !== "" || header("list-unsubscribe") !== "",
    // RFC 3834, and what common mail systems add to an automatic answer.
    automatic: (header("auto-submitted") !== "" && header("auto-submitted").toLowerCase() !== "no") ||
      header("x-autoreply") !== "" || header("x-autorespond") !== "" ||
      /^(auto_reply|bulk|junk)$/i.test(header("precedence")) || envelope.from === "",
    spam: /^yes/i.test(header("x-spam-flag")),
  };
}
