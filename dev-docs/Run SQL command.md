# Run a SQL command on the database

How to run SQL on the PostgreSQL container of the Docker Compose stack of Fierabras CMMS.

> **Warning.** A change made with SQL skips the rules of the application (permissions, rejected deletions, part ledger)
> and is not recorded in the audit log. Make a [backup](Backup.md) first, and prefer the application when it can do the
> same.

The container `atlas_db` and the database `atlas` keep inherited names: see
[Inherited names](Differences%20from%20Atlas%20CMMS.md#10-inherited-names).

## Prerequisites

The stack is running (`docker compose up -d`). Run the commands in Bash. The user name is taken from the environment of
the container.

## Interactive session

```bash
docker exec -it atlas_db sh -c 'psql -U "$POSTGRES_USER" -d atlas'
```

Once inside `psql`, you can run any SQL command. For example:

```sql
SELECT id, email, enabled FROM own_user;
```

To exit:

```
\q
```

## One command

```bash
docker exec atlas_db sh -c 'psql -U "$POSTGRES_USER" -d atlas -c "SELECT id, email, enabled FROM own_user;"'
```

## A `.sql` file

With a file `query.sql` in the current folder:

```bash
docker exec -i atlas_db sh -c 'psql -U "$POSTGRES_USER" -d atlas -v ON_ERROR_STOP=1 --single-transaction' < query.sql
```

On any error, nothing of the file is applied.

## Troubleshooting

- Check that the container is running: `docker ps`
- Check its log: `docker logs atlas_db`
