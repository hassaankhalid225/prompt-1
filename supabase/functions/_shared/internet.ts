// Requests to addresses that a customer entered.

/** The parts of the network that a test replaces. */
export interface Net {
  resolve(host: string, kind: "A" | "AAAA"): Promise<string[]>;
  open(ip: string, host: string): Promise<Deno.Conn>;
}

export const four = (ip: string): number[] | null => {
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
