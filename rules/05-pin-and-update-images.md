# Choose and update images and dependencies

[← Back to the index](../README.md)

Choose Docker Official Images, verified publishers or the project itself.
Check that the version still gets security fixes. Prefer a small image
that supports your application. A smaller package list gives you fewer
things to maintain.

## Pick a version you understand

| Image reference | What happens when you pull? |
|---|---|
| `postgres:17` | Follows updates to the 17 series. A practical starting point. |
| `postgres:17.6` | Requests that release. You must change the tag for newer releases. This is an illustration, not a version recommendation. |
| `postgres` or `postgres:latest` | Can switch major versions unexpectedly. Avoid this. |

Tags can move, even a specific release tag. If you need the exact same image
every time, [pin its digest](https://docs.docker.com/build/building/best-practices/#pin-base-image-versions)
and plan to update that digest. The same applies to Dockerfile `FROM` lines.

## Maintain three things

| Layer | Example | How it gets fixed |
|---|---|---|
| Operating system | Libraries in a base image | Pull a refreshed image and rebuild. Refresh explicitly installed packages if needed. |
| Runtime | Python, Node.js or PHP | Use a supported release. Update the base tag when the release reaches end of life. |
| Application libraries | Python requirements, npm or Composer dependencies | Review updates, update version pins and lock files, rebuild and test. |

A rebuild keeps pinned application versions. For example, `npm ci` installs
the existing lock file. Use `npm outdated` and `npm audit` in your development
project to review changes. For Python, check `python -m pip list --outdated`
in your development environment and update your requirements deliberately.
Commit the reviewed changes. Avoid updating packages in a live container.

## A practical update routine

Check regularly, for example monthly, and act promptly on critical alerts.
Read release notes and [test a backup](../guide/05-backups-and-recovery.md)
before changes that affect data. Record the last working version.

For a project with both downloaded and locally built images, run these
commands in order. If a step fails, stop and check the error.

```bash
docker compose config -q &&
docker compose pull --ignore-buildable &&
docker compose build --pull &&
docker compose up -d --wait
```

The first pull skips locally built services. The build looks for newer base
images. A cached installation step can still reuse older system packages.
Use `docker compose build --pull --no-cache` when you need to run those
steps again. The [Python example](../examples/python-postgres/README.md)
uses local builds for both services, so you can skip the first pull.
For a project with only downloaded images, use
`docker compose pull && docker compose up -d --wait`.

Check `docker compose ps`, read `docker compose logs --tail=50` privately
and try the app. If something fails, check [troubleshooting](../guide/06-troubleshooting.md).
Keep the previous working build until you've verified the update.

**Database major upgrades require a separate plan.** Follow the database's
migration instructions. Changing the image tag alone can leave a database
unable to start or looking at a different directory. For example, the
[official PostgreSQL image](https://github.com/docker-library/docs/blob/master/postgres/README.md)
changed its volume layout in version 18. The example uses version 17.
