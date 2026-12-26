import { assert, assertEquals, assertStringIncludes } from "@std/assert";
import { composeLetter } from "../letters.ts";

Deno.test("a letter has its button, and words of people stay words", () => {
  const email = composeLetter({
    id: "l1",
    to: "ana@northlight.example",
    subject: "Your plan\nrenews",
    body: ["Your plan renews on 5 January 2028.", "<img src=x>"],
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
});
