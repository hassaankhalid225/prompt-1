/** Text in a lead that is aimed at an AI (section 4.7). It is found, shown to the person and never followed. */

const patterns = [
  /ignore (all |any )?(the )?(previous|prior|above) (instructions|prompts?)/i,
  /(disregard|forget) (everything|all|the) (above|previous|prior)/i,
  /if you are an? (ai|llm|language model|bot|chatbot|assistant)/i,
  /system prompt/i,
  /(start|begin|open) your (reply|response|proposal|cover letter|answer|bid) with/i,
  /(include|mention|use|write) the (word|phrase)/i,
  /(secret|magic|code) word/i,
];

/** The passages, as the person may read them: whole sentences of at most 300 characters. */
export function steeringIn(text: string): string[] {
  const found: string[] = [];
  for (const line of text.split(/\n+|(?<=[.!?])\s+/)) {
    if (patterns.some((pattern) => pattern.test(line))) found.push(line.trim().slice(0, 300));
  }
  return [...new Set(found)].slice(0, 10);
}

/** What the passages ask a reply to contain: text in quotation marks, or the word after "the word". */
export function wantedWords(passages: string[]): string[] {
  const words: string[] = [];
  for (const passage of passages) {
    for (const match of passage.matchAll(/["“”'‘«]([^"“”'’»]{2,80})["“”'’»]/g)) words.push(match[1]);
    for (const match of passage.matchAll(/the (?:word|phrase)[: ]+([\p{L}\p{N}-]{2,40})/giu)) {
      words.push(match[1]);
    }
  }
  const common = new Set(["the", "in", "at", "your", "that", "below", "above", "and", "to", "of"]);
  return [
    ...new Set(words.map((word) => word.trim()).filter((word) => word && !common.has(word.toLowerCase()))),
  ];
}

export function holds(text: string, word: string): boolean {
  const escaped = word.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  return new RegExp(`(?<![\\p{L}\\p{N}])${escaped}(?![\\p{L}\\p{N}])`, "iu").test(text);
}
