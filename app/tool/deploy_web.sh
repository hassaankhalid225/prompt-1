#!/usr/bin/env bash
# Builds the web app and puts it on Vercel, project "tapish".
# Extra arguments go to the build, such as --dart-define=SUPABASE_URL=...
# Without them the site has the demo only. Needs VERCEL_TOKEN.
# The files are sent from a folder outside Git, so no commit data (names,
# email addresses) goes with them.
set -euo pipefail
cd "$(dirname "$0")/.."
export VERCEL_TELEMETRY_DISABLED=1
: "${VERCEL_TOKEN:?Set VERCEL_TOKEN first}"
rm -rf build/web
flutter build web --release --no-web-resources-cdn "$@"
site=$(mktemp -d)
trap 'rm -rf "$site"' EXIT
cp -r build/web/. "$site"
cd "$site"
npx --yes vercel@latest link --yes --project tapish
npx --yes vercel@latest deploy --prod --yes
