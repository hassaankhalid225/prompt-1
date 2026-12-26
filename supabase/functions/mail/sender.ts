import type { Email } from "./compose.ts";

/** Hands an email to a mail service. Throws when the service did not take it. */
export interface MailSender {
  /** True when nothing leaves the server. */
  readonly simulated: boolean;
  send(email: Email): Promise<string>;
}

/** https://resend.com/docs/api-reference/emails/send-email */
export class ResendSender implements MailSender {
  readonly simulated = false;
  constructor(private readonly key: string, private readonly ask: typeof fetch = fetch) {}

  async send(email: Email): Promise<string> {
    const response = await this.ask("https://api.resend.com/emails", {
      method: "POST",
      signal: AbortSignal.timeout(15_000),
      headers: {
        authorization: `Bearer ${this.key}`,
        "content-type": "application/json",
        // The same email asked for twice within a day goes once.
        "idempotency-key": email.key,
        "user-agent": "app-server/1.0",
      },
      body: JSON.stringify({
        from: email.from,
        to: [email.to],
        ...(email.replyTo ? { reply_to: email.replyTo } : {}),
        subject: email.subject,
        text: email.text,
        html: email.html,
        headers: email.headers,
        ...(email.attachments ? { attachments: email.attachments } : {}),
      }),
    });
    // An answer can repeat the address, so only its code is kept.
    if (!response.ok) {
      await response.body?.cancel();
      throw new Error(`mail service: ${response.status}`);
    }
    return (await response.json() as { id: string }).id;
  }
}

/** For a server without a mail service. The app says that nothing was sent. */
export class NoSender implements MailSender {
  readonly simulated = true;
  send(email: Email): Promise<string> {
    return Promise.resolve(`simulated-${email.key}`);
  }
}
