export const icsTime = (at: string) => new Date(at).toISOString().replace(/[-:]|\.\d+/g, "");
export const icsText = (text: string) =>
  text.replace(/\\/g, "\\\\").replace(/\r\n?|\n/g, "\\n").replace(/([,;])/g, "\\$1");
/** A line of a calendar file holds at most 75 bytes. */
export function fold(line: string): string {
  const bytes = new TextEncoder();
  let out = "";
  let size = 0;
  for (const letter of line) {
    const more = bytes.encode(letter).length;
    if (size + more > 73) {
      out += "\r\n ";
      size = 1;
    }
    out += letter;
    size += more;
  }
  return out;
}
