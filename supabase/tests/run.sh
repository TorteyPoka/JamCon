#!/usr/bin/env bash
# Runs the database tests in a throwaway PostgreSQL server.
set -euo pipefail
cd "$(dirname "$0")/.."
bin=${PG_BIN:-$(ls -d /usr/lib/postgresql/*/bin | tail -1)}
dir=$(mktemp -d)
run() { if [ "$(id -u)" = 0 ]; then runuser -u postgres -- "$@"; else "$@"; fi; }
if [ "$(id -u)" = 0 ]; then chown postgres "$dir"; fi
trap 'run "$bin/pg_ctl" -D "$dir/data" -m immediate stop >/dev/null; rm -rf "$dir"' EXIT
run "$bin/initdb" -D "$dir/data" -U postgres -A trust >/dev/null
run "$bin/pg_ctl" -D "$dir/data" -o "-k $dir -c listen_addresses=" -l "$dir/log" -w start >/dev/null
sql() { "$bin/psql" -h "$dir" -U postgres -qAt -v ON_ERROR_STOP=1 "$@"; }
sql -f tests/stubs.sql
for file in migrations/*.sql; do
  case $file in *_schedules.sql) continue ;; esac # Needs Supabase's extensions.
  sql -f "$file"
done
sql -f tests/rules.sql 2>&1 | sed -n 's/.*NOTICE:  //p; /ERROR/p; /FAILED/p'
exit "${PIPESTATUS[0]}"
