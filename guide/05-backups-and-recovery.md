# Backups and recovery

[← Back to the index](../README.md)

A volume lets data survive container replacement. It cannot undo an accidental
delete, a broken migration or the loss of the server. **Keep a separate backup
and practice restoring it.** Ask IIG which paths, retention and restore times
are covered for your project. Until you have confirmation, make your own copies.

## What survives?

| Operation | Files inside the container | Named volume | Bind-mounted host files |
|---|---|---|---|
| `docker compose restart` | Kept | Kept | Kept |
| Build an image only | Unchanged | Kept | Kept |
| Recreate a container | Lost | Kept | Kept |
| `docker compose down` | Lost | Kept | Kept |
| `docker compose down -v` | Lost | **Deleted** | Kept |

The volume column refers to Compose-managed named volumes. External volumes
are left alone. Temporary files on `tmpfs` disappear even on restart.
A program with write access can still change or erase files on its mounts.

## Practice with the PostgreSQL example

First [start the example](../examples/python-postgres/README.md).
In that same directory, run:

```bash
./backup.sh
```

[The script](../examples/python-postgres/backup.sh) uses `pg_dump` while the
database is running. It creates a new private file under `~/backups`, checks
that the archive can be listed and prints its path on success. A failed
command is **not** a backup. Don't copy a running database's files with
`tar` — the files can change at different times during the copy.

To check the backup, use the actual path printed above:

```bash
./check-restore.sh ~/backups/REPLACE-WITH-YOUR-FILENAME.dump
```

[The restore check](../examples/python-postgres/check-restore.sh) creates a
temporary database on the same instance, runs `pg_restore`, reads the greeting
as the application user and removes only that temporary database. Check that
the greeting matches what you backed up. This takes additional disk space.
Only restore trusted dumps. They can contain executable SQL.

This exercise uses the existing database roles. A fresh server also needs
those roles, the right extensions and a compatible PostgreSQL version.
The dump contains one database. Save your deployment files, uploads and
credentials separately. Keep credentials in protected storage.

## Make a recovery plan

1. Decide how much work you could afford to lose. Schedule backups accordingly
   and take an extra one before an upgrade.
2. For ordinary uploaded files, pause writes and copy the upload directory
   with permissions preserved. For databases, use the database's backup tool.
3. Keep several dated copies, including one in approved, protected storage
   **off the server**. Check failures and test a restore regularly.
4. If real data is lost, stop further writes, preserve the current volume,
   and contact IIG. Restore to a separate destination, verify the data and
   switch over only after checking it. Avoid `down -v` and volume pruning.

[PostgreSQL backup methods](https://www.postgresql.org/docs/17/backup.html)
