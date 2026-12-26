import { four, internet, isPublic, type Net, six } from "../_shared/internet.ts";

export { internet, isPublic, type Net, six };

/** What came of one request. Without a [code] there was no answer, and [problem] says why. */
export interface Sent {
  code?: number;
  reply?: string;
  problem?: "address" | "private" | "connect" | "timeout" | "answer";
}
export type Post = (address: string, body: string, headers: Record<string, string>) => Promise<Sent>;

const encoder = new TextEncoder();

/** Tapish-Signature: t={time},v1={HMAC-SHA256 of "{time}.{body}"}, one v1 for each valid secret. */
export async function signed(secrets: string[], body: string, time: number): Promise<string> {
  const marks = await Promise.all(secrets.map(async (secret) => {
    const key = await crypto.subtle.importKey(
      "raw",
      encoder.encode(secret),
      { name: "HMAC", hash: "SHA-256" },
      false,
      ["sign"],
    );
    const mark = await crypto.subtle.sign("HMAC", key, encoder.encode(`${time}.${body}`));
    return "v1=" + [...new Uint8Array(mark)].map((b) => b.toString(16).padStart(2, "0")).join("");
  }));
  return [`t=${time}`, ...marks].join(",");
}

async function talk(conn: Deno.Conn, request: Uint8Array): Promise<Sent> {
  for (let at = 0; at < request.length;) at += await conn.write(request.subarray(at));
  const parts: number[] = [];
  const buffer = new Uint8Array(4096);
  let text = "";
  // The start of the answer is enough. The rest is never read.
  while (parts.length < 16384) {
    let n: number | null;
    try {
      n = await conn.read(buffer);
    } catch (error) {
      // Some servers end a connection without the closing words of TLS.
      if (parts.length === 0) throw error;
      n = null;
    }
    if (n === null) break;
    parts.push(...buffer.subarray(0, n));
    text = new TextDecoder().decode(new Uint8Array(parts));
    const end = text.indexOf("\r\n\r\n");
    if (end < 0) continue;
    const length = /\r\ncontent-length:\s*(\d+)/i.exec(text.slice(0, end));
    if (length && encoder.encode(text.slice(end + 4)).length >= Number(length[1])) break;
    if (/\r\ntransfer-encoding:\s*chunked/i.test(text.slice(0, end)) && text.endsWith("0\r\n\r\n")) break;
  }
  const code = /^HTTP\/1\.[01] (\d{3})/.exec(text);
  if (!code) return { problem: "answer" };
  const start = text.indexOf("\r\n\r\n");
  let reply = start < 0 ? "" : text.slice(start + 4);
  if (start > 0 && /\r\ntransfer-encoding:\s*chunked/i.test(text.slice(0, start))) {
    reply = reply.replace(/(^|\r\n)[0-9a-f]+(;[^\r\n]*)?\r\n/gi, "");
  }
  return {
    code: Number(code[1]),
    // deno-lint-ignore no-control-regex
    reply: reply.replace(/[\u0000-\u0008\u000b-\u001f\ufffd]/g, "").slice(0, 2000),
  };
}

/**
 * Posts to an address that a customer entered. Every address behind the name must be public, and
 * the connection goes to exactly the one that was checked, so a name that changes in between
 * reaches nothing inside. A redirect is an answer like any other and is not followed.
 */
export const poster =
  (net: Net, { limit = 10_000, allowed = isPublic } = {}): Post => async (address, body, headers) => {
    let url: URL;
    try {
      url = new URL(address);
    } catch {
      return { problem: "address" };
    }
    if (url.protocol !== "https:" || url.port !== "" || url.username || url.password) {
      return { problem: "address" };
    }
    const literal = url.hostname.replace(/^\[|\]$/g, "");
    let conn: Deno.Conn | undefined;
    let late = false;
    let timer: ReturnType<typeof setTimeout> | undefined;
    const work = (async (): Promise<Sent> => {
      let ips: string[];
      if (four(literal) || six(literal)) ips = [literal];
      else {
        const found = await Promise.allSettled([net.resolve(literal, "A"), net.resolve(literal, "AAAA")]);
        ips = found.flatMap((f) => f.status === "fulfilled" ? f.value : []);
        if (!ips.length) return { problem: "connect" };
      }
      if (!ips.every(allowed)) return { problem: "private" };
      conn = await net.open(ips[0], literal);
      if (late) {
        conn.close();
        return { problem: "timeout" };
      }
      const bytes = encoder.encode(body);
      const lines = Object.entries({
        host: url.host,
        ...headers,
        "content-length": String(bytes.length),
        connection: "close",
      }).map(([name, value]) => `${name}: ${value.replace(/[\r\n]/g, " ")}`);
      const head = encoder.encode(
        `POST ${url.pathname}${url.search} HTTP/1.1\r\n${lines.join("\r\n")}\r\n\r\n`,
      );
      const request = new Uint8Array(head.length + bytes.length);
      request.set(head);
      request.set(bytes, head.length);
      return await talk(conn, request);
    })().catch((): Sent => ({ problem: "connect" }));
    const result = await Promise.race([
      work,
      new Promise<Sent>((done) => {
        timer = setTimeout(() => {
          late = true;
          done({ problem: "timeout" });
        }, limit);
      }),
    ]);
    clearTimeout(timer);
    try {
      conn?.close();
    } catch {
      // The other side was faster.
    }
    return result;
  };
