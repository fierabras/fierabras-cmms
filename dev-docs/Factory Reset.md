# Factory reset

How to delete all the data of an installation of Fierabras CMMS and start again with an empty database and an empty
file storage.

> **Warning.** This **permanently deletes** the database and the attached files. Make a [backup](Backup.md) first.

The volumes keep inherited names: see
[Inherited names](Differences%20from%20Atlas%20CMMS.md#10-inherited-names).

Run the commands from the folder that holds `docker-compose.yml`.

## Step 1: Stop and remove the containers

```bash
docker compose down
```

## Step 2: Remove the volumes

| Volume | Data |
|---|---|
| `atlas-cmms_postgres_data` | PostgreSQL |
| `atlas-cmms_minio_data` | MinIO |

Check the names with `docker volume ls` and remove them:

```bash
docker volume rm atlas-cmms_postgres_data atlas-cmms_minio_data
```

## Step 3: Start again

```bash
docker compose up -d
```

## Result

- A new `atlas` database, with the user and the password that `.env` has now. The schema is created when the API starts.
- A new, empty bucket (`atlas-bucket`).
- `.env` and the folders `logo`, `config`, `certs` and `atlas_backups` are not deleted.
