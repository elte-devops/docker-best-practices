#!/bin/sh
# Integration check for a Linux Docker runner. Use disposable, uniquely named projects.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
# Rootless pasta can skip ports in the host ephemeral range.
free_port() {
    python3 - <<'PYTHON'
import random
import socket

with socket.socket() as sock:
    for port in random.sample(range(18000, 28000), 50):
        try:
            sock.bind(("127.0.0.1", port))
        except OSError:
            continue
        print(port)
        break
    else:
        raise SystemExit("No free loopback port")
PYTHON
}
export BIND_IP=127.0.0.1 WEB_PORT
WEB_PORT=$(free_port)
unset COMPOSE_FILE COMPOSE_PROJECT_NAME POSTGRES_PASSWORD APP_PASSWORD
project="iigtest$(openssl rand -hex 8)"
# CI can scan exported images without granting the scanner the Docker socket.
scan_images() {
    [ "${SCAN:-0}" = 1 ] || return 0
    images=$(docker compose config --images)
    for image in $images; do
        echo "Scanning $image"
        docker image save -o "$tmp/scan/image.tar" "$image"
        docker run --rm -v "$tmp/scan:/scan:ro" -v "$tmp/cache:/root/.cache/trivy" \
            aquasec/trivy:0.77.0 image --input /scan/image.tar --no-progress \
            --scanners vuln --severity HIGH,CRITICAL
    done
}
cleanup() {
    for name in python-postgres static-website batch-job; do
        if [ -f "$tmp/$name/compose.yaml" ]; then
            (cd "$tmp/$name" && docker compose -p "$project-$name" down -v --rmi local) || :
        fi
    done
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 1' INT TERM
# Copy only the published inputs, even when testing in a working project.
mkdir -p "$tmp/python-postgres" "$tmp/static-website/site" "$tmp/batch-job"
(cd examples/python-postgres && cp Dockerfile Dockerfile.db .dockerignore compose.yaml app.py init.sql requirements.txt setup.sh backup.sh check-restore.sh "$tmp/python-postgres/")
(cd examples/static-website && cp Dockerfile .dockerignore compose.yaml "$tmp/static-website/")
cp examples/static-website/site/index.html "$tmp/static-website/site/"
(cd examples/batch-job && cp Dockerfile .dockerignore compose.yaml input.ppm "$tmp/batch-job/")

if [ "${SCAN:-0}" = 1 ]; then
    mkdir "$tmp/scan" "$tmp/cache"
    docker run --rm -v "$PWD:/src:ro" aquasec/trivy:0.77.0 fs \
        --scanners secret --exit-code 1 --no-progress /src
fi

cd "$tmp/python-postgres"
export COMPOSE_PROJECT_NAME="$project-python-postgres"
if docker compose config -q 2>/dev/null; then echo 'Missing passwords should fail'; exit 1; fi
./setup.sh
if ./setup.sh 2>/dev/null; then echo 'Overwrote .env'; exit 1; fi
test "$(stat -c %a .env)" = 600
docker compose config -q
docker compose up -d --wait --wait-timeout 90 --build
url() { printf 'http://%s/' "$(docker compose port "$1" "$2")"; }
test "$(curl --retry 5 --retry-connrefused -fsS "$(url app 8000)")" = 'Hello from PostgreSQL!'
test "$(docker inspect --format '{{.HostConfig.ReadonlyRootfs}}' "$(docker compose ps -q app)")" = true
test -z "$(docker port "$(docker compose ps -q db)")"
docker compose exec -T app sh -c 'test "$(id -u)" != 0 && test ! -e /app/.env && test -z "$POSTGRES_PASSWORD"'
docker compose exec -T app /venv/bin/python - <<'PY'
import psycopg
with psycopg.connect() as db:
    assert db.execute("SELECT current_user, current_setting('is_superuser')").fetchone() == ("app", "off")
    try:
        db.execute("DELETE FROM greetings")
    except psycopg.errors.InsufficientPrivilege:
        pass
    else:
        raise AssertionError("App can delete data")
PY
docker compose exec -T db psql -U postgres -d appdb -v ON_ERROR_STOP=1 \
    -c "UPDATE greetings SET message = 'Still here' WHERE id = 1"
dump=$(BACKUP_DIR="$tmp/backups" ./backup.sh)
test "$(stat -c %a "$dump")" = 600
restored=$(./check-restore.sh "$dump")
echo "$restored" | grep -F 'Still here'
test -z "$(docker compose exec -T db psql -U postgres -At -c "SELECT datname FROM pg_database WHERE datname LIKE 'restore_check_%'")"
docker compose down
docker compose up -d --wait --wait-timeout 90
test "$(curl --retry 5 --retry-connrefused -fsS "$(url app 8000)")" = 'Still here'

scan_images

cd "$tmp/static-website"
export COMPOSE_PROJECT_NAME="$project-static-website"
WEB_PORT=$(free_port)
docker compose config -q
docker compose up -d --build --wait --wait-timeout 60
curl --retry 5 --retry-connrefused -fsS "$(url web 8080)" | grep -F 'Your website is running.'
echo 'Updated site' > site/index.html
test "$(curl --retry 5 --retry-connrefused -fsS "$(url web 8080)")" = 'Updated site'

scan_images

cd "$tmp/batch-job"
export COMPOSE_PROJECT_NAME="$project-batch-job"
mkdir work
docker compose config -q
docker compose build
docker compose run --rm -T worker
test -s work/output.png
docker compose run --rm -T worker identify -format '%m %wx%h' output.png | grep -F 'PNG 240x240'
scan_images
echo 'All three examples passed.'
