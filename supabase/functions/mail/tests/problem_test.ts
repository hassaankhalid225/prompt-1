import { assertEquals } from "@std/assert";
import { note, problemOf } from "../../_shared/problem.ts";

Deno.test("a report has the kind and the place, never the words", () => {
  const { kind, place } = problemOf(new TypeError("Mia owes 300"), "mail");
  assertEquals(kind, "TypeError");
  assertEquals(/^mail\/problem_test\.ts:\d+$/.test(place), true);
  assertEquals(
    problemOf(new Error("claim_mail: 500 23505"), "mail").kind,
    "claim_mail: 500 23505",
  );
  assertEquals(problemOf("words", "mail"), { kind: "Error", place: "mail" });
});

Deno.test("a report that does not get through stops nothing", async () => {
  await note(
    new Error("x"),
    "mail",
    () => Promise.reject(new Error("no connection")),
  );
});
