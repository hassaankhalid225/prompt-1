import { bold, regular } from "./built/fonts.ts";

declare global {
  var printPaper: (json: string, regular: Uint8Array, bold: Uint8Array) => Promise<Uint8Array<ArrayBuffer>>;
}

const bytes = (text: string) => Uint8Array.from(atob(text), (c) => c.charCodeAt(0));
let ready: Promise<{ regular: Uint8Array; bold: Uint8Array }> | undefined;

/** Draws a paper with the same code as the app (packages/paper). */
export async function print(job: unknown): Promise<Uint8Array<ArrayBuffer>> {
  ready ??= import("./built/paper.js").then(() => ({ regular: bytes(regular), bold: bytes(bold) }));
  const fonts = await ready;
  return await globalThis.printPaper(JSON.stringify(job), fonts.regular, fonts.bold);
}
