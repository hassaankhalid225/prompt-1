# Connect Zapier, Make or another tool with webhooks
group: account
open: /settings/api | Open API and webhooks | manage
open: /settings/capture/webhook | Open inbound webhook | manage
related: how-to-use-the-api, api-keys-and-webhooks, ways-to-bring-leads-in

Tapish has no app of its own in Zapier or Make. The connection is made with webhooks, which both can send and receive. Their buttons may have other names than here, and some of these steps may need a paid plan there.

## Send leads into Tapish
1. In Tapish open [[settings]], [[waysTitle]], [[waysHook]] and press [[hookNew]]. Copy the address and the token.
2. Most tools cannot sign a request. Then switch off [[hookSigned]] for this endpoint. The token is now the only check, so keep it private.
3. In the other tool add a step that sends a web request. In Zapier this is “Webhooks by Zapier” with “Custom Request”, in Make it is “HTTP” with “Make a request”.
4. Choose the method POST and the address from step 1. Add the header `Authorization` with `Bearer`, a space and the token, and the header `Content-Type` with `application/json`.
5. Send this body, with the fields of your tool in place of the examples:

```
{
  "idempotency_key": "the record number in your tool",
  "title": "Website redesign",
  "description": "We need a new shop by March.",
  "client": {"name": "Dana Ortiz", "email": "dana@example.com"},
  "budget": {"amount": 3000, "currency": "USD"}
}
```

6. Send a test. The lead appears in your list.

The `idempotency_key` must be different for every lead. The same lead sent twice is then added once.

For a lead that came without a signature, Tapish prepares and sends nothing by itself.

## Send events from Tapish
1. In the other tool add a trigger that waits for a web request. In Zapier this is “Webhooks by Zapier” with “Catch Hook”, in Make it is “Webhooks” with “Custom webhook”. Copy the address it gives you, and keep it private too.
2. In Tapish open [[settings]], [[apiTitle]] and press [[apiHookNew]] under [[apiHooks]]. Paste the address and tick the events.
3. Press [[apiHookTest]]. The other tool shows the test event.

If the tool can run code, let it check the signature. “How to use the API” says how.
