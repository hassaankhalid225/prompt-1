import "./built/engine.js";

declare global {
  var readLead: (json: string) => string;
  var siteOf: (link: string) => string | null | undefined;
}

export interface Read {
  facts: Record<string, unknown>;
  score: number;
}

let countries: Record<string, string> | undefined;

/** The English name of every country with its code, as the app has them. */
function places(): Record<string, string> {
  if (countries) return countries;
  countries = { usa: "US", uk: "GB", uae: "AE" };
  const names = new Intl.DisplayNames("en", { type: "region", fallback: "none" });
  const letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
  for (const a of letters) {
    for (const b of letters) {
      // Former codes, such as DD, have the name of the present one.
      if (new Intl.Locale(`und-${a}${b}`).region !== a + b) continue;
      const name = names.of(a + b);
      if (name && !/unknown|^pseudo/i.test(name)) countries[name.toLowerCase()] ??= a + b;
    }
  }
  return countries;
}

/** Reads and scores one lead with the same rules as the app (packages/lead_engine). */
export const read = (work: Record<string, unknown>): Read =>
  JSON.parse(globalThis.readLead(JSON.stringify({ ...work, countries: places() })));
