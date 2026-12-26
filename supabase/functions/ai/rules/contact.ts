/** Contact details in text: taken out before it goes to the provider, and kept out of marketplace drafts. */

const email = /[A-Za-z0-9._%+-]{1,64}@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}/g;
const link = /(?:https?:\/\/|www\.)[^\s<>"]+/gi;
// A plus and 8 to 15 digits, or 9 to 15 digits in groups. An amount such as 1,200,000 has no such groups.
const phone =
  /(?<![\w.,$€£])(?:\+\d[\d\s().-]{6,18}\d|\(?\d{2,4}\)?[\s.-]\d{3,4}[\s.-]\d{3,4}(?:[\s.-]\d{2,4})?)(?![\w,])/g;
const street =
  /^(?=.*\d).*\b(?:street|avenue|road|boulevard|lane|drive|square|suite|str\.|straße|strasse|rue|calle|via|platz|plaza)\b.*$/gim;

export class Masked {
  private readonly values: Map<string, string>;
  private readonly counts: Record<string, number> = {};

  /** [known] are the pairs of an earlier part of the same answer. */
  constructor(known: [string, string][] = []) {
    this.values = new Map(known);
    for (const [name] of known) {
      const [, kind, n] = /^\[(\w+) (\d+)\]$/.exec(name)!;
      this.counts[kind] = Math.max(this.counts[kind] ?? 0, Number(n));
    }
  }

  get pairs(): [string, string][] {
    return [...this.values];
  }

  /** The text with "[email 1]" and the like in place of what could be recognised. */
  hide(text: string): string {
    const put = (kind: string) => (found: string) => {
      const known = [...this.values].find(([, value]) => value === found);
      if (known) return known[0];
      this.counts[kind] = (this.counts[kind] ?? 0) + 1;
      const name = `[${kind} ${this.counts[kind]}]`;
      this.values.set(name, found);
      return name;
    };
    return text.replace(email, put("email"))
      // Only short lines: a whole paragraph with the word "road" in it is no address.
      .replace(street, (line) => line.length <= 90 ? put("address")(line) : line)
      .replace(phone, put("phone"));
  }

  /** Puts the values back. A placeholder that is not known is removed. */
  show(text: string): string {
    return text.replace(/\s?\[(?:email|phone|address) \d+\]/g, (found) => {
      const value = this.values.get(found.trim());
      return value === undefined ? "" : found.replace(found.trim(), value);
    });
  }
}

const handle =
  /(?<![\w@])@[a-z0-9_.]{3,}|\b(?:whatsapp|telegram|skype|wechat|signal|discord|slack)\b.{0,20}?[:@+]\s?\S+|\b(?:contact|reach|message|write to|call|text|find|talk to) me (?:on|at|via|outside|off)\b/i;

/** Whether a text holds a way to talk outside the marketplace. */
export function hasContact(text: string): boolean {
  return [email, link, phone, handle].some((pattern) =>
    new RegExp(pattern.source, pattern.flags.replace("g", "")).test(text)
  );
}

/** The sentences of a text, each with the space after it, so that joined they are the text again. */
export function sentences(text: string): string[] {
  return text.match(/[^\n]*?(?:[.!?]+["')\]]*(?=\s|$)|\n|$)\s*/g)?.filter((s) => s !== "") ?? [];
}

export function withoutSentences(text: string, wrong: (sentence: string) => boolean): string {
  return sentences(text).filter((sentence) => !wrong(sentence)).join("").trim();
}
