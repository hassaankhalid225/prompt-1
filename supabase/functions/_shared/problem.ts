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

/** A caller with the secret key of the project, for functions without one of their own. */
export const caller =
  (url: string, secret: string) => async (name: string, args: Record<string, unknown>) => {
    const response = await fetch(`${url}/rest/v1/rpc/${name}`, {
      method: "POST",
      headers: {
        apikey: secret,
        ...(secret.startsWith("sb_") ? {} : { authorization: `Bearer ${secret}` }),
        "content-type": "application/json",
      },
      body: JSON.stringify(args),
    });
    await response.body?.cancel();
  };
