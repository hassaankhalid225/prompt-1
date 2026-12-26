/**
 * Writes an unexpected error to the log and tells the staff panel: the kind and the place in the
 * code, never the words of the error, which can hold a customer's text.
 */
export async function note(
  error: unknown,
  from: string,
  tell: (name: string, args: Record<string, unknown>) => Promise<unknown>,
): Promise<void> {
  console.error(error instanceof Error ? error.message : "error");
  await tell("server_problem", problemOf(error, from)).catch(() => {});
}

export function problemOf(
  error: unknown,
  from: string,
): { kind: string; place: string } {
  if (!(error instanceof Error)) return { kind: "Error", place: from };
  // Our own calls say which function of the database failed, and how.
  const call = /^(\w+: \d{3})( \w+)?$/.exec(error.message.trim());
  const at = /([\w-]+\.ts):(\d+)/.exec(
    (error.stack ?? "").split("\n").slice(1).join("\n"),
  );
  return {
    kind: call ? call[0].trim() : error.name,
    place: at ? `${from}/${at[1]}:${at[2]}` : from,
  };
}

/** Calls a function of the database with the secret key of the project and returns its answer. */
export const caller =
  (url: string, secret: string, ask: typeof fetch = fetch) =>
  async (name: string, args: Record<string, unknown>): Promise<unknown> => {
    const response = await ask(`${url}/rest/v1/rpc/${name}`, {
      method: "POST",
      headers: {
        apikey: secret,
        ...(secret.startsWith("sb_") ? {} : { authorization: `Bearer ${secret}` }),
        "content-type": "application/json",
      },
      body: JSON.stringify(args),
    });
    const text = await response.text();
    // The answer can hold a text of a customer, so only its code goes into the message.
    if (!response.ok) {
      throw new Error(`${name}: ${response.status} ${/"code":\s*"(\w+)"/.exec(text)?.[1] ?? ""}`);
    }
    return text === "" ? null : JSON.parse(text);
  };
