# Be a good neighbour on a shared server

[← Back to the index](../README.md)

CPU, memory and disk are shared. A runaway container can affect everyone.

## 1. Set memory and CPU limits

Start with `docker stats --no-stream`, observe normal load over time and
leave some headroom. Here is an **excerpt** to merge under one service:

```yaml
mem_limit: 512m
cpus: 1.0
```

CPU use is throttled to about one core's worth. Running out of memory can
get a process killed. Check the logs and [diagnose exit 137](../guide/06-troubleshooting.md)
before raising a limit.

**Check that rootless Docker can enforce these limits.** Run:

```bash
docker info --format 'Driver={{.CgroupDriver}} Version={{.CgroupVersion}}'
cat "/sys/fs/cgroup/user.slice/user-$(id -u).slice/user@$(id -u).service/cgroup.controllers"
```

Look for `systemd`, version `2`, and both `cpu` and `memory` in the
controller list. If the driver is `none`, limits may be ignored. If a
controller or the file is missing, ask IIG to check delegation.
[Docker's rootless limits](https://docs.docker.com/engine/security/rootless/tips/#limiting-resources)

## 2. Limit your logs

Docker's default `json-file` driver has no size limit unless configured.
A chatty app can fill your disk. Add this **under each service** and
recreate it with `docker compose up -d`:

```yaml
logging:
  driver: local
  options:
    max-size: "10m"
    max-file: "3"
```

Check with `docker inspect --format '{{.HostConfig.LogConfig.Type}}' "$(docker compose ps -q app)"`.
Expect `local`. This covers standard output and errors. Rotate any separate
log files written to a volume yourself.

For a daemon-wide default, merge these keys into `~/.config/docker/daemon.json`.
Keep your other settings and make a backup first.

```json
{
  "log-driver": "local",
  "log-opts": { "max-size": "10m", "max-file": "3" }
}
```

Restarting the daemon affects all your projects. Plan downtime for
`systemctl --user restart docker`, then recreate existing containers
with `docker compose up -d --force-recreate` in each project after
checking that important data is on [persistent storage](../guide/05-backups-and-recovery.md).

## 3. Clean up regularly

Run `docker system df` and `docker ps -a` first. Cleanup commands affect
**all projects on your daemon**. Read the prompt and choose only what you need.

| Command | What it removes |
|---|---|
| `docker image prune` | Dangling images |
| `docker builder prune` | Unused build cache. Future builds can take longer. |
| `docker container prune` | All stopped containers, including their private files |
| `docker image prune -a` | All images unused by containers, even tagged rollback images |

Avoid blanket pruning. Volume cleanup can delete databases, including
volumes from projects you have taken down. [Back up first](../guide/05-backups-and-recovery.md).

## 4. Stop what you don't use

Use `restart: unless-stopped` for long-running services. Run short jobs with
`docker compose run --rm`. When retiring a project, coordinate removal of
its proxy route with IIG **before releasing its port**. Run `docker compose down`
and check with the project owner before deleting data.

## 5. Only run what belongs to your project

Keep unrelated workloads and network scanners off the shared servers.
