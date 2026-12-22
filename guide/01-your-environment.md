# Your environment: rootless Docker

[← Back to the index](../README.md)

## What you get

- A normal Linux account, **without `sudo`**.
- Your **own Docker daemon**, running as your user ("rootless Docker").
  You don't need `sudo` or the `docker` group to use it.
- `docker ps` shows containers managed by your daemon. Other accounts have
  separate daemons. They may still reach published ports or read files
  that you made accessible.

## What "rootless" means in practice

| Inside the container | On the host |
|---|---|
| `root` (UID 0) | **you** (your own user, e.g. UID 1000) |
| any other user (e.g. `postgres`, UID 999) | a large, unprivileged UID (e.g. 100998) |

Two things follow from this:

1. **Container root maps to your account on the server.** Rootless Docker
   reduces the damage a compromised container can do to the machine.
2. **A writable mount can expose your files to changes or deletion.**
   Use read-only mounts (`:ro`) where possible. Mount only what you need (see
   [Least privilege](../rules/06-least-privilege.md)).

## What is different from "normal" Docker

- **Use high host ports on IIG.** Try `127.0.0.1:8080:80` for local tests.
  See [Ports and networking](04-ports-and-networking.md).
- **Files can get "strange" owners** (large numbers like `100998`).
  This is normal. See [Files and permissions](03-files-and-permissions.md).
- Never enable `--privileged`. It weakens isolation even under rootless Docker.
- Your Docker data (images, containers, volumes) is stored under your home
  directory by default (`~/.local/share/docker`), so it uses your disk space.

## Check your setup

```bash
docker info --format '{{.SecurityOptions}}'   # should contain "name=rootless"
docker context show                           # the selected Docker connection
docker compose version
```

`DOCKER_HOST` can be empty when Docker uses a saved context. Look for
`name=rootless` in the first command. If it's missing on IIG, check with
the administrators before starting anything. [Docker's rootless setup](https://docs.docker.com/engine/security/rootless/)

## Managing your Docker daemon

Your daemon is a systemd **user** service, so you control it without `sudo`:

```bash
systemctl --user status docker     # is it running?
systemctl --user restart docker    # restart it (e.g. after changing daemon.json)
journalctl --user -u docker -e     # daemon logs
```

Your daemon's config file is `~/.config/docker/daemon.json`
(see [log rotation](../rules/08-shared-server.md#2-limit-your-logs) for a useful setting).

Restarting the daemon may interrupt **all your projects**. On IIG, your
user service should keep running after logout. Use `restart: unless-stopped`
for services that should return after a reboot unless you stopped them.
If Docker stops on logout, ask IIG to check your user service and lingering.
