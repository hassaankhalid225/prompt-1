#!/usr/bin/env bash
# Puts a backup of tool/backup.sh into a database that has the tables but no data: a new Supabase
# project after `tool/deploy.js --only=database --no-backup`, or the local one after a reset.
#
#   BACKUP_PASSWORD=... tool/restore.sh <file> <address of the database>
#
# The address: Supabase, Connect, Direct connection (postgresql://…). Needs psql and gpg. It refuses
# when accounts are there, so it cannot overwrite a server in use.
set -euo pipefail
file="$(realpath "${1:?Which file?}")"; to="${2:?Which database?}"
: "${BACKUP_PASSWORD:?Set BACKUP_PASSWORD first}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
chmod 700 "$work"
gpg --batch --quiet --decrypt --pinentry-mode loopback --passphrase-fd 3 "$file" 3<<<"$BACKUP_PASSWORD" | tar -xz -C "$work"
ask() { psql "$to" -X -At -v ON_ERROR_STOP=1 -c "$1"; }
[ "$(ask 'select count(*) from auth.users')" = 0 ] || { echo "This database has accounts. Nothing was changed." >&2; exit 1; }
has="$(ask 'select max(version) from supabase_migrations.schema_migrations')"
[ "$has" = "$(cat "$work/version")" ] || { echo "The backup is of version $(cat "$work/version"), the database of $has. Check out the matching version first." >&2; exit 1; }
# Rows that the migrations wrote are in the backup too. Timers stop meanwhile, and no rule runs twice.
{
  echo "begin;"
  echo "set session_replication_role = replica;"
  grep -oE '^COPY "?[a-z_]+"?\."?[a-zA-Z0-9_]+"?' "$work/data.sql" | sed 's/^COPY //' | grep -vE '^"?(auth|storage)"?\."?(schema_migrations|migrations)' | sed 's/.*/delete from &;/'
  sed -E '/^COPY "?(auth|storage)"?\."?(schema_migrations|migrations)"? /,/^\\\.$/d; /^SET transaction_timeout/d' "$work/data.sql"
  echo "commit;"
} > "$work/all.sql"
psql "$to" -X -q -v ON_ERROR_STOP=1 -f "$work/all.sql" > /dev/null
echo "Restored: $(ask 'select count(*) from auth.users') accounts, $(ask 'select count(*) from public.workspaces') workspaces."
