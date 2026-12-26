import { assertEquals } from "@std/assert";
import { ask, fromHimalayas, fromJobicy, fromRemoteOk, mended, named, plain, runBoards } from "../boards.ts";

const jobicy = {
  id: 7,
  url: "https://jobicy.com/jobs/7-flutter-developer",
  jobTitle: "Flutter Developer &amp; more",
  companyName: "Northwind",
  jobIndustry: ["Programming"],
  jobType: ["Contract"],
  jobGeo: "Europe",
  jobDescription: "<p>Build an <b>app</b>.</p><ul><li>One</li><li>Two</li></ul><script>alert(1)</script>",
  pubDate: "2026-12-26T05:21:34+00:00",
  expiryDate: "2027-01-25T23:59:59+00:00",
  salaryMin: 40,
  salaryMax: 60.5,
  salaryCurrency: "USD",
  salaryPeriod: "hourly",
};
const himalayas = {
  title: "Flutter Engineer",
  companyName: "Alpine",
  employmentType: "Contractor",
  minSalary: null,
  maxSalary: 90000,
  salaryPeriod: "annual",
  currency: "JPY",
  locationRestrictions: ["Spain", "Portugal"],
  categories: ["Mobile-Development"],
  description: "<p>Work</p>",
  pubDate: 1798268709,
  expiryDate: 1803452708,
  applicationLink: "https://himalayas.app/companies/alpine/jobs/flutter-engineer?utm_source=api",
  guid: "https://himalayas.app/companies/alpine/jobs/flutter-engineer",
};
const remoteOk = {
  id: "9",
  url: "https://remoteOK.com/remote-jobs/9",
  position: "Designer",
  company: "Sea",
  tags: ["contract", "figma"],
  description: "<p>Itâ\u0080\u0099s open</p>",
  date: "2026-12-25T02:40:23+00:00",
  location: "Worldwide",
  salary_min: 0,
  salary_max: 0,
};

Deno.test("each board is read into the same shape", () => {
  const a = fromJobicy(jobicy)!;
  assertEquals([a.key, a.title, a.contract, a.apply_url], [
    "7",
    "Flutter Developer & more",
    true,
    jobicy.url,
  ]);
  assertEquals(a.pay, { min_minor: 4000, max_minor: 6050, currency: "USD", per: "hour" });
  assertEquals(a.description, "Build an app.\n\n• One\n• Two");
  const b = fromHimalayas(himalayas)!;
  assertEquals([b.key, b.url, b.apply_url], [
    "/companies/alpine/jobs/flutter-engineer",
    himalayas.guid,
    himalayas.applicationLink,
  ]);
  assertEquals([b.pay, b.place, b.tags], [
    { max_minor: 90000, currency: "JPY", per: "year" },
    "Spain, Portugal",
    ["Mobile Development"],
  ]);
  const c = fromRemoteOk(remoteOk)!;
  assertEquals([c.contract, c.pay, c.description, c.expires_at], [true, null, "It’s open", null]);
});

Deno.test("a link to somewhere else is not taken", () => {
  assertEquals(fromJobicy({ ...jobicy, url: "https://evil.example/jobicy.com" }), null);
  assertEquals(fromJobicy({ ...jobicy, url: "javascript:alert(1)" }), null);
  assertEquals(
    fromHimalayas({ ...himalayas, applicationLink: "https://evil.example/" })!.apply_url,
    himalayas.guid,
  );
  assertEquals(fromRemoteOk({ ...remoteOk, url: "http://remoteok.com/1" }), null);
  assertEquals(fromRemoteOk({ last_updated: 1, legal: "API Terms" }), null);
});

Deno.test("words come out of HTML without hidden signs", () => {
  assertEquals(plain("a&nbsp;b &#x2019; &unknown; c\u202e"), "a b ’ &unknown; c");
  assertEquals(mended("Zürich Ã¼ber"), "Zürich über");
});

Deno.test("only the three boards can be named", () => {
  assertEquals(named("RemoteOK, jobicy upwork"), ["jobicy", "remoteok"]);
  assertEquals(named(undefined), []);
});

const board = (pages: Record<string, unknown>) => {
  const asked: string[] = [];
  const answer = (url: string | URL | Request) => {
    asked.push(String(url));
    const found = Object.entries(pages).find(([part]) => String(url).includes(part));
    return Promise.resolve(
      found
        ? typeof found[1] === "number" ? new Response("", { status: found[1] }) : Response.json(found[1])
        : Response.json({ jobs: [] }),
    );
  };
  return { asked, fetch: answer as typeof fetch };
};

Deno.test("pages are followed and closed listings are named", async () => {
  const j = board({
    "status?ids=5,6": { jobs: [{ id: 5, status: "closed" }, { id: 6, status: "unknown" }] },
    "cursor=x%2By": { jobs: [{ ...jobicy, id: 8 }], nextCursor: null },
    "count=100": { jobs: [jobicy], nextCursor: "x+y" },
  });
  const one = await ask("jobicy", ["5", "6", "7"], { fetch: j.fetch, agent: "t" });
  assertEquals([one.listings.map((l) => l.key), one.closed, j.asked.length], [["7", "8"], ["5"], 3]);
  const h = board({ "page=1": { jobs: [himalayas] }, "/companies/old/jobs/x": 410 });
  const two = await ask("himalayas", ["/companies/old/jobs/x", "https://evil"], {
    fetch: h.fetch,
    agent: "t",
  });
  assertEquals([two.listings.length, two.closed, h.asked.length], [1, ["/companies/old/jobs/x"], 3]);
});

Deno.test("a board in trouble does not stop the searches", async () => {
  const calls: [string, Record<string, unknown>][] = [];
  let left = 1;
  const result = await runBoards(
    (name, args) => {
      calls.push([name, args]);
      return Promise.resolve(
        name === "board_work"
          ? [{ board: "remoteok", open: [] }]
          : name === "search_work" && left-- > 0
          ? { search: "s", to: "t", currency: "USD", listings: [{ listing: "l", lead: { title: "x" } }] }
          : null,
      );
    },
    (work) => ({ score: work.currency === "USD" ? 61 : 0 }),
    { enabled: ["remoteok"], fetch: board({ remoteok: 503 }).fetch, agent: "t" },
  );
  assertEquals(result, { boards: 1, searches: 1 });
  assertEquals(calls.find(([n]) => n === "board_take")![1].problem, "status 503");
  assertEquals(calls.find(([n]) => n === "search_done")![1].scores, [{ listing: "l", score: 61 }]);
});
