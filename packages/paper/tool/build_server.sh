#!/usr/bin/env bash
# Builds what the function supabase/functions/papers needs: the printer as
# JavaScript, and its two fonts as text, so that they are part of the function.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:-$here/../../supabase/functions/papers/built}"
mkdir -p "$out"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cd "$here/web"
dart compile js -O2 --no-source-maps -o "$work/paper.js" paper.dart > /dev/null
{ echo "// Built by packages/paper/tool/build_server.sh. Do not edit."; cat "$work/paper.js"; } > "$out/paper.js"
fonts="$here/../../app/assets/fonts"
{
  echo "// Built by packages/paper/tool/build_server.sh. Do not edit. Noto Sans, SIL Open Font License."
  echo "export const regular = \"$(base64 -w0 "$fonts/NotoSans-Regular.ttf")\";"
  echo "export const bold = \"$(base64 -w0 "$fonts/NotoSans-Bold.ttf")\";"
} > "$out/fonts.ts"
