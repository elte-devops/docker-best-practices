# Build your image, don't install at runtime

[← Back to the index](../README.md)

> **Rule:** every program your container runs must already be in the image.
> Don't install or download software when the container starts.

## What this looks like

**Don't:** install packages every time the container starts:

```yaml
services:
  worker:
    image: alpine:3.23
    command: sh -c "apk add imagemagick && magick input.png output.jpg"
```

The same applies to `apt-get install`, `pip install`, `npm install`,
`curl … | sh`, downloading a binary with `wget`, or `git clone` + build in the
entrypoint or `command:`.

**Do** install ImageMagick in the [worker Dockerfile](../examples/batch-job/Dockerfile).
The [Compose file](../examples/batch-job/compose.yaml) mounts a sample input
read-only and gives the worker a separate output directory. In
[`examples/batch-job`](../examples/batch-job/README.md), try:

```bash
mkdir -p work
docker compose build
docker compose run --rm worker
docker compose run --rm worker identify output.png
```

Look for **PNG 240x240**. The result remains in `work/output.png` after
the worker is removed. The job even works with networking disabled because
everything it runs was installed at build time.

## Why it matters: a real case

A project on one of our servers ran short-lived containers that installed
ImageMagick and its dependencies with `apk` on every start, then processed some
images. In about seven minutes this produced **more than 800 critical security
alerts**.

It turned out to be completely legitimate. But from the outside it looked exactly
like an attack: **a container that runs programs which were not part of its
image** is the classic sign of an attacker downloading their tools. Our
monitoring is right to flag it, and every false alarm makes the real ones harder
to spot.

Besides security alerts, installing at runtime also:

- **slows down every start** and fails when the package mirror is down.
- **gives you different versions** on different days, so bugs are hard to reproduce.
- **hides software from vulnerability scanning**, because it isn't in the image.
  Your security report looks clean while vulnerable software runs (see
  [Keep your image scannable](09-keep-your-image-scannable.md)).

## The same idea for other languages

See the [Python Dockerfile](../examples/python-postgres/Dockerfile).
It installs requirements before copying the application so a code change
can reuse the dependency layer. For Node.js, use
`COPY package.json package-lock.json ./` then `RUN npm ci` in the Dockerfile.

## FAQ

**Can my app download data at runtime?** Yes. Datasets, images, documents, API
responses are fine. The rule is about **programs** (anything that gets executed).

**Can I `docker compose exec` in and install a tool to debug?** Use
`exec` to inspect the running service. Prefer a separate toolbox container
or a diagnostic image for extra tools. Ask IIG about exceptional live debugging.

**What if I install into a bind-mounted folder** (e.g. `composer install` or
`npm ci` writing `vendor/` or `node_modules/` into the mounted project
directory)? It may not raise the same alert, but it is still installing at
runtime. See [Don't treat a container like a VM](02-dont-treat-containers-like-vms.md#but-i-install-into-a-bind-mounted-folder).

**I can't build images myself.** You can: `docker build` and `docker compose
build` work on the server. You can also build elsewhere (CI, your laptop) and
pull the image from a registry. If you're stuck, ask us and we'll help.
