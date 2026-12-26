#!/usr/bin/env bash
# Saves the data of a server into one encrypted file: accounts, workspaces, settings and the list of
# stored files. Which tables there are is in supabase/migrations, so only the data is saved.
#
#   BACKUP_PASSWORD=... tool/backup.sh --remote=<project id>     needs SUPABASE_ACCESS_TOKEN
#   BACKUP_PASSWORD=... tool/backup.sh --local                   the local Supabase
#
# Needs Docker, gpg. The file goes to BACKUP_DIR (default: backups, never committed).
# Open and restore: tool/restore.sh, docs/OPERATIONS.md.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${BACKUP_PASSWORD:?Set BACKUP_PASSWORD first}"
from="${1:?Say --remote=<project id> or --local}"
flag=(); [ "$from" = --local ] || flag=("$from")
dir="${BACKUP_DIR:-backups}"
mkdir -p "$dir"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
chmod 700 "$work"
sb() { npx --yes supabase@3.8.0 "$@"; }
sb db dump "${flag[@]}" --data-only --use-copy --schema auth,public,private,storage -f "$work/data.sql"
# The dump must hold all of it, or it is no backup.
for table in auth.users public.workspaces private.server_settings supabase_migrations; do
  [ "$table" = supabase_migrations ] && continue
  grep -qE "^COPY \"?${table%.*}\"?\.\"?${table#*.}\"? " "$work/data.sql" || { echo "The dump has no $table. No backup was made." >&2; exit 1; }
done
grep -q "PostgreSQL database dump complete" "$work/data.sql" || { echo "The dump is not whole. No backup was made." >&2; exit 1; }
ls supabase/migrations | tail -1 | cut -d_ -f1 > "$work/version"
name="$dir/tapish-$(date -u +%Y%m%d-%H%M%S).tar.gz.gpg"
tar -C "$work" -czf - data.sql version | gpg --batch --quiet --symmetric --cipher-algo AES256 --pinentry-mode loopback --passphrase-fd 3 -o "$name" 3<<<"$BACKUP_PASSWORD"
echo "Saved: $name ($(du -h "$name" | cut -f1))"
