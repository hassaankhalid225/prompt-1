// A Cloudflare Email Worker: takes the mail that arrives at the reply domain,
// reads it, and hands it to the Edge Function "mail". It keeps nothing.
//
// Setup is in README.md. Settings: FUNCTION_URL (…/functions/v1/mail/inbound)
// and the secret MAIL_INBOUND_SECRET, the same as in the Edge Function.
import PostalMime from "postal-mime";
import { toReport } from "./report.js";

const encoder = new TextEncoder();

export default {
  async email(message, env) {
    const raw = await new Response(message.raw).arrayBuffer();
    const mail = await PostalMime.parse(raw);
    // The header is ASCII; other letters in it do not matter here.
    const head = new TextDecoder("latin1").decode(raw);
    const body = JSON.stringify(toReport(mail, { from: message.from, to: message.to }, head));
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
