// Makes the pair of keys for push in browsers: `deno run make_keys.ts`. No account is needed.
import { newKeys } from "./webpush.ts";

const { publicKey, privateKey } = await newKeys();
console.log(`VAPID_PUBLIC_KEY=${publicKey}\nVAPID_PRIVATE_KEY=${privateKey}`);
