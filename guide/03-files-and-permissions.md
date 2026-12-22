# Files and permissions

[← Back to the index](../README.md)

## Volumes or bind mounts?

| | Named volume | Bind mount |
|---|---|---|
| Looks like | `pgdata:/var/lib/postgresql/data` | `./config:/app/config:ro` |
| Managed by | Docker | you (a normal directory) |
| Permission problems | often simpler | common in rootless mode |
| Use it for | **database and application data** | **config files and public static files**, read-only (`:ro`) |

Rule of thumb: **data the app writes → named volume. Files you write → bind mount, `:ro`.**

## Why do my files have strange owners?

In rootless mode, users inside the container map to other users on the host
(see [Your environment](01-your-environment.md#what-rootless-means-in-practice)):

- Files written by container `root` are owned by **you**. No problem.
- Files written by another container user (e.g. `postgres`, UID 999) are owned by
  a **large number** like `100998` on the host. This is normal and correct.

File permissions control whether you can read or edit a file. To delete it
you usually need write and search permission on the **containing directory**.
Ownership alone doesn't tell you what you can do. Check with `ls -ldn ./data`
and `ls -ln ./data`.

## Fix: a container user can't write to a bind mount

First check which path needs to be writable. For an application with a
non-root Dockerfile user, try `docker compose exec app id`. For an image
that switches users during startup, check its documentation. For example,
to look up the PostgreSQL account in the [database example](../examples/python-postgres/README.md):

```bash
docker compose run --rm --no-deps --entrypoint id db postgres
```

Use a named volume for databases when you can. Many database images set up
permissions at first start. A new named volume doesn't automatically grant
write access to every user. Check the image's instructions.

For a **new, empty** host directory, use the UID and GID from the image
(for example `70` on Alpine PostgreSQL or `999` on Debian PostgreSQL).
This command illustrates `999:999` — substitute the IDs you found above:

```bash
mkdir -m 700 ./data &&
docker run --rm --network none -v "$PWD/data:/data" alpine:3.23 chown 999:999 /data
```

The helper changes ownership within Docker's user mapping. Mount only that
directory. Don't recursively change existing data without understanding
what owns it and having a [backup](05-backups-and-recovery.md).
Check the service logs after starting it. [Avoid chmod 777](../rules/04-no-chmod-777.md).

## Fix: I can't delete files the container created

Stop the service and check the directory and its contents first. For a
dedicated **ordinary files** directory, you can give ownership back to
your host account through container UID 0. Only use this on your own files
after making a backup. **Don't do this on live database storage.**

```bash
docker run --rm --network none -v "$PWD/data:/data" alpine:3.23 chown -R 0:0 /data
```

Inspect the files again and delete only what you intended. For named
volumes, check `docker volume ls` and [what survives removal](05-backups-and-recovery.md#what-survives)
before deleting anything. Never use `down -v` as a routine restart.
