#!/usr/bin/env bash
# Applies every migration to an EMPTY, throwaway Postgres database and checks the access rules.
# Never point this at a real Supabase project.
# Usage: DATABASE_URL=postgres://postgres:postgres@localhost:5432/postgres supabase/tests/run.sh
set -euo pipefail
: "${DATABASE_URL:?Set DATABASE_URL to an empty test database}"
case "$DATABASE_URL" in
  *supabase.co*|*supabase.com*) echo "Refusing to run against Supabase." >&2; exit 1 ;;
esac

cd "$(dirname "$0")"
run() { PGOPTIONS="-c client_min_messages=warning" psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -qAt -f "$1"; }

run setup.sql
for migration in ../migrations/*.sql; do
  run "$migration" || { echo "Migration failed: $migration" >&2; exit 1; }
done
run access.sql | grep '^ok:'
