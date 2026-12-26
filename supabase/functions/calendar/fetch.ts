import { four, isPublic, type Net, six } from "../_shared/internet.ts";

export interface Got {
  problem?: "private" | "connect" | "timeout" | "answer" | "gone" | "big";
  /** Null when it is the same as at the last reading. */
  body?: string | null;
  mark?: string;
}

const join = (parts: Uint8Array[]) => {
  const all = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
  let at = 0;
  for (const part of parts) {
    all.set(part, at);
    at += part.length;
  }
  return all;
};

/** The body of an answer that came in pieces. */
export function unchunk(bytes: Uint8Array): Uint8Array {
  const parts: Uint8Array[] = [];
  let at = 0;
  while (at < bytes.length) {
    const end = bytes.indexOf(10, at);
    if (end < 0) break;
    const line = new TextDecoder().decode(bytes.subarray(at, Math.min(end, at + 100)));
    const size = parseInt(/^[0-9a-f]{1,8}(?=[;\s]|$)/i.exec(line)?.[0] ?? "0", 16);
    if (!size) break;
    parts.push(bytes.subarray(end + 1, end + 1 + size));
    at = end + 1 + size + 2;
  }
  return join(parts);
}

/**
 * Reads a file from an address that a customer entered. Every address behind the name must be
 * public and the connection goes to the one that was checked, for each redirect again.
 */
export const reader =
  (net: Net, { limit = 20_000, most = 5_000_000, allowed = isPublic } = {}) =>
  async (address: string, mark?: string | null): Promise<Got> => {
    const open = new Set<Deno.Conn>();
    let late = false;

    async function once(url: URL): Promise<Got & { to?: string }> {
      if (url.protocol !== "https:" || url.port !== "" || url.username || url.password) {
        return { problem: "answer" };
      }
      const host = url.hostname.replace(/^\[|\]$/g, "");
      let ips = [host];
      if (!four(host) && !six(host)) {
        const found = await Promise.allSettled([net.resolve(host, "A"), net.resolve(host, "AAAA")]);
        ips = found.flatMap((f) => f.status === "fulfilled" ? f.value : []);
        if (!ips.length) return { problem: "connect" };
      }
      if (!ips.every(allowed)) return { problem: "private" };
      const conn = await net.open(ips[0], host);
      open.add(conn);
      if (late) return { problem: "timeout" };
      const lines = [
        `GET ${url.pathname}${url.search} HTTP/1.1`,
        `host: ${url.host}`,
        "user-agent: Tapish-Calendar",
        "accept: text/calendar, */*;q=0.5",
        ...(mark ? [`if-none-match: ${mark.replace(/[\r\n]/g, "")}`] : []),
        "connection: close",
      ];
      const request = new TextEncoder().encode(lines.join("\r\n") + "\r\n\r\n");
      for (let at = 0; at < request.length;) at += await conn.write(request.subarray(at));

      const parts: Uint8Array[] = [];
      const buffer = new Uint8Array(65536);
      let size = 0;
      while (true) {
        let n: number | null;
        try {
          n = await conn.read(buffer);
        } catch (error) {
          // Some servers end a connection without the closing words of TLS.
          if (!size) throw error;
          n = null;
        }
        if (n === null) break;
        size += n;
        if (size > most) return { problem: "big" };
        parts.push(buffer.slice(0, n));
      }
      const all = join(parts);
      // The head is plain letters, so its length in letters is its length in bytes.
      const text = new TextDecoder("latin1").decode(all.subarray(0, 65536));
      const end = text.indexOf("\r\n\r\n");
      const code = Number(/^HTTP\/1\.[01] (\d{3})/.exec(text)?.[1]);
      if (end < 0 || !code) return { problem: "answer" };
      const head = text.slice(0, end);
      const line = (name: string) => new RegExp(`\\r\\n${name}:[ \\t]*([^\\r]*)`, "i").exec(head)?.[1].trim();
      if (code === 304) return { body: null, mark: mark ?? undefined };
      if ([301, 302, 303, 307, 308].includes(code)) return { to: line("location") ?? "" };
      if ([401, 403, 404, 410].includes(code)) return { problem: "gone" };
      if (code !== 200) return { problem: "answer" };
      const raw = all.subarray(end + 4);
      const length = Number(line("content-length") ?? NaN);
      // Half a calendar would free times that are taken.
      if (raw.length < length) return { problem: "connect" };
      const chunked = /chunked/i.test(line("transfer-encoding") ?? "");
      if (
        chunked && !/\r\n0\r\n(.*\r\n)*\r\n$/.test("\r\n" + new TextDecoder("latin1").decode(raw.slice(-200)))
      ) {
        return { problem: "connect" };
      }
      return {
        body: new TextDecoder().decode(chunked ? unchunk(raw) : raw),
        mark: line("etag")?.replaceAll("\0", "").slice(0, 200),
      };
    }

    let timer: ReturnType<typeof setTimeout> | undefined;
    const work = (async (): Promise<Got> => {
      let url = new URL(address);
      for (let hops = 0; hops < 4; hops++) {
        const { to, ...got } = await once(url);
        if (to === undefined) return got;
        url = new URL(to, url);
      }
      return { problem: "answer" };
    })().catch((): Got => ({ problem: "connect" }));
    const got = await Promise.race([
      work,
      new Promise<Got>((done) => {
        timer = setTimeout(() => {
          late = true;
          done({ problem: "timeout" });
        }, limit);
      }),
    ]);
    clearTimeout(timer);
    for (const conn of open) {
      try {
        conn.close();
      } catch {
        // The other side was faster.
      }
    }
    return got;
  };
