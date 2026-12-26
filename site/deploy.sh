#!/usr/bin/env bash
# Builds the public website and puts it on Vercel, project "tapish-website" or VERCEL_PROJECT.
# This publishes to the world, so it runs only with SITE_URL (its address) and APP_URL (the app).
#   SITE_URL=https://… APP_URL=https://… ACCOUNTS=true VERCEL_TOKEN=… site/deploy.sh
set -euo pipefail
cd "$(dirname "$0")"
: "${SITE_URL:?Set SITE_URL, the address of the website}" "${APP_URL:?Set APP_URL, the address of the app}" "${VERCEL_TOKEN:?Set VERCEL_TOKEN}"
[ "${DRAFTS:-}" != true ] || { echo "Drafts of legal pages are not published." >&2; exit 1; }
export VERCEL_TELEMETRY_DISABLED=1
node build.js
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r dist/. "$work"
cd "$work"
npx --yes vercel@latest link --yes --project "${VERCEL_PROJECT:-tapish-website}"
npx --yes vercel@latest deploy --prod --yes
