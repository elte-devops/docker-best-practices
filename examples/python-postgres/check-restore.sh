#!/bin/sh
# Only use backups you trust. This test assumes the example's existing roles.
set -eu
file=${1:?Pass the path to your appdb dump}
test -r "$file"
test_db="restore_check_$$"
docker compose exec -T db createdb -U postgres "$test_db"
# Only drop a database this run created. The live appdb is never the target.
trap 'docker compose exec -T db dropdb -U postgres "$test_db"' EXIT
trap 'exit 1' INT TERM
docker compose exec -T db pg_restore -U postgres --exit-on-error -d "$test_db" < "$file"
docker compose exec -T db psql -U postgres -d "$test_db" -v ON_ERROR_STOP=1 \
    -c 'SET ROLE app; SELECT * FROM greetings;'
