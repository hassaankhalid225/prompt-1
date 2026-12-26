// A Cloudflare Email Worker: takes the mail that arrives at the reply domain,
// reads it, and hands it to the Edge Function "mail". It keeps nothing.
//
// Setup is in README.md. Settings: FUNCTION_URL (…/functions/v1/mail/inbound)
// and the secret MAIL_INBOUND_SECRET, the same as in the Edge Function.
import PostalMime from "postal-mime";

const encoder = new TextEncoder();

/** Words of a quoted earlier email stay: the app folds them. */
export function toReport(mail, envelope) {
  const header = (name) => mail.headers.find((h) => h.key === name)?.value ?? "";
  const plain = mail.text?.trim() || (mail.html ?? "")
    .replace(/<(style|script)[\s\S]*?<\/\1>/gi, "").replace(/<(br|\/p|\/div)[^>]*>/gi, "\n")
    .replace(/<[^>]+>/g, "").replace(/&nbsp;/g, " ").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&amp;/g, "&").trim();
  return {
    id: mail.messageId || `${envelope.from}-${mail.date ?? ""}`,
    header: mail.messageId ?? "",
    to: envelope.to,
    from: mail.from?.address || envelope.from,
    name: mail.from?.name ?? "",
    subject: mail.subject ?? "",
    text: plain.slice(0, 20000),
    // RFC 3834, and what common mail systems add to an automatic answer.
    automatic: (header("auto-submitted") !== "" && header("auto-submitted").toLowerCase() !== "no") ||
      header("x-autoreply") !== "" || header("x-autorespond") !== "" ||
      /^(auto_reply|bulk|junk)$/i.test(header("precedence")) || envelope.from === "",
    spam: /^yes/i.test(header("x-spam-flag")),
  };
}

export default {
  async email(message, env) {
    const mail = await PostalMime.parse(message.raw);
    const body = JSON.stringify(toReport(mail, { from: message.from, to: message.to }));
    const at = `${Math.floor(Date.now() / 1000)}`;
    const key = await crypto.subtle.importKey("raw", encoder.encode(env.MAIL_INBOUND_SECRET), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
    const signature = [...new Uint8Array(await crypto.subtle.sign("HMAC", key, encoder.encode(`${at}.${body}`)))]
      .map((b) => b.toString(16).padStart(2, "0")).join("");
    const response = await fetch(env.FUNCTION_URL, {
      method: "POST",
      headers: { "content-type": "application/json", "x-mail-timestamp": at, "x-mail-signature": signature },
      body,
    });
    if (response.status === 404) message.setReject("This address does not exist.");
    // An error makes the other server try again later.
    else if (!response.ok) throw new Error(`function: ${response.status}`);
  },
};
