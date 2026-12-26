const encoder = new TextEncoder();

async function hmac(secret: Uint8Array<ArrayBuffer>, text: string): Promise<Uint8Array> {
  const key = await crypto.subtle.importKey("raw", secret, { name: "HMAC", hash: "SHA-256" }, false, [
    "sign",
  ]);
  return new Uint8Array(await crypto.subtle.sign("HMAC", key, encoder.encode(text)));
}

/** Compares in the same time wherever the first difference is. */
export function same(a: string, b: string): boolean {
  const [x, y] = [encoder.encode(a), encoder.encode(b)];
  let differs = x.length ^ y.length;
  for (let i = 0; i < x.length; i++) differs |= x[i] ^ (y[i] ?? 0);
  return differs === 0;
}

const fresh = (seconds: string | null, now: number) =>
  seconds !== null && /^\d+$/.test(seconds) && Math.abs(now / 1000 - Number(seconds)) < 300;

/** https://docs.svix.com/receiving/verifying-payloads/how-manual */
export async function isFromResend(
  headers: Headers,
  body: string,
  secret: string,
  now = Date.now(),
): Promise<boolean> {
  const id = headers.get("svix-id");
  const at = headers.get("svix-timestamp");
  if (!id || !fresh(at, now)) return false;
  let raw: Uint8Array<ArrayBuffer>;
  try {
    raw = Uint8Array.from(atob(secret.replace(/^whsec_/, "")), (c) => c.charCodeAt(0));
  } catch {
    return false;
  }
  const wanted = btoa(String.fromCharCode(...await hmac(raw, `${id}.${at}.${body}`)));
  return (headers.get("svix-signature") ?? "").split(" ").some((s) =>
    s.startsWith("v1,") && same(s.slice(3), wanted)
  );
}

/** What supabase/email-worker signs. */
export async function isFromWorker(
  headers: Headers,
  body: string,
  secret: string,
  now = Date.now(),
): Promise<boolean> {
  const at = headers.get("x-mail-timestamp");
  if (!fresh(at, now)) return false;
  const wanted = [...await hmac(encoder.encode(secret), `${at}.${body}`)]
    .map((b) => b.toString(16).padStart(2, "0")).join("");
  return same(headers.get("x-mail-signature") ?? "", wanted);
}
