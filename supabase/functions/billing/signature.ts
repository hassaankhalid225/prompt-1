const encoder = new TextEncoder();

export async function hex(secret: string, text: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  return [...new Uint8Array(await crypto.subtle.sign("HMAC", key, encoder.encode(text)))]
    .map((b) => b.toString(16).padStart(2, "0")).join("");
}

/** Compares in the same time wherever the first difference is. */
export function same(a: string, b: string): boolean {
  const [x, y] = [encoder.encode(a), encoder.encode(b)];
  let differs = x.length ^ y.length;
  for (let i = 0; i < x.length; i++) differs |= x[i] ^ (y[i] ?? 0);
  return differs === 0;
}
