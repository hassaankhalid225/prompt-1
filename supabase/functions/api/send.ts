/** What came of one request. Without a [code] there was no answer, and [problem] says why. */
export interface Sent {
  code?: number;
  reply?: string;
  problem?: "address" | "private" | "connect" | "timeout" | "answer";
}
export type Post = (address: string, body: string, headers: Record<string, string>) => Promise<Sent>;

/** The parts of the network that a test replaces. */
export interface Net {
  resolve(host: string, kind: "A" | "AAAA"): Promise<string[]>;
  open(ip: string, host: string): Promise<Deno.Conn>;
}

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

const four = (ip: string): number[] | null => {
  const parts = ip.split(".").map(Number);
  return parts.length === 4 && parts.every((n) => Number.isInteger(n) && n >= 0 && n < 256) ? parts : null;
};

/** The eight groups of an IPv6 address, or null. */
export function six(ip: string): number[] | null {
  let text = ip.replace(/^\[|\]$/g, "").toLowerCase();
  const last = /^(.*:)(\d+\.\d+\.\d+\.\d+)$/.exec(text);
  if (last) {
    const v4 = four(last[2]);
    if (!v4) return null;
    text = `${last[1]}${(v4[0] << 8 | v4[1]).toString(16)}:${(v4[2] << 8 | v4[3]).toString(16)}`;
  }
  const halves = text.split("::");
  if (halves.length > 2) return null;
  const [head, tail] = halves.map((half) => half === "" ? [] : half.split(":"));
  const missing = 8 - head.length - (tail?.length ?? 0);
  if (tail ? missing < 1 : missing !== 0) return null;
  const all = [...head, ...Array(tail ? missing : 0).fill("0"), ...(tail ?? [])];
  return all.every((g) => /^[0-9a-f]{1,4}$/.test(g)) ? all.map((g) => parseInt(g, 16)) : null;
}

/** Whether an address is on the public internet. What is not known counts as not public. */
export function isPublic(ip: string): boolean {
  const v4 = four(ip);
  if (v4) {
    const [a, b, c] = v4;
    return !(a === 0 || a === 10 || a === 127 || a >= 224 || a === 100 && b >= 64 && b < 128 ||
      a === 169 && b === 254 || a === 172 && b >= 16 && b < 32 || a === 192 && b === 168 ||
      a === 192 && b === 0 && (c === 0 || c === 2) || a === 192 && b === 88 && c === 99 ||
      a === 198 && (b === 18 || b === 19) || a === 198 && b === 51 && c === 100 ||
      a === 203 && b === 0 && c === 113);
  }
  const v6 = six(ip);
  if (!v6) return false;
  // Only global addresses, and of these none that holds an IPv4 address or is for examples.
  return v6[0] >= 0x2000 && v6[0] < 0x4000 && v6[0] !== 0x2002 && !(v6[0] === 0x2001 && v6[1] < 0x200) &&
    !(v6[0] === 0x2001 && v6[1] === 0xdb8) && !(v6[0] === 0x3fff && v6[1] < 0x1000);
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

export const internet: Net = {
  resolve: (host, kind) => Deno.resolveDns(host, kind),
  async open(ip, host) {
    const conn = await Deno.connect({ hostname: ip, port: 443 });
    try {
      return await Deno.startTls(conn, { hostname: host });
    } catch (error) {
      try {
        conn.close();
      } catch {
        // It is closed already.
      }
      throw error;
    }
  },
};
