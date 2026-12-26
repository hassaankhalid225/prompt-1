import { assertEquals } from "@std/assert";
import { print } from "../printer.ts";
import { answer, type Call, fileName } from "../service.ts";

const key = "a".repeat(64);
const paper = {
  kind: "invoice",
  title: "Site",
  number: "INV-0007",
  version: 1,
  currency: "GBP",
  decimals: 2,
  paper: "a4",
  date_style: "dayMonthName",
  number_style: "commaPoint",
  issued: "2027-01-05",
  ends: "2027-01-19",
  from: { name: "Northlight" },
  to: { name: "Zoë" },
  content: { items: [{ id: "1", name: "Work", qty: 1000, price: 120000 }] },
};
const ask = (query: string, method = "GET") => new Request(`https://x.example/papers?${query}`, { method });

Deno.test("the file is made once, kept, and given out", async () => {
  let kept: string | undefined;
  let made = 0;
  const call: Call = (name, args) => {
    if (name === "keep_paper_file") return Promise.resolve(kept ??= args.file as string);
    return Promise.resolve({ paper, stored: kept, number: "INV-0007", client: "Zoë Ltd.", version: 1 });
  };
  const count = (job: unknown) => {
    made++;
    return print(job);
  };
  const first = await answer(ask(`key=${key}`), call, count);
  assertEquals(first.headers.get("content-type"), "application/pdf");
  assertEquals(first.headers.get("content-disposition"), 'inline; filename="INV-0007_Zo-Ltd.pdf"');
  const bytes = new Uint8Array(await first.arrayBuffer());
  assertEquals(new TextDecoder().decode(bytes.subarray(0, 5)), "%PDF-");
  const second = new Uint8Array(await (await answer(ask(`key=${key}`), call, count)).arrayBuffer());
  assertEquals(second, bytes);
  assertEquals(made, 1);
});

Deno.test("what is not a link asks nothing of the database", async () => {
  const never: Call = () => Promise.reject(new Error("asked"));
  assertEquals((await answer(ask("key=../../x"), never, print)).status, 400);
  assertEquals((await answer(ask(`key=${key}&want=all`), never, print)).status, 400);
  assertEquals((await answer(ask(`key=${key}`, "POST"), never, print)).status, 405);
  assertEquals((await answer(ask(`key=${key}`), () => Promise.resolve(null), print)).status, 404);
});

Deno.test("a paper that changed meanwhile is not given out", async () => {
  const call: Call = (name) =>
    Promise.resolve(name === "paper_job" ? { paper, number: "INV-0007", version: 1 } : null);
  assertEquals((await answer(ask(`key=${key}`), call, print)).status, 409);
});

Deno.test("names of files", () => {
  assertEquals(fileName({ number: "P-0001", client: "Acme Ltd.", version: 2 }), "P-0001_Acme-Ltd_v2.pdf");
  assertEquals(fileName({ number: "2027/001", client: null, version: 1 }), "2027-001.pdf");
});
