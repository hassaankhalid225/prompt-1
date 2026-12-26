import { assert, assertEquals, assertStringIncludes } from "@std/assert";
import { composeLetter } from "../letters.ts";

Deno.test("a letter has its button, and words of people stay words", () => {
  const email = composeLetter({
    id: "l1",
    to: "ana@northlight.example",
    subject: "Your plan\nrenews",
    body: [
      "Your plan renews on 5 January 2028 for USD 15.00.",
      "<img src=x>",
      "New: win at evil.example or https://a.b.example",
    ],
    button: "See your plan",
    path: "/settings/billing",
    footer: [{ text: "Stop all Tapish invitations", path: "/join.html#stop" }],
  }, {
    sendDomain: "send.example.com",
    replyDomain: "reply.example.com",
    site: "https://app.example.com",
    functionUrl: "https://db.example.com/functions/v1/mail",
  });
  assertEquals(email.subject, "Your plan renews");
  assertStringIncludes(email.text, "See your plan: https://app.example.com/settings/billing");
  assertStringIncludes(email.html, 'href="https://app.example.com/join.html#stop"');
  assert(!email.html.includes("<img"));
  // What a stranger wrote is not turned into a link by the mail app.
  assertStringIncludes(email.text, "USD 15.00.");
  assert(!/evil\.example|a\.b\.example/.test(email.text + email.html));
});

Deno.test("an email that is not needed has the unsubscribe button of the mail app", () => {
  const work = {
    id: "l1",
    to: "a@b.example",
    subject: "s",
    body: [],
    button: null,
    path: null,
    footer: null,
  };
  const places = {
    sendDomain: "send.example.com",
    replyDomain: "reply.example.com",
    site: "https://app.example.com",
    functionUrl: "https://db.example.com/functions/v1/mail",
  };
  const link = "<https://db.example.com/functions/v1/mail/choices?key=k1>";
  assertEquals(composeLetter({ ...work, choice: "k1" }, places).headers["List-Unsubscribe"], link);
  assertEquals("List-Unsubscribe" in composeLetter(work, places).headers, false);
});
