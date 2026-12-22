# Don't `chmod 777` to fix permission problems

[← Back to the index](../README.md)

> **Rule:** never make files or directories writable (or secrets readable) for
> everyone to work around a permission error.

## What this looks like

In rootless mode, a container often can't write to a directory you mounted
(see [Files and permissions](../guide/03-files-and-permissions.md)). The quick
"fix" people find online is:

```bash
chmod -R 777 ./data      # don't
chmod 644 .env           # don't (readable by everyone)
```

## Why

On a shared server, other users who can reach the directory can use
world permissions. A writable directory may let them replace your config,
change code or plant files that your container later runs.

## Do

- Use a named volume for application data. Many official images initialize
  ownership for you. Check for permission errors in the logs.
- For a bind mount, first identify the correct user and group. Follow the
  [helper example](../guide/03-files-and-permissions.md#fix-a-container-user-cant-write-to-a-bind-mount)
  for a dedicated data directory. Don't assume every image uses UID 999.
- Keep secrets private with `chmod 600 .env`. Use `chmod 700 ~/myproject`
  for a personal project directory. Coordinate permissions for team folders.
- Run `ls -ld . .env` and check for `drwx------` and `-rw-------` respectively.
  A non-root container user still needs read access to any mounted config.
  Mount only the specific files it needs.
