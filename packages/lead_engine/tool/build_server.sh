#!/usr/bin/env bash
# Builds what the function supabase/functions/leads needs: the rules as JavaScript.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:-$here/../../supabase/functions/leads/built}"
mkdir -p "$out"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cd "$here/web"
dart compile js -O2 --no-source-maps -o "$work/engine.js" leads.dart > /dev/null
{ echo "// Built by packages/lead_engine/tool/build_server.sh. Do not edit."; cat "$work/engine.js"; } > "$out/engine.js"
