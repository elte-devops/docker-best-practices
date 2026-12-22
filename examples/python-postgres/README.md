# A web app that reads from PostgreSQL

[← Guide](../../README.md) · [Compose file](compose.yaml) · [Dockerfile](Dockerfile)

Run these commands **in this directory** with Docker Compose, OpenSSL and curl.
Copy the whole directory, including hidden files, if you want your own project.
Use a new directory and Compose project name for each independent database.

## First start

```bash
./setup.sh
docker compose config -q
docker compose up -d --build --wait
curl -fsS http://127.0.0.1:8080/
```

Expect **Hello from PostgreSQL!** Run curl on the server. If port 8080 is
taken, add `WEB_PORT=18080` to `.env`, run the `up` command again and use
that port in curl. [Troubleshooting](../../guide/06-troubleshooting.md)

## What you just started

- [setup.sh](setup.sh) creates a private `.env` once. It refuses to overwrite an
  existing one. See [.env.example](.env.example) for the available settings.
- The [app build](Dockerfile) installs dependencies in a separate stage
  to keep build tools out of the running image. Waitress serves
  [the Python app](app.py) as a non-root user. The app reads
  one row and returns plain text. It opens a new connection per request so
  it can recover after a database restart.
- The [database build](Dockerfile.db) starts from official PostgreSQL 17
  on Alpine, applies system updates and uses Alpine's packaged `gosu`
  to switch users. Using `image: postgres:17` directly is fine for normal
  projects; `Dockerfile.db` is just an optional way to pull the latest Alpine
  OS and `gosu` security patches between official image rebuilds.
  PostgreSQL runs [init.sql](init.sql) **only on an empty volume**. It creates
  the greeting and a login called `app` with permission to read that table.
  The administrator password stays with the database service.
- Compose waits for the database to accept TCP connections. The app's
  `/health` check also reads the greeting, so bad credentials fail the check.
- Docker stores the database in `pgdata`. The app uses `db:5432` inside
  the project. Only the web port is published.

## Try changing the data

Use the database administrator account for this one demonstration:

```bash
docker compose exec db psql -U postgres -d appdb \
  -c "UPDATE greetings SET message = 'It survived!' WHERE id = 1"
docker compose down
docker compose up -d --wait
curl -fsS http://127.0.0.1:8080/
```

You should still see **It survived!** The containers were replaced and the
volume was reused. Now [make a backup and test it](../../guide/05-backups-and-recovery.md).

## Operate your copy

- After editing Python or requirements, run `docker compose up -d --build --wait`.
  If you add new source files, allow them in [.dockerignore](.dockerignore) too.
  If a dependency lacks Alpine (`musl`) wheels, switch the [Dockerfile](Dockerfile)
  to a Debian base such as `python:3.13-slim`.
  For security updates, run `docker compose build --pull --no-cache`,
  then `docker compose up -d --wait`. Check [dependency updates](../../rules/05-pin-and-update-images.md) too.
- Changing `.env` alone **cannot reset an existing database password**.
  See [password changes](../../rules/07-secrets.md#changing-a-database-password).
- Keep this demo on loopback. Before publishing a real app, follow
  [the proxy instructions](../../guide/04-ports-and-networking.md).
- Stop and remove the containers with `docker compose down`. Keep `.env`
  and the volume. Adding `-v` would erase this project's database.
