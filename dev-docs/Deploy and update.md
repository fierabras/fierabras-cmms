# Deploy and update

Standard way to install Fierabras CMMS on a server and to update it later, with the script
[`fierabras-deploy.sh`](../scripts/deploy/fierabras-deploy.sh). Every installation uses the same folders and the same
steps, so that an update is always done the same way.

The containers, the volumes and the backup script keep inherited names: see
[Inherited names](Differences%20from%20Atlas%20CMMS.md#10-inherited-names).

> **Status.** The script was checked with ShellCheck and with a simulated Docker. It has not yet been run on a real
> server: run the first deployment step by step and compare each output with this guide.

## What it does and what it does not

- It gets the source from the default branch (`fierabras-main`) of the public repository, only as a fast-forward, and
  builds the images on the server.
- It makes a backup before every update and keeps the previous images.
- It writes the deployed revision in `SOURCE_REVISION` of `.env`, as the
  [source offer](../README.MD#corresponding-source-offer-agplv3-13) requires. It changes no other line of `.env`.
- It never shows values of `.env`, never deletes volumes and never prunes Docker.
- It does not copy the backup outside the server and it does not roll back by itself.

## Requirements

- Debian or Ubuntu, x86_64, with Bash.
- Docker Engine with Docker Compose v2, and a user that can run `docker` without `sudo`.
- `git`, `curl`, `tar`, `sha256sum` and `openssl`:
  ```bash
  sudo apt-get update && sudo apt-get install -y git curl tar coreutils openssl ca-certificates
  ```
- Outbound access to GitHub, Docker Hub, Maven Central and the npm registry while it builds.
- The package of base images (PostgreSQL, MinIO, NGINX) with its `SHA256SUMS.txt`. The script does not download these
  images: it loads them from the package and stops if one is missing.
- At least 5 GB free in the home folder of the user (`FIERABRAS_MIN_FREE_GB` changes the limit).
- Free ports: 80 and 443 with HTTPS, or 3000 without it.

## Standard folders

Everything lives in one folder of the home of the user:

```text
~/fierabras-cmms-app/
├── fierabras-cmms/        clone of the repository; never edit it
├── FIERABRAS_CONF/
│   ├── .env               configuration and secrets of this installation (mode 600, LF)
│   ├── certs/             cmms.crt and cmms.key
│   └── despliegues.log    one line per deployment
├── BACKUP_FIERABRAS/      fierabras_backup_DDMMYYYY_HHMMSS/
└── FIERABRAS_BASE/        package of base images and SHA256SUMS.txt
```

In the clone, `.env` and `certs` are links to `FIERABRAS_CONF`. Compose, the backup script and the TLS script find them
where they expect them. The script refuses to run from any other layout.

## First installation

1. Clone the repository in the standard folder:
   ```bash
   mkdir -p ~/fierabras-cmms-app && cd ~/fierabras-cmms-app
   git clone https://github.com/fierabras/fierabras-cmms.git
   cd fierabras-cmms
   ```
2. Create the folders, `.env` and the links:
   ```bash
   bash scripts/deploy/fierabras-deploy.sh init
   ```
3. Edit `~/fierabras-cmms-app/FIERABRAS_CONF/.env`. Replace `POSTGRES_USER`, `POSTGRES_PWD`, `MINIO_USER`,
   `MINIO_PASSWORD` and `JWT_SECRET_KEY` (the script rejects the values of the example), and set `PUBLIC_SERVER_URL` and
   `SOURCE_CODE_URL`. See [Environment variables](../README.MD#environment-variables).
4. HTTPS on an internal network: follow steps 1 to 3 of
   [Internal network with a self-signed certificate](Set%20up%20TLS.md#internal-network-with-a-self-signed-certificate).
   The certificate is written to `FIERABRAS_CONF/certs` through the link.
5. Copy the package of base images and its `SHA256SUMS.txt` to `~/fierabras-cmms-app/FIERABRAS_BASE`, and load it:
   ```bash
   bash scripts/deploy/fierabras-deploy.sh base
   ```
6. Build and start. On a new installation there is nothing to back up:
   ```bash
   bash scripts/deploy/fierabras-deploy.sh update
   ```
7. Open the official address in a browser and create the first account. With a self-signed certificate, install
   `certs/cmms.crt` on the client computers (step 5 of the TLS guide).

## Update

```bash
cd ~/fierabras-cmms-app/fierabras-cmms
bash scripts/deploy/fierabras-deploy.sh update
```

The script stops at the first error and asks for confirmation before it changes anything:

| Step | What it does | It stops if |
|---|---|---|
| 1. Checks | Tools, `.env` (link, LF, required values), branch, clean clone, free space, base images | Anything is missing |
| 2. New source | `git fetch`; shows the current revision, the new one and the new commits; asks to continue | It is not a fast-forward, or you answer no |
| 3. Backup | Runs [`atlas-backup.sh`](Backup.md), checks the archive and moves it to `BACKUP_FIERABRAS`, with a copy of `.env`, the revision and the sums | The backup fails |
| 4. Images | Tags the current images as `:pre-<new revision>` | |
| 5. Fast-forward | `git merge --ff-only` | |
| 6. Configuration | Lists the variables of `.env.example` that `.env` lacks; writes `SOURCE_REVISION` | You answer no |
| 7. Build | `docker compose build api frontend` | The build fails |
| 8. Start | `docker compose up -d --no-build` | |
| 9. Verification | Waits for the API to be healthy; checks the containers, the revision that the API reports, the `ERROR` lines of its log and the official address | The API is not healthy |

After it finishes, sign in from a browser and review a request, a work order and an attachment. **Copy the backup
outside the server**: the script leaves it on the same disk.

| Option | Effect |
|---|---|
| `-y`, `--yes` | Does not ask for confirmation |
| `--skip-backup` | Does not make the backup |

If the script stops after step 5, solve the cause and run `update` again: it offers to build and start the revision that
the clone already has.

`bash scripts/deploy/fierabras-deploy.sh status` shows the revision, the state of the containers and the last lines of
`despliegues.log`.

## Rules

- Do not edit files of the clone. What belongs to the installation goes in `FIERABRAS_CONF`.
- Do not run `docker compose down -v`, `docker volume rm` or `docker system prune`: they delete the data or the images
  that a roll back needs.
- Start and stop the stack from the clone (`docker compose stop`, `docker compose up -d --no-build`).

## Roll back

Not automated, and not yet tested on a real server. Each backup folder has `REVISION.txt` with the previous revision;
`despliegues.log` has both.

1. Stop the API:
   ```bash
   docker compose stop api
   ```
2. If the update changed the database schema, restore the backup made by the update, as in
   [Restore a backup](Backup.md#restore-a-backup). To know it, with the two revisions of `despliegues.log`:
   ```bash
   git diff --stat <previous> <new> -- api/src/main/resources/db
   ```
3. Put the previous source and the previous images back:
   ```bash
   git reset --hard <previous>
   docker tag fierabras/cmms-api:pre-<first 8 characters of new> fierabras/cmms-api:local
   docker tag fierabras/cmms-frontend:pre-<first 8 characters of new> fierabras/cmms-frontend:local
   ```
4. Set `SOURCE_REVISION=<previous>` in `.env` and start:
   ```bash
   docker compose up -d --no-build
   ```

The next `update` moves the clone forward again.

## Troubleshooting

| Symptom | What to do |
|---|---|
| `Non-standard layout` | Clone the repository in `~/fierabras-cmms-app/fierabras-cmms` |
| `Base images missing in Docker` | Run the `base` command with the package of base images |
| `still has the public value of .env.example` | Replace that value in `.env` |
| `has CRLF line endings` | Convert `.env` to LF with the command that the message shows |
| `The clone has modified files` | `git status`, and restore the files with `git checkout -- <file>` |
| `The update is not a fast-forward` | The clone has commits that the repository does not have. Do not force it: review the clone |
| `The stack is stopped but its data volume exists` | Start it with `docker compose up -d --no-build` and run `update` again |
| `The API is not healthy` | `docker logs --tail 200 atlas-cmms-backend`. For a migration lock, see [Fix Liquibase lock](Fix%20Liquibase%20lock.md) |
