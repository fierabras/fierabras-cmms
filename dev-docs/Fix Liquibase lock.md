# Fix the Liquibase "Waiting for changelog lock" error

Fierabras CMMS updates its database with Liquibase when the API starts. If the log of the API
(`docker compose logs api`) repeats this message:

```
Waiting for changelog lock....
```

the table `databasechangeloglock` is locked, usually because an earlier start was interrupted.

> **Only release the lock when no other API is starting or updating the same database.** Releasing it during a migration
> can corrupt the database. Make a [backup](Backup.md) first.

The container `atlas_db` and the database `atlas` keep inherited names: see
[Inherited names](Differences%20from%20Atlas%20CMMS.md#10-inherited-names).

## Release the lock

Run the commands in Bash, from the folder that holds `docker-compose.yml`.

1. Stop the API:
   ```bash
   docker compose stop api
   ```
2. Release the lock:
   ```bash
   docker exec atlas_db sh -c 'psql -U "$POSTGRES_USER" -d atlas -c "UPDATE databasechangeloglock SET locked = false, lockgranted = NULL, lockedby = NULL WHERE id = 1;"'
   ```
3. Check it. The column `locked` must show `f`:
   ```bash
   docker exec atlas_db sh -c 'psql -U "$POSTGRES_USER" -d atlas -c "SELECT * FROM databasechangeloglock;"'
   ```
4. Start the API:
   ```bash
   docker compose start api
   ```

The user name is taken from the environment of the container.
