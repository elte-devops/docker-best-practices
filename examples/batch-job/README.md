# Convert an image in a one-off container

[← Guide](../../README.md) · [Compose file](compose.yaml) · [Dockerfile](Dockerfile)

Run these commands here on **rootless Docker**. The sample input is a tiny
plain-text checkerboard. You don't need ImageMagick on the host.

```bash
mkdir -p work
docker compose build
docker compose run --rm worker
docker compose run --rm worker identify output.png
```

Look for **PNG 240x240**. Open `work/output.png` on your computer to see
the enlarged checkerboard. Running the job again replaces that file.

The build installs ImageMagick once. The job runs offline, reads
[input.ppm](input.ppm) through a read-only mount and writes to `work/`.
Only that output directory and temporary scratch space are writable.
The worker uses container UID 0, which maps to **your account** on these
rootless servers. On rootful Docker, output could be owned by host root.

To try a different size without changing the image:

```bash
docker compose run --rm worker /input.ppm -scale 480x480 larger.png
```

The container disappears after each run. Both results stay in `work/`.
Refresh the packages with `docker compose build --pull --no-cache`.
Use `docker compose down` for cleanup. Remove the output files yourself
when you no longer need them.
