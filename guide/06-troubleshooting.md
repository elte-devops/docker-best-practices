# Something went wrong

[← Back to the index](../README.md)

Start in the directory containing your `compose.yaml`. These checks don't
delete or restart anything.

```bash
docker compose config -q
docker compose ps -a
docker compose logs --tail=50
```

No output from the first command usually means the file passed validation.
Look for the **first error** in the logs. Later errors can be consequences.
Replace `app` and `db` below with your service names.

| Symptom | What to try first |
|---|---|
| Cannot connect to the Docker daemon | Check `docker context show` and `systemctl --user status docker`. [Check your setup](01-your-environment.md). |
| Container keeps restarting or is unhealthy | Read `docker compose logs --tail=100 app`. Check required settings and whether its database is healthy. |
| Permission denied | Check `ls -ld ./data` and the [container's user](03-files-and-permissions.md). Keep passwords private. |
| Address already in use | Run `ss -tln`, choose an unused high port and run `docker compose up -d`. Tell IIG if the proxy target changed. |
| Database connection refused | Use `db` as the host, check the internal port and wait for the [health check](02-compose-basics.md#start-in-the-right-order). |
| Password authentication failed | Check which role the app uses. An existing database keeps its old password. [Change it safely](../rules/07-secrets.md#changing-a-database-password). |
| Build fails with file `not found` | Check the path and whether `.dockerignore` excludes it (the examples start with `*` and allow only listed files). |
| Updated code hasn't appeared | Run `docker compose up -d --build` for code copied into an image. |
| Changed .env but nothing happened | Check the variable is passed under `environment:`. Run `docker compose up -d` to apply it. Restart alone keeps the old settings. |
| Read-only file system | Find the path in the error. Add a small `tmpfs` for scratch space or a volume for data you need to keep. |
| No space left on device | Check `df -h .`, `df -i .` and `docker system df` before [cleaning up](../rules/08-shared-server.md#3-clean-up-regularly). |
| Exit code 137 | The process was killed. Check for memory pressure with the command below. Other forced stops also give 137. |
| Proxy returns 502 | Try `curl -i http://127.0.0.1:8080/` on the server with your actual port. Check the app listens on `0.0.0.0` inside the container and the proxy can reach the [host binding](04-ports-and-networking.md). |

For an exited app container, check whether Docker recorded an out-of-memory kill:

```bash
docker inspect --format '{{.State.OOMKilled}}' "$(docker compose ps -aq app)"
```

## Asking for help

Send the admins your server, project, time of failure, what changed, the
command you ran and a few relevant error lines. **Remove credentials, tokens,
personal data and database URLs first.** Never send a complete `.env`,
`docker inspect` or `docker compose config` dump.
[Suspect a security incident?](07-security-incidents.md)
