# Backup and restore

How to back up and restore the database and the attached files of Fierabras CMMS with the script
[`atlas-backup.sh`](../scripts/backup/atlas-backup.sh). The script, the containers (`atlas_db`, `atlas_minio`), the
database (`atlas`), the bucket (`atlas-bucket`) and the network (`atlas-cmms_default`) keep inherited names: see
[Inherited names](Differences%20from%20Atlas%20CMMS.md#10-inherited-names).

## Prerequisites

- Linux with Bash. On Windows, use a WSL 2 distribution (for example Ubuntu) with the Docker Desktop integration
  enabled, and a copy of the repository cloned inside it: the script and `.env` must have LF line endings.
- Docker and Docker Compose, with the stack running.
- A user with permission to run Docker.
- File storage in MinIO (`STORAGE_TYPE=MINIO`). The script does not back up Google Cloud Storage.

Run the commands from the folder that holds `docker-compose.yml` and `.env`. The script reads `.env` from the current
folder and writes the archives to `atlas_backups` in it. Git ignores `.env` and `atlas_backups`.

## Create a backup

```bash
bash scripts/backup/atlas-backup.sh backup
```

The script:

1. Checks that Docker and the containers are running.
2. Dumps the PostgreSQL database.
3. Copies the files of MinIO.
4. Creates `atlas_backups/atlas_backup_YYYYMMDD_HHMMSS.tar.gz`.

Check the archive, because the script does not check that it was written completely (for example, with a full disk), and
keep a copy outside the server:

```bash
tar -tzf atlas_backups/atlas_backup_YYYYMMDD_HHMMSS.tar.gz > /dev/null && echo OK
```

| Option | Effect |
|---|---|
| `--skip-db` | Does not include the database |
| `--skip-files` | Does not include the files |

The archive does not contain `.env`, `logo/`, `config/` or `certs/`: keep your own copy of them. It contains all the
data of the installation: protect it.

## Restore a backup

1. Stop the API:
   ```bash
   docker compose stop api
   ```
2. Restore. The script asks for confirmation before the database and before the files:
   ```bash
   bash scripts/backup/atlas-backup.sh restore ./atlas_backups/atlas_backup_YYYYMMDD_HHMMSS.tar.gz
   ```
   `--skip-db` and `--skip-files` leave out the database or the files.
3. Start the API. It applies the migrations that the restored database lacks:
   ```bash
   docker compose start api
   ```

What happens:

- **Database.** The current database is renamed to `atlas_old` and the data is loaded into a new `atlas`, in a single
  transaction that stops at the first error. If the archive cannot be extracted, nothing is restored. If the load
  fails, the script puts `atlas_old` back as `atlas`, skips the files and exits with a non-zero code.
- **`atlas_old`** stays after a correct restore, with the previous data. The next restore deletes it.
- **Files.** The files of the archive overwrite those of the bucket. Files that are not in the archive stay.
- **User.** The database user (`POSTGRES_USER`) must be the same as in the installation of the backup: the dump keeps
  the owner of the tables.

> **Warning: credentials in `/tmp`.** If the restore of the files fails, or if the script is interrupted, the temporary
> folder `/tmp/atlas_restore_YYYYMMDD_HHMMSS` stays with the content of the backup. Once the restore of the files has
> started, it also holds `minio_restore.sh`, with the MinIO password. After solving the problem, check whether it exists
> and delete it, with its exact name:
> ```bash
> ls -d /tmp/atlas_restore_* /tmp/atlas_backup_*
> rm -r /tmp/atlas_restore_YYYYMMDD_HHMMSS
> ```
> An interrupted backup leaves `/tmp/atlas_backup_YYYYMMDD_HHMMSS` in the same way.

## Configuration

The script takes these variables from `.env`; without the file, it uses the sample values of `.env.example`:

```
POSTGRES_USER
POSTGRES_PWD
MINIO_USER
MINIO_PASSWORD
```

- The network must be `atlas-cmms_default`, the one that the Compose project creates. With another project name, change
  it in the script.
- The script uses the MinIO client (`mc`) of the `minio/minio` image of `docker-compose.yml` and downloads nothing from
  the Internet. If you change the tag of that image in `docker-compose.yml`, change it in the script too.

## Troubleshooting

| Symptom | What to do |
|---|---|
| `Cannot connect to Docker` | Start Docker Desktop (Windows) or the service (`sudo systemctl start docker`), and check that the user can run `docker ps` |
| A container is not running | `docker compose ps` and `docker compose up -d` |
| `Could not rename the current database` | Something is connected to it. Check that the API is stopped |
| The network is not found | `docker network ls`, and the name in the script |
| `$'\r': command not found`, or credentials rejected | The script or `.env` has CRLF line endings |
