# Docker Compose cheat sheet

[← Back to the index](../README.md)

Compose reads `compose.yaml` and manages related containers as one **project**.
Run the commands below from that file's directory. In the
[working example](../examples/python-postgres/README.md), `app` and `db` are
service names. Substitute your own.

## A good project layout

```text
myproject/
├── compose.yaml      # services, ports and volumes
├── Dockerfile        # instructions for building your app
├── app.py            # your code
├── requirements.txt  # your dependencies
├── .env              # private settings, mode 600
├── .gitignore        # excludes secrets from Git
└── .dockerignore     # controls what the image builder receives
```

Compose normally uses the directory name for the project name. If two
directories share a name, use a unique name for each project, for example
`COMPOSE_PROJECT_NAME=biology_portal` in its `.env`. Keep that name stable.
Changing it can make existing volumes appear to be missing.

## Everyday commands

| What you want | Run |
|---|---|
| Validate without printing passwords | `docker compose config -q` |
| Start and wait for services | `docker compose up -d --wait` |
| Apply a code or Dockerfile change | `docker compose up -d --build --wait` |
| Apply changed Compose settings or environment | `docker compose up -d` |
| See running and stopped containers | `docker compose ps -a` |
| Watch the last 100 log lines and new messages | `docker compose logs -f --tail=100 app` (Ctrl+C exits the viewer) |
| Restart with the **same** settings | `docker compose restart app` |
| Inspect a running service | `docker compose exec app sh` (if the image includes a shell) |
| Run a temporary job | `docker compose run --rm worker` in the [batch example](../examples/batch-job/README.md) |
| Stop but keep containers | `docker compose stop` |
| Remove containers and the project network | `docker compose down` ([what survives](05-backups-and-recovery.md)) |
| Refresh images and dependencies | [Follow the update steps](../rules/05-pin-and-update-images.md) |
| Check resource usage | `docker stats --no-stream` |

`docker compose config` without `-q` prints the resolved settings,
**including passwords**. Keep the output private.

## Start in the right order

Services find each other by name. Use `db:5432` inside the project.
`localhost` inside the web container points back to the web container.

Starting a database can take time. A short `depends_on: [db]` only waits
for the container to start. Add a health check and wait for it to pass.
This is an **excerpt** from the [complete file](../examples/python-postgres/compose.yaml):

```yaml
services:
  app:
    depends_on:
      db:
        condition: service_healthy
  db:
    healthcheck:
      test: ["CMD", "pg_isready", "-h", "127.0.0.1", "-U", "postgres", "-d", "appdb"]
      interval: 5s
      timeout: 3s
      retries: 12
```

`up --wait` waits for healthy services, or simply running containers if
no check is defined. Always test the actual service too. An unhealthy
status alone doesn't restart a container. Your application must also
handle reconnecting if the database restarts later.

Use `restart: unless-stopped` for long-running services. Short jobs should
finish and exit. [More on startup order](https://docs.docker.com/compose/how-tos/startup-order/).
