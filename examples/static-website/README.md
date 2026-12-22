# Serve a static page

[← Guide](../../README.md) · [Compose file](compose.yaml)

Start here if you're new to Docker. You only need Compose and curl.
Run commands in this directory, on the server.

```bash
docker compose config -q
docker compose up -d --build --wait
curl -fsS http://127.0.0.1:8081/
```

Look for **Your website is running.** If the port is busy, put
`WEB_PORT=18081` in a file named `.env`, run `up` again and change the curl URL.

Edit [site/index.html](site/index.html) on the host. Run curl again. The
change is immediate because `site/` is mounted into the container. The
`:ro` makes it read-only from inside. Only put **public** files in that folder.
The non-root web server needs to be able to read those files.

The [Dockerfile](Dockerfile) installs a small BusyBox HTTP server and
updates system packages at build time. This example teaches static file serving. Loopback
still allows other users on this server to visit. Before making a real
site public, read [how the proxy works](../../guide/04-ports-and-networking.md).

Update the server image with `docker compose build --pull --no-cache && docker compose up -d --wait`.
Stop and remove the container with `docker compose down`. Your files stay in `site/`.
