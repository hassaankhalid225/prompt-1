#!/usr/bin/env bash
# Applies every migration to a new, throwaway Postgres and runs the tests.
# Needs Postgres 16 or later. Touches no other database.
#
# With a command, runs that command instead of the tests, in the folder app, with
# psql pointed at the throwaway database:
#   supabase/tests/run.sh flutter test test_server
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
bin="$(ls -d /usr/lib/postgresql/*/bin | sort -V | tail -1)"
work="$(mktemp -d)"
as=()
if [ "$(id -u)" = 0 ]; then
  chown postgres "$work"
  as=(runuser -u postgres --)
fi
cleanup() {
  "${as[@]}" "$bin/pg_ctl" -D "$work/data" -m immediate stop >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT
cd "$work"
"${as[@]}" "$bin/initdb" -D "$work/data" -U postgres --auth trust --encoding UTF8 --locale C.UTF-8 >/dev/null
"${as[@]}" "$bin/pg_ctl" -D "$work/data" -o "-c listen_addresses='' -k $work" -w -l "$work/log" start >/dev/null
run() { "${as[@]}" "$bin/psql" -h "$work" -U postgres -d "$1" -X -q -v ON_ERROR_STOP=1 -At; }
run postgres < "$here/00_supabase_stub.sql"
# In one session, as `supabase db push` does it on a server.
cat "$here"/../migrations/*.sql | run postgres
run postgres < "$here/01_helpers.sql"
if [ $# -gt 0 ]; then
  chmod 755 "$work"
  cd "$here/../../app"
  PGHOST="$work" PGUSER=postgres PGDATABASE=postgres "$@"
  exit
fi
# Each test file gets its own copy.
cp "$here/../../packages/paper/test/amount_cases.json" "$work/cases.json"; chmod 644 "$work/cases.json"; export PAPER_CASES="$work/cases.json"
for file in "$here"/*_test.sql; do
  name="$(basename "$file" _test.sql)"
  echo "create database \"$name\" template postgres" | run template1
  run "$name" < "$file" 2>&1 | grep -v '^$' | sed 's/^NOTICE:  //' | tee "$work/out"
  echo "$(basename "$file"): $(grep -c '^ok: ' "$work/out") checks passed"
done
