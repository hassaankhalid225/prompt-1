import { assertEquals } from "@std/assert";
import { sampleDraft } from "../sample.ts";
import { onePassage } from "../rules/drafting.ts";

const file = new URL("./sample_cases.json", import.meta.url);

/** app/test/studio/sample_drafter_test.dart reads the same cases. UPDATE_CASES=1 writes what comes out now. */
Deno.test("the sample drafter gives the drafts of the shared cases", async () => {
  const cases = JSON.parse(await Deno.readTextFile(file));
  if (Deno.env.get("UPDATE_CASES")) {
    for (const one of cases) one.draft = sampleDraft(one.lead, one.facts, one.brief);
    await Deno.writeTextFile(file, JSON.stringify(cases, null, 2) + "\n");
  }
  for (const one of cases) assertEquals(sampleDraft(one.lead, one.facts, one.brief), one.draft, one.name);
});

Deno.test("a paragraph holds no empty line", () => {
  assertEquals(onePassage(" One.\n\n \nTwo.\nThree. "), "One.\nTwo.\nThree.");
});
