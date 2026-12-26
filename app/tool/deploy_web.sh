#!/usr/bin/env bash
# Builds the web app and puts it on Vercel, project "tapish" or VERCEL_PROJECT.
# Extra arguments go to the build, such as --dart-define=SUPABASE_URL=...
# Without them the site has the demo only. Needs VERCEL_TOKEN.
# The files are sent from a folder outside Git, so no commit data (names,
# email addresses) goes with them.
set -euo pipefail
cd "$(dirname "$0")/.."
export VERCEL_TELEMETRY_DISABLED=1
: "${VERCEL_TOKEN:?Set VERCEL_TOKEN first}"
rm -rf build/web
flutter build web --release --wasm --no-web-resources-cdn "$@"
site=$(mktemp -d)
trap 'rm -rf "$site"' EXIT
cp -r build/web/. "$site"
# The pages for people without an account (stop.html, book.html) ask the same server.
value() { for a in "${args[@]}"; do case "$a" in --dart-define="$1"=*) echo "${a#*=*=}" ;; esac; done; }
args=("$@")
# Which version is online, for tool/rollback.js.
printf '{"commit":"%s"}\n' "$(git rev-parse HEAD)" > "$site/build.json"
printf 'window.tapishServer = { url: "%s", key: "%s" };\n' "$(value SUPABASE_URL)" "$(value SUPABASE_PUBLISHABLE_KEY)" > "$site/public/server.js"
# The pages may talk to our own server and to nobody else.
server=$(value SUPABASE_URL)
sed -i "s#connect-src 'self' blob: https: wss:#connect-src 'self' blob:${server:+ $server ${server/https:/wss:}}#" "$site/vercel.json"
cd "$site"
npx --yes vercel@latest link --yes --project "${VERCEL_PROJECT:-tapish}"
made="$(npx --yes vercel@latest deploy --prod --yes | tee /dev/stderr | grep -oE '[a-z0-9-]+\.vercel\.app' | head -1)"
[ -n "$made" ] || { echo "Vercel named no deployment." >&2; exit 1; }
# After a rollback Vercel keeps the old version online until a new one is promoted.
said="$(npx --yes vercel@latest promote "$made" --yes 2>&1)" || case "$said" in
  *"already the current"*) ;;
  *) echo "$said" >&2; exit 1 ;;
esac
