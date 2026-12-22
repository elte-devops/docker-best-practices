# Least privilege

[← Back to the index](../README.md)

Rootless Docker reduces the damage a compromised container can do to the
host. Keep its access to your project, other services and files small too.

## Never

- **`privileged: true`**: gives up most container isolation.
- **Mounting the Docker socket** (`/var/run/docker.sock`, or
  `$XDG_RUNTIME_DIR/docker.sock` in rootless mode) into a container. Whoever
  controls that container controls *all* your containers and *all* your files.
  Tools like Portainer, Watchtower or Traefik may request this access. Ask IIG about alternatives.
- **Mounting your home directory**, `~/.ssh`, or other broad paths. Mount only
  the specific files and directories the container needs.

## Easy wins for your services

Merge this **excerpt** into an existing service. Add one setting at a time
and test the application after each change.

```yaml
services:
  app:
    security_opt:
      - no-new-privileges:true   # processes can't gain more rights (e.g. via setuid). Rarely breaks anything.
    cap_drop:
      - ALL                      # drop all Linux capabilities...
    # cap_add:                   # ...and add back only what the container really needs
    #   - CHOWN
    volumes:
      - ./config:/app/config:ro  # read-only, if the app doesn't need to write it
```

**If the container fails after `cap_drop: ALL`**, it's usually an image that
starts as root and then switches to another user (many official images do this).
Look at the error and add back only what it needs, commonly `CHOWN`, `SETUID`,
`SETGID`, sometimes `DAC_OVERRIDE` or `FOWNER`. If you can't get it working,
keep `no-new-privileges` and leave out `cap_drop`. That is still much better
than nothing.

## Better: run as a non-root user

Container root maps to you on the host. A non-root process has less access
to system files and root-owned code. It can still install or run programs
in writable directories. Keep application code owned by a different user
and grant writes only where needed.

- In your own Dockerfile: create a user and add `USER` (see
  [Python Dockerfile](../examples/python-postgres/Dockerfile)).
- For an existing image: `user: "1000:1000"` in `compose.yaml`, if the image supports it.
- Combine it with **named volumes**. With bind mounts you may need to fix
  ownership first (see [Files and permissions](../guide/03-files-and-permissions.md)).

## Optional: read-only container filesystem

If your app doesn't write outside its volumes, make the rest of the container
read-only. Give it a small `tmpfs` for temporary files:

```yaml
    read_only: true
    tmpfs:
      - /tmp:rw,noexec,nosuid,size=64m
```

If the app fails with "Read-only file system", add a `tmpfs` or volume for the
path in the error, or drop this option.

`read_only: true` doesn't cover mounts, so add `:ro` to bind mounts as well. How
read-only filesystems, `tmpfs` and volumes fit together is explained in
[Limit changes with a read-only filesystem](02-dont-treat-containers-like-vms.md#limit-changes-with-a-read-only-filesystem).

## Check the result

In the [Python project](../examples/python-postgres/README.md), run
`docker compose exec app id`. Look for UID 1000. The database uses a
separate login for the app with only `SELECT` on its greeting table.
Keep database administrator credentials out of the web service.
