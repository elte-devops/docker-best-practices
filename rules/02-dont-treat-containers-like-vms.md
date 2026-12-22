# Don't treat a container like a virtual machine

[← Back to the index](../README.md)

> **Rule:** don't log into a running container to change it. Change the
> Dockerfile or `compose.yaml` instead, and recreate the container.

## What this looks like

**Don't:**

- `docker compose exec app bash`, then edit code or config with `vi`, install a
  tool, or restart the app by hand.
- copy files into a running container with `docker cp` to "fix" it.
- run a container with `command: sleep infinity` and use it as a remote shell
  where you do your work.
- run `composer install`, `npm ci` or `pip install` in the running container to
  update dependencies, even into a bind-mounted folder
  ([see below](#but-i-install-into-a-bind-mounted-folder)).
- keep important data in the container's own filesystem (outside a volume).

**Do:**

| Instead of… | do this |
|---|---|
| editing code inside the container | edit it in your project directory, then `docker compose up -d --build` |
| editing config inside the container | edit a file in a read-only mounted directory and reload the app. Use `docker compose up -d` for Compose changes |
| installing a tool to use it once | add it to the Dockerfile, or use a separate tool container |
| running a task by hand in a shell | `docker compose run --rm app <command>` |
| reading log files inside the container | `docker compose logs -f app` |
| keeping data inside the container | a named volume (see [Files and permissions](../guide/03-files-and-permissions.md)) |

## Why

- **Your changes disappear on recreation.** A restart keeps the container's
  files. Replacing the container discards changes outside mounts.
  [See what survives](../guide/05-backups-and-recovery.md#what-survives).
- **Nobody can reproduce it.** What runs no longer matches what is in git.
- **It looks like an intrusion.** An interactive shell, new tools or changed
  programs inside a running container are exactly what an attacker does after
  breaking in, so security monitoring pays attention to them.

`docker compose exec` is fine for **looking** (checking a file, running a quick
query, debugging). Just don't use it to **change** things you want to keep.

## "But I install into a bind-mounted folder"

A common variant: the code directory is bind-mounted into the container, and
updates run `composer install`, `npm ci` or `pip install --target` **inside the
running container**, writing `vendor/` or `node_modules/` into the mounted
project folder.

This may not trigger the same alerts as installing into the container itself.
Files in a bind mount aren't part of the container's own filesystem, so some
checks don't see them. **That is a blind spot, not a safe pattern.** It is still
installing at runtime and changing a running container, and it has extra
problems:

- **The container can rewrite its own code.** If an attacker gets in, they can
  change `vendor/` or `node_modules/` (or your source files), and the change
  stays on disk, survives restarts and runs again every time.
- **Your dependencies are invisible to image scanning.** They are not in the
  image, so vulnerability reports about your image don't cover them (see
  [Keep your image scannable](09-keep-your-image-scannable.md)).
- **Updates happen on a live app.** While the install runs, the app works with a
  half-updated set of dependencies.

**Do:** install dependencies **at build time** and copy your code into the image.
A multi-stage Dockerfile can leave build tools behind. This PHP illustration
assumes your project builds assets in `public/build`. Adapt extensions, build
scripts and paths for your framework. Before using `COPY . .`, [exclude secrets](07-secrets.md)
and local dependencies like `vendor/` and `node_modules/` in `.dockerignore`.

```dockerfile
# 1. Build frontend assets
FROM node:24-alpine AS assets
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# 2. Install PHP dependencies
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --prefer-dist --no-interaction

# 3. Final image: only what the app needs to run
FROM php:8.4-fpm-alpine
WORKDIR /var/www/html
COPY . .
COPY --from=vendor /app/vendor ./vendor
# Commit package-lock.json and scan the frontend dependencies separately.
# Adapt the path to where your frontend build puts its output.
COPY --from=assets /app/public/build ./public/build
```

An update is then `git pull && docker compose up -d --build`: a new image is
built while the old container keeps running, then swapped in.

> **Development is different.** On your own machine, or on a dedicated
> development server, bind-mounting the code and running `npm ci` inside the
> container is a normal workflow. Keep that in a separate file
> (e.g. `compose.dev.yaml`, used with `docker compose -f compose.yaml -f compose.dev.yaml up`)
> so the server runs the immutable version.

## Limit changes with a read-only filesystem

`read_only: true` blocks writes to the container's root filesystem. This
makes it harder to overwrite code or leave unwanted programs behind.
A compromised app can still use installed tools and writable storage.

This **excerpt** shows where a PHP app might write. Merge it with your
service settings, create the config file first, and check storage ownership.

```yaml
services:
  app:
    build: .
    read_only: true
    tmpfs:
      - /tmp:rw,noexec,nosuid,size=64m
    volumes:
      - app-data:/var/www/html/storage
      - ./config/app.ini:/usr/local/etc/php/conf.d/app.ini:ro

volumes:
  app-data:
```

How the pieces fit together:

| Where | Writable? | Executable? | Use it for |
|---|---|---|---|
| The image (code, dependencies, programs) | **no** (`read_only: true`) | yes | everything that runs |
| `tmpfs` | yes, lost on restart | no direct execution with `noexec` | temporary files, caches, sockets |
| Named volume | yes, kept | usually yes, keep code out | uploads, database files, app storage |
| Bind mount | only if you leave out `:ro` | yes | config files, **always `:ro`** in production |

Things to know:

- `read_only: true` only protects the container's own filesystem. **Mounts are
  separate**: add `:ro` to every bind mount the app doesn't need to write, and
  never mount your code writable in production.
- `noexec` stops programs that were dropped into `/tmp` from running directly.
  An installed interpreter can still read a script there. Never run uploaded files.
- If the app fails with "Read-only file system", check the path in the error.
  Use a `tmpfs` for temporary files and a volume for data you need to keep.

Check the running [Python example](../examples/python-postgres/README.md)
with `docker inspect --format '{{.HostConfig.ReadonlyRootfs}}' "$(docker compose ps -q app)"`.
Expect `true`.
