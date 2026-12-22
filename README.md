# Docker on the IIG shared servers

You have a Linux account without `sudo` and your own **rootless Docker**.
Other projects use the same machine. These examples show how to run your
service without exposing passwords, losing data or using up the server's disk.

**New here?** [Check your setup](guide/01-your-environment.md), then
[serve your first page](examples/static-website/README.md). If a service
is already failing, start with [troubleshooting](guide/06-troubleshooting.md).

## Three examples you can run

Copy the whole example directory, **including hidden files**, and follow
its README. Run commands on the server in the directory with `compose.yaml`.
Use a current Docker Compose plugin with `docker compose up --wait`.

| Try this | What you'll learn |
|---|---|
| [Static website](examples/static-website/README.md) | Publish one local port and edit a read-only mount from the host. |
| [Python and PostgreSQL](examples/python-postgres/README.md) | Build an image, use separate passwords, wait for the database and test a restore. |
| [Image conversion](examples/batch-job/README.md) | Run an offline job once and keep its output after the container disappears. |

The web examples start on loopback. Other people on the server may still
connect. Read [ports and networking](guide/04-ports-and-networking.md)
before asking IIG to make a site public.

## The short version

### Required on the shared servers

- **Build software into the image.** Change the source and rebuild. Don't
  install packages at startup or patch a running container by hand.
- **Keep credentials private.** Keep secrets out of Git and images. Never use
  default passwords, open an admin tool without authentication or enable debug mode.
- **Limit access.** Publish only the web port you need. Keep databases and
  caches internal. Don't use `chmod 777`, privileged containers or the Docker socket.
- **Use maintained versions** and update them. Keep dependencies visible
  to image scans and commit lock files. Report suspicious activity promptly.

### Recommended for everyday use

Run as a non-root user when supported. Give each service a memory and CPU
budget, rotate logs, and check its health. Put important data on a volume,
keep a separate backup and test recovery. Remove unused services.

### Extra protection

Try a read-only filesystem, drop unnecessary Linux capabilities and use
file-based secrets where supported. Test one change at a time. For exact
image builds, consider pinning a digest and plan how to refresh it.

## Using the server

1. [Your environment](guide/01-your-environment.md) — check rootless Docker and manage your daemon.
2. [Compose cheat sheet](guide/02-compose-basics.md) — start, inspect, update and stop services.
3. [Files and permissions](guide/03-files-and-permissions.md) — understand owners, volumes and mounts.
4. [Ports and networking](guide/04-ports-and-networking.md) — connect services and work with the IIG proxy.
5. [Backups and recovery](guide/05-backups-and-recovery.md) — see what survives and test a restore.
6. [Troubleshooting](guide/06-troubleshooting.md) — find the first useful error.
7. [Leaks and security incidents](guide/07-security-incidents.md) — respond to an exposed password or alert.

## Rules and examples

The first four cover the mistakes we see most often.

1. [Build your image, don't install at runtime](rules/01-build-dont-install-at-runtime.md)
2. [Don't treat a container like a virtual machine](rules/02-dont-treat-containers-like-vms.md)
3. [Don't run debug mode or open admin tools](rules/03-no-debug-mode-or-open-admin-tools.md)
4. [Don't use chmod 777](rules/04-no-chmod-777.md)
5. [Choose and update images and dependencies](rules/05-pin-and-update-images.md)
6. [Least privilege](rules/06-least-privilege.md)
7. [Secrets and passwords](rules/07-secrets.md)
8. [Resource limits, logs and cleanup](rules/08-shared-server.md)
9. [Keep your image scannable](rules/09-keep-your-image-scannable.md)

IIG monitors container activity and regularly scans images for known
vulnerabilities. Predictable builds reduce false alarms and make the
[security reports more useful](rules/09-keep-your-image-scannable.md).

## Getting help

Contact the IIG system administrators through the support channel you used
to request your server account. If you don't have the details, ask your
project owner. Include the server, project and [redacted error details](guide/06-troubleshooting.md#asking-for-help).
Never send a password. For [security incidents](guide/07-security-incidents.md),
contact the admins immediately and privately.

[Maintainers' checks](tests/README.md)
