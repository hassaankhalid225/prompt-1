import { assertEquals } from "@std/assert";
import "../../leads/built/engine.js";
import { firstSender, intake, intakeKey, marketplaceOf } from "../intake.ts";

Deno.test("an address of a workspace is told from a reply address", () => {
  assertEquals(intakeKey("leads-ab12@in.example.com"), "ab12");
  assertEquals(intakeKey("r-ab12@in.example.com"), null);
});

Deno.test("marketplaces are known by the address, with the names of the app", () => {
  const siteOf = (globalThis as unknown as { siteOf: (link: string) => string }).siteOf;
  for (const host of ["upwork.com", "e.fiverr.com", "malt.fr", "guru.com", "workana.com", "contra.com"]) {
    assertEquals(marketplaceOf(`x@${host}`), siteOf(`https://${host}/`));
  }
  assertEquals([marketplaceOf("x@notupwork.com"), marketplaceOf("x@upwork.com.evil.example")], ["", ""]);
});

Deno.test("the first sender of a forwarded email", () => {
  const gmail =
    "Looks good\n\n---------- Forwarded message ---------\nFrom: Kim Lee <Kim@k.example>\nDate: Mon\nSubject: Logo\nTo: <me@x.example>\n\nWe need a logo.\nBudget: $500";
  assertEquals(firstSender(gmail), {
    first: { email: "kim@k.example", name: "Kim Lee" },
    text: "Looks good\n\nWe need a logo.\nBudget: $500",
  });
  const apple = "Begin forwarded message:\n\nFrom: kim@k.example\nSubject: Logo\n\nHello";
  assertEquals(firstSender(apple), { first: { email: "kim@k.example", name: "" }, text: "Hello" });
  assertEquals(firstSender("From: x@y.example\nHello").first, null);
});

Deno.test("only a clear yes counts", () => {
  const { mail } = intake({ id: "1", from: "a@b.example", text: "Hi", proven: "true" }, "k");
  assertEquals([mail.proven, mail.first, mail.marketplace], [false, null, ""]);
});

Deno.test("words that are made to keep the server busy are read as fast as others", () => {
  const begun = performance.now();
  for (
    const text of [
      "-".repeat(1_000_000),
      "- ".repeat(500_000) + "x",
      "-- fwd --\nFrom: " + "a@".repeat(400_000),
      "-- fwd --\nFrom: " + "a.".repeat(400_000) + "@",
      "-- fwd --\n" + " ".repeat(800_000) + "From: x",
      ("-- a" + "-".repeat(150) + "x\n").repeat(5000),
    ]
  ) intake({ id: "1", from: "a@b.example", text }, "k");
  const took = performance.now() - begun;
  if (took > 500) throw new Error(`took ${Math.round(took)} ms`);
});
