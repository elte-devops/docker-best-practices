# Secrets and passwords

[← Back to the index](../README.md)

Treat passwords, tokens, private keys and database dumps as sensitive.
If you shared one, [revoke or rotate it immediately](../guide/07-security-incidents.md).

## Start with a private .env

In [the Python example](../examples/python-postgres/README.md), run
`./setup.sh` once. It generates **two independent passwords** under
`umask 077`, so the file is private from the start. Check `ls -l .env`.
Expect `-rw-------`. For an existing file, use `chmod 600 .env`.

For your own project, generate a fresh value with `openssl rand -hex 32`.
Don't use example passwords. Use separate database connection settings
where possible. Special characters in a connection URL may need encoding.

Compose reads `.env` for substitution. Only pass each service the settings
it needs. This **excerpt** belongs under the app service:

```yaml
environment:
  PGHOST: db
  PGUSER: app
  PGPASSWORD: ${APP_PASSWORD:?Set APP_PASSWORD in .env}
```

The `:?` stops Compose if the value is missing or empty. Exported shell
variables can override `.env`. Run `docker compose config -q` to validate.
Plain `docker compose config` and `docker inspect` can display passwords.
Keep their output private. A `.env` file is plain text.

## Keep secrets out of Git and builds

- **.gitignore** keeps untracked files out of normal Git adds. Include
  `.env`, `.env.*`, `secrets/`, dump files and backup folders. Allow only a
  blank template with `!.env.example`. Check with `git check-ignore .env`.
  If `git ls-files .env` prints a path, the file is already tracked.
- **.dockerignore** controls which files are sent to the builder.
  The [example](../examples/python-postgres/.dockerignore) excludes everything
  except `app.py` and `requirements.txt`. Add the source files your own
  build needs. Use explicit `COPY` instructions.
- Don't put credentials in Dockerfile `ARG`, `ENV` or `COPY`. Secrets can
  survive in layers or build metadata. Use [build secrets](https://docs.docker.com/build/building/secrets/)
  for private package downloads.

## Changing a database password

The official PostgreSQL image uses its initialization settings **only on
an empty volume**. Editing `.env` won't change an existing login.
Never delete a volume to reset a password.

For the Python example, plan a brief interruption. Save the new random
password in your password manager. From the example directory run:

```bash
docker compose exec db psql -U postgres -d appdb
```

At the psql prompt, type `\password app` and enter the new password twice.
Type `\q` to exit. Update `APP_PASSWORD` in the private `.env`, then run
`docker compose up -d --wait` and try the web page. Use `\password postgres`
and `POSTGRES_PASSWORD` for the separate administrator login. Don't put
passwords directly into SQL commands or shell history.

## Optional file-based secrets

Some images can read a password from a mounted file. This keeps its value
out of the container configuration shown by `docker inspect`. In this
**standalone illustration**, first create a private `secrets/db_password.txt`
and exclude it from Git and builds. Grant access only to the service that
needs it. Check the image supports `_FILE` and can read the file.

```yaml
services:
  db:
    image: postgres:17
    environment:
      POSTGRES_PASSWORD_FILE: /run/secrets/db_password
    secrets:
      - db_password
    volumes:
      - pgdata:/var/lib/postgresql/data

secrets:
  db_password:
    file: ./secrets/db_password.txt
volumes:
  pgdata:
```

Use either `POSTGRES_PASSWORD_FILE` or `POSTGRES_PASSWORD` for that service.
Local Compose secrets still need a protected source file on disk. Because
Compose mounts that file as container `root` (UID 0), images like `postgres:17`
can read `_FILE` before switching users, whereas a non-root container
(`USER 1000`) may get `Permission denied` on a `chmod 600` host file.
