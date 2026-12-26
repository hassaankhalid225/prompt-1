import { note } from "../_shared/problem.ts";
import { print } from "./printer.ts";
import { answer, type Call } from "./service.ts";

const env = (name: string) => Deno.env.get(name) || undefined;
const url = env("SUPABASE_URL") ?? "";
const keys = env("SUPABASE_SECRET_KEYS");
const secret = (keys ? (JSON.parse(keys) as Record<string, string>).default : undefined) ??
  env("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const call: Call = async (name, args) => {
  const response = await fetch(`${url}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: {
      apikey: secret,
      ...(secret.startsWith("sb_") ? {} : { authorization: `Bearer ${secret}` }),
      "content-type": "application/json",
    },
    body: JSON.stringify(args),
  });
  // The answer can hold a paper, so only the status goes into the message.
  if (!response.ok) {
    await response.body?.cancel();
    throw new Error(`${name}: ${response.status}`);
  }
  const text = await response.text();
  return text === "" ? null : JSON.parse(text);
};

Deno.serve(async (request) => {
  try {
    return await answer(request, call, print);
  } catch (error) {
    await note(error, "papers", call);
    return Response.json({ error: "server" }, { status: 500 });
  }
});
