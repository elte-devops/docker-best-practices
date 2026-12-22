#!/bin/sh
# Run in the example directory. Print the path only after a successful dump.
set -eu
umask 077
dir="${BACKUP_DIR:-$HOME/backups}"
mkdir -p "$dir"
file=$(mktemp "$dir/appdb-$(date +%Y%m%d-%H%M%S)-XXXXXX.dump")
trap 'rm -f "$file"' EXIT
trap 'exit 1' INT TERM
docker compose exec -T db pg_dump -U postgres -Fc appdb > "$file"
docker compose exec -T db pg_restore --list < "$file" > /dev/null
trap - EXIT INT TERM
printf '%s\n' "$file"
