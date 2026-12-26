/**
 * Push to a browser without a service in between: RFC 8291 (the message is encrypted for the browser)
 * and RFC 8292 (the request says who we are). The push service sees neither words nor address.
 */
const bytes = new TextEncoder();
type Bytes = Uint8Array<ArrayBuffer>;

export function un64(text: string): Bytes {
  const plain = atob(text.replace(/-/g, "+").replace(/_/g, "/"));
  return Uint8Array.from(plain, (c) => c.charCodeAt(0));
}

export function to64(data: Uint8Array): string {
  return btoa(String.fromCharCode(...data)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

const joined = (...parts: Uint8Array[]): Bytes => {
  const all = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
  let at = 0;
  for (const part of parts) {
    all.set(part, at);
    at += part.length;
  }
  return all;
};

async function derived(secret: Bytes, salt: Bytes, info: Uint8Array, length: number): Promise<Bytes> {
  const key = await crypto.subtle.importKey("raw", secret, "HKDF", false, ["deriveBits"]);
  return new Uint8Array(
    await crypto.subtle.deriveBits(
      { name: "HKDF", hash: "SHA-256", salt, info: info as Bytes },
      key,
      length * 8,
    ),
  );
}

const curve = { name: "ECDH", namedCurve: "P-256" };

/** `ours` and `salt` are given by the test with the example of the standard only. */
export async function encrypted(
  text: string,
  p256dh: string,
  auth: string,
  ours?: CryptoKeyPair,
  salt: Bytes = crypto.getRandomValues(new Uint8Array(16)),
): Promise<Bytes> {
  const theirs = un64(p256dh);
  const pair = ours ?? await crypto.subtle.generateKey(curve, true, ["deriveBits"]) as CryptoKeyPair;
  const mine = new Uint8Array(await crypto.subtle.exportKey("raw", pair.publicKey));
  const their = await crypto.subtle.importKey("raw", theirs, curve, false, []);
  const shared = new Uint8Array(
    await crypto.subtle.deriveBits({ name: "ECDH", public: their }, pair.privateKey, 256),
  );
  const start = await derived(
    shared,
    un64(auth),
    joined(bytes.encode("WebPush: info\0"), theirs, mine),
    32,
  );
  const key = await derived(start, salt, bytes.encode("Content-Encoding: aes128gcm\0"), 16);
  const nonce = await derived(start, salt, bytes.encode("Content-Encoding: nonce\0"), 12);
  const box = await crypto.subtle.encrypt(
    { name: "AES-GCM", iv: nonce },
    await crypto.subtle.importKey("raw", key, "AES-GCM", false, ["encrypt"]),
    joined(bytes.encode(text), new Uint8Array([2])),
  );
  return joined(salt, new Uint8Array([0, 0, 16, 0, mine.length]), mine, new Uint8Array(box));
}

export interface Vapid {
  publicKey: string;
  privateKey: string;
  /** An address where the push service can reach us. */
  subject: string;
}

export async function token(vapid: Vapid, audience: string, now = Date.now()): Promise<string> {
  const point = un64(vapid.publicKey);
  const key = await crypto.subtle.importKey(
    "jwk",
    {
      kty: "EC",
      crv: "P-256",
      x: to64(point.slice(1, 33)),
      y: to64(point.slice(33)),
      d: vapid.privateKey,
    },
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
  const part = (value: unknown) => to64(bytes.encode(JSON.stringify(value)));
  const said = `${part({ typ: "JWT", alg: "ES256" })}.${
    part({ aud: audience, exp: Math.floor(now / 1000) + 12 * 3600, sub: vapid.subject })
  }`;
  const sign = await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, key, bytes.encode(said));
  return `${said}.${to64(new Uint8Array(sign))}`;
}

export async function newKeys(): Promise<{ publicKey: string; privateKey: string }> {
  const pair = await crypto.subtle.generateKey(curve, true, ["deriveBits"]) as CryptoKeyPair;
  return {
    publicKey: to64(new Uint8Array(await crypto.subtle.exportKey("raw", pair.publicKey))),
    privateKey: (await crypto.subtle.exportKey("jwk", pair.privateKey)).d!,
  };
}
