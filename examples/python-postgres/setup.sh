#!/bin/sh
# Run once, from this example directory. Never replace existing credentials.
set -eu
umask 077
set -C
admin=$(openssl rand -hex 32)
app=$(openssl rand -hex 32)
printf 'POSTGRES_PASSWORD=%s\nAPP_PASSWORD=%s\n' "$admin" "$app" > .env
echo 'Created a private .env. Keep it with your project and out of Git.'
