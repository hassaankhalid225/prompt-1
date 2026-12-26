# Mail that comes in

Replies arrive at `r…@{reply domain}`. Cloudflare Email Routing gives them to this worker, which
hands them to the Edge Function `mail`. Not deployed and not tried with real mail yet.

1. Add the reply domain to Cloudflare and turn on Email Routing for it.
2. Put the address of the function into `wrangler.toml`.
3. `npm install`, `npx wrangler secret put MAIL_INBOUND_SECRET`, `npm run deploy`.
4. In Email Routing, set the catch-all rule to "Send to a Worker" and choose `tapish-email`.
