const encoder = new TextEncoder();

/** Compares in the same time wherever the first difference is. */
export function same(a: string, b: string): boolean {
  const [x, y] = [encoder.encode(a), encoder.encode(b)];
  let differs = x.length ^ y.length;
  for (let i = 0; i < x.length; i++) differs |= x[i] ^ (y[i] ?? 0);
  return differs === 0;
}

/** HMAC-SHA256 of "{time}.{key}.{body}" in hexadecimal. */
export async function sign(secret: string, time: string, key: string, body: string): Promise<string> {
  const made = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    [
      "sign",
    ],
  );
  return [...new Uint8Array(await crypto.subtle.sign("HMAC", made, encoder.encode(`${time}.${key}.${body}`)))]
    .map((b) => b.toString(16).padStart(2, "0")).join("");
}

/** X-Tapish-Signature: t=1799064000,v1=... */
export async function isSigned(
  header: string | null,
  key: string,
  body: string,
  secret: string,
  now = Date.now(),
): Promise<boolean> {
  const parts = /^t=(\d{1,12}),v1=([0-9a-f]{64})$/i.exec((header ?? "").trim());
  if (!parts || Math.abs(now / 1000 - Number(parts[1])) > 300) return false;
  return same(parts[2].toLowerCase(), await sign(secret, parts[1], key, body));
}
