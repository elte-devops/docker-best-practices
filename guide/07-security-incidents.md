# Leaked passwords, alerts and suspected incidents

[← Back to the index](../README.md)

Use the [IIG support channel](../README.md#getting-help). For an active
incident, contact the administrators immediately. Include the server, project,
time and what you noticed. Keep private details out of public issues.

## I committed or shared a password

1. **Revoke the token or change the password at its source.** Removing a file
   from Git leaves earlier copies usable. [Database password changes](../rules/07-secrets.md#changing-a-database-password)
2. Update the affected services and recreate them with `docker compose up -d`.
   Confirm the new credential works and the old one no longer does.
3. Remove the secret from tracked files and images. If you committed `.env`,
   add it to `.gitignore` and use `git rm --cached .env` to keep your local copy.
   Coordinate any history cleanup with the repository owners.
4. Tell the administrators what may have been exposed. Check access logs
   together and rotate any credentials that were reused elsewhere.

## I published a database or left a debugger open

Stop the exposed service if safe, for example `docker compose stop db`.
This interrupts users. Remove the unwanted port or disable debug mode,
then recreate the service. Check `docker compose ps` and ask the admins
to check the proxy route and possible access. Rotate exposed credentials.

## I see unexpected programs or suspicious traffic

Tell IIG promptly. Record the time, container name and symptoms. If necessary
to contain active harm, stop the affected service. Preserve the container,
logs and volumes for investigation. Avoid `down`, pruning and rebuilding
until you have coordinated with the admins. Don't try to clean a suspicious
container by hand.

## I received a vulnerability report

Identify the affected image and package. Check for a fixed base image or
application dependency, [update and test](../rules/05-pin-and-update-images.md),
then ask for a rescan. If a fix is unavailable, tell the admins and agree
on a temporary mitigation. A vulnerability finding alone doesn't prove
someone used it.
