#!/bin/bash
# Fierabras CMMS: standard deployment and update on a Debian or Ubuntu server.
# Guide: "dev-docs/Deploy and update.md".
#
# Standard layout (the script refuses any other):
#   ~/fierabras-cmms-app/
#     fierabras-cmms/      clone of the public repository (this script lives here)
#     FIERABRAS_CONF/      .env, certs/ and despliegues.log of this installation
#     BACKUP_FIERABRAS/    backups made before each update
#     FIERABRAS_BASE/      package of base images and its SHA256SUMS.txt
#
# It never prints values of .env, never deletes volumes and never prunes Docker.
set -Eeuo pipefail

BRANCH="${FIERABRAS_BRANCH:-fierabras-main}"
MIN_FREE_GB="${FIERABRAS_MIN_FREE_GB:-5}"
HEALTH_TIMEOUT="${FIERABRAS_HEALTH_TIMEOUT:-600}"

APP_DIR_NAME="fierabras-cmms-app"
REPO_DIR_NAME="fierabras-cmms"
# Inherited technical names of the stack (see "Differences from Atlas CMMS", Inherited names)
DB_CONTAINER="atlas_db"
MINIO_CONTAINER="atlas_minio"
API_CONTAINER="atlas-cmms-backend"
WEB_CONTAINER="atlas-cmms-frontend"
NGINX_CONTAINER="atlas_nginx"
DB_VOLUME="atlas-cmms_postgres_data"
BUILT_IMAGES="fierabras/cmms-api fierabras/cmms-frontend"
REQUIRED_KEYS="POSTGRES_USER POSTGRES_PWD MINIO_USER MINIO_PASSWORD JWT_SECRET_KEY PUBLIC_SERVER_URL"
SECRET_KEYS="POSTGRES_USER POSTGRES_PWD MINIO_USER MINIO_PASSWORD JWT_SECRET_KEY"

ASSUME_YES=0
SKIP_BACKUP=0
LOGGING=0
STEP="start"
OLD_REV="-"
NEW_REV="-"
BACKUP_DEST="-"

say()  { printf '\n==> %s\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '    WARNING: %s\n' "$*" >&2; }

log_line() {
    # date | action | previous revision -> new revision | result | backup
    [ -d "$CONF_DIR" ] || return 0
    printf '%s | %s | %s -> %s | %s | %s\n' \
        "$(date '+%d/%m/%Y %H:%M:%S %z')" "$1" "$OLD_REV" "$NEW_REV" "$2" "$BACKUP_DEST" >> "$LOG_FILE"
}

die() {
    printf '\nERROR: %s\n' "$*" >&2
    if [ "$LOGGING" = 1 ]; then log_line "update" "FAILED at: $STEP"; fi
    exit 1
}

# shellcheck disable=SC2329  # invoked by the ERR trap
on_error() {
    local code=$?
    printf '\nERROR: a command failed (exit code %s) at step: %s\n' "$code" "$STEP" >&2
    if [ "$LOGGING" = 1 ]; then log_line "update" "FAILED at: $STEP"; fi
    exit "$code"
}

confirm() {
    local answer=""
    if [ "$ASSUME_YES" = 1 ]; then return 0; fi
    read -r -p "    $1 [y/N]: " answer || true
    [[ "$answer" =~ ^[yY] ]]
}

cancel() {
    printf '\nCancelled: %s\n' "$*" >&2
    if [ "$LOGGING" = 1 ]; then log_line "update" "CANCELLED at: $STEP"; fi
    exit 1
}

usage() {
    cat <<'EOF'
Usage: bash scripts/deploy/fierabras-deploy.sh <command> [options]

Commands:
  init             Create the standard folders, the .env of the installation and the links
  base [archive]   Check the sums of the package of base images and load it into Docker
  update           Back up, get the new source, build, start and verify (also the first start)
  status           Show the deployed revision, the containers and the last deployments

Options of update:
  -y, --yes        Do not ask for confirmation
  --skip-backup    Do not make the backup (it asks for confirmation unless --yes)
EOF
}

# --- Paths -------------------------------------------------------------------

resolve_paths() {
    local script_dir
    script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
    REPO_DIR=$(cd "$script_dir/../.." && pwd -P)
    APP_ROOT=$(dirname "$REPO_DIR")
    CONF_DIR="$APP_ROOT/FIERABRAS_CONF"
    BACKUP_DIR="$APP_ROOT/BACKUP_FIERABRAS"
    BASE_DIR="$APP_ROOT/FIERABRAS_BASE"
    ENV_FILE="$CONF_DIR/.env"
    LOG_FILE="$CONF_DIR/despliegues.log"

    if [ "$(basename "$REPO_DIR")" != "$REPO_DIR_NAME" ] || [ "$(basename "$APP_ROOT")" != "$APP_DIR_NAME" ]; then
        die "Non-standard layout. The repository must be cloned in ~/$APP_DIR_NAME/$REPO_DIR_NAME (found: $REPO_DIR)."
    fi
    cd "$REPO_DIR"
}

# --- Checks ------------------------------------------------------------------

check_tools() {
    local tool
    for tool in git docker curl tar sha256sum; do
        command -v "$tool" >/dev/null 2>&1 || die "'$tool' is not installed."
    done
    docker compose version >/dev/null 2>&1 || die "Docker Compose v2 ('docker compose') is not available."
    docker ps >/dev/null 2>&1 || die "This user cannot run Docker. Add it to the 'docker' group and sign in again."
}

# Prints the value of a key of an env file, without quotes. Never show it on screen.
env_value() {
    local line
    line=$(grep -m1 -E "^$2=" "$1" || true)
    line=${line#*=}
    line=${line%$'\r'}
    line=${line%\"}; line=${line#\"}
    line=${line%\'}; line=${line#\'}
    printf '%s' "$line"
}

check_env() {
    local key
    [ -f "$ENV_FILE" ] || die "$ENV_FILE does not exist. Run the 'init' command first."
    if [ ! -L .env ] || [ "$(readlink -f .env)" != "$(readlink -f "$ENV_FILE")" ]; then
        die ".env of the repository is not a link to $ENV_FILE. Run the 'init' command first."
    fi
    if grep -q $'\r' "$ENV_FILE"; then
        die "$ENV_FILE has CRLF line endings. Convert it to LF: sed -i 's/\\r\$//' \"$ENV_FILE\""
    fi
    for key in $REQUIRED_KEYS; do
        [ -n "$(env_value "$ENV_FILE" "$key")" ] || die "$key is empty or missing in .env."
    done
    for key in $SECRET_KEYS; do
        if [ "$(env_value "$ENV_FILE" "$key")" = "$(env_value .env.example "$key")" ]; then
            die "$key still has the public value of .env.example. Replace it."
        fi
    done
    if [ "$(stat -c %a "$ENV_FILE")" != "600" ]; then
        chmod 600 "$ENV_FILE"
        info "Permissions of .env set to 600."
    fi
    if [ -z "$(env_value "$ENV_FILE" SOURCE_CODE_URL)" ]; then
        warn "SOURCE_CODE_URL is empty in .env: the application will not show the link to the source (AGPLv3 §13)."
    fi
}

check_repo() {
    [ "$(git rev-parse --abbrev-ref HEAD)" = "$BRANCH" ] || die "The clone is not on the branch $BRANCH."
    if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
        git status --short --untracked-files=no >&2
        die "The clone has modified files. The clone must never be edited: restore them before updating."
    fi
    if [ -n "$(git status --porcelain | grep '^??' || true)" ]; then
        warn "The clone has files that are not part of the repository (they do not block the update)."
    fi
}

check_disk() {
    local free_gb
    free_gb=$(df -BG --output=avail "$APP_ROOT" | tail -n1 | tr -dc '0-9')
    if [ "$free_gb" -lt "$MIN_FREE_GB" ]; then
        die "Only ${free_gb} GB free in $APP_ROOT; at least ${MIN_FREE_GB} GB are required."
    fi
    info "Free space: ${free_gb} GB."
}

check_base_images() {
    local image missing=""
    while IFS= read -r image; do
        case "$image" in
            ""|fierabras/cmms-*) continue ;;
        esac
        docker image inspect "$image" >/dev/null 2>&1 || missing="$missing $image"
    done < <(docker compose config --images)
    if [ -n "$missing" ]; then
        die "Base images missing in Docker:$missing. Load the package of base images with the 'base' command."
    fi
    info "Base images present."
}

container_state() {
    docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$1" 2>/dev/null || echo "absent"
}

stack_running() {
    [ -n "$(docker ps -q --filter "name=^${DB_CONTAINER}\$")" ]
}

# --- Commands ----------------------------------------------------------------

cmd_init() {
    say "Standard folders in $APP_ROOT"
    command -v git >/dev/null 2>&1 || die "'git' is not installed."
    mkdir -p "$CONF_DIR/certs" "$BACKUP_DIR" "$BASE_DIR"
    chmod 700 "$CONF_DIR" "$CONF_DIR/certs" "$BACKUP_DIR"
    info "FIERABRAS_CONF, BACKUP_FIERABRAS and FIERABRAS_BASE are ready."

    say "Configuration file"
    if [ -e .env ] && [ ! -L .env ]; then
        die "$REPO_DIR/.env is a regular file. Move it to $ENV_FILE and run 'init' again."
    fi
    if [ -f "$ENV_FILE" ]; then
        info "$ENV_FILE already exists; it is kept as it is."
    else
        sed 's/\r$//' .env.example > "$ENV_FILE"
        info "$ENV_FILE created from .env.example. Edit it before the first start."
    fi
    chmod 600 "$ENV_FILE"
    [ -L .env ] || ln -s "../FIERABRAS_CONF/.env" .env

    say "Certificates folder"
    if [ -e certs ] && [ ! -L certs ]; then
        die "$REPO_DIR/certs is a regular folder. Move its files to $CONF_DIR/certs, remove it and run 'init' again."
    fi
    [ -L certs ] || ln -s "../FIERABRAS_CONF/certs" certs
    # .gitignore ignores the folder "certs/", not a link with that name: ignore it locally
    grep -qx '/certs' .git/info/exclude 2>/dev/null || printf '/certs\n' >> .git/info/exclude
    info "Links .env and certs created in the clone."

    say "Next steps"
    info "1. Edit $ENV_FILE (secrets, PUBLIC_SERVER_URL, SOURCE_CODE_URL)."
    info "2. HTTPS: bash scripts/tls/generate-self-signed-cert.sh <host-name> <ip-address>, and set COMPOSE_FILE in .env."
    info "3. Copy the package of base images and SHA256SUMS.txt to $BASE_DIR and run: bash scripts/deploy/fierabras-deploy.sh base"
    info "4. First start: bash scripts/deploy/fierabras-deploy.sh update"
}

cmd_base() {
    local archive="${1:-}" name
    check_tools
    if [ -z "$archive" ]; then
        archive=$(find "$BASE_DIR" -maxdepth 1 -name '*base*.tar.gz' | sort | tail -n1)
    fi
    [ -n "$archive" ] && [ -f "$archive" ] || die "Package of base images not found in $BASE_DIR."
    [ -f "$BASE_DIR/SHA256SUMS.txt" ] || die "$BASE_DIR/SHA256SUMS.txt not found. The package is not loaded without its sums."
    name=$(basename "$archive")
    [ "$(dirname "$(readlink -f "$archive")")" = "$(readlink -f "$BASE_DIR")" ] || die "The package must be in $BASE_DIR."
    grep -q -- "  $name\$" "$BASE_DIR/SHA256SUMS.txt" || die "SHA256SUMS.txt has no sum for $name."

    say "Checking the sum of $name"
    (cd "$BASE_DIR" && grep -- "  $name\$" SHA256SUMS.txt | sha256sum -c -)

    say "Loading the base images into Docker"
    docker load -i "$archive"
    info "Done. Images that the stack needs:"
    if [ -L .env ] && [ -f "$ENV_FILE" ]; then
        docker compose config --images | sed 's/^/      /'
    fi
}

do_backup() {
    local stamp marker archive
    stamp=$(date +%d%m%Y_%H%M%S)
    marker=$(mktemp)
    bash scripts/backup/atlas-backup.sh backup
    archive=$(find atlas_backups -maxdepth 1 -name 'atlas_backup_*.tar.gz' -newer "$marker" | sort | tail -n1)
    rm -f "$marker"
    [ -n "$archive" ] || die "The backup script did not write an archive."
    tar -tzf "$archive" | grep -q 'atlas_db.sql' || die "The backup archive is damaged or has no database dump."

    BACKUP_DEST="$BACKUP_DIR/fierabras_backup_$stamp"
    mkdir -p "$BACKUP_DEST"
    chmod 700 "$BACKUP_DEST"
    mv "$archive" "$BACKUP_DEST/"
    cp "$ENV_FILE" "$BACKUP_DEST/env.backup"
    printf '%s\n' "$OLD_REV" > "$BACKUP_DEST/REVISION.txt"
    (cd "$BACKUP_DEST" && sha256sum -- "$(basename "$archive")" env.backup REVISION.txt > SHA256SUMS.txt)
    chmod 600 "$BACKUP_DEST"/*
    info "Backup: $BACKUP_DEST"
    info "It contains all the data and the secrets of the installation: protect it."
    info "REMINDER: this backup is on the same server. Copying it outside the server is the responsibility of the user."
}

set_source_revision() {
    if grep -q '^SOURCE_REVISION=' "$ENV_FILE"; then
        sed -i "s|^SOURCE_REVISION=.*|SOURCE_REVISION=$NEW_REV|" "$ENV_FILE"
    else
        [ -z "$(tail -c1 "$ENV_FILE")" ] || printf '\n' >> "$ENV_FILE"
        printf 'SOURCE_REVISION=%s\n' "$NEW_REV" >> "$ENV_FILE"
    fi
    chmod 600 "$ENV_FILE"
}

wait_healthy() {
    local waited=0 state
    while :; do
        state=$(container_state "$API_CONTAINER")
        [ "$state" = "healthy" ] && return 0
        if [ "$state" = "unhealthy" ] || [ "$state" = "exited" ] || [ "$waited" -ge "$HEALTH_TIMEOUT" ]; then
            return 1
        fi
        sleep 10
        waited=$((waited + 10))
        printf '    waiting for the API (%s s, %s)\n' "$waited" "$state"
    done
}

verify() {
    local container state errors url code deployed failed=0
    wait_healthy || die "The API is not healthy. Review: docker logs --tail 200 $API_CONTAINER. To go back, see 'Roll back' in the guide."
    for container in "$DB_CONTAINER" "$MINIO_CONTAINER" "$API_CONTAINER" "$WEB_CONTAINER" "$NGINX_CONTAINER"; do
        state=$(container_state "$container")
        info "$container: $state"
        case "$state" in healthy|running) ;; *) failed=1 ;; esac
    done
    [ "$failed" = 0 ] || die "A container is not running."

    deployed=$(docker exec "$API_CONTAINER" printenv SOURCE_REVISION || true)
    [ "$deployed" = "$NEW_REV" ] || die "The API does not report the deployed revision (SOURCE_REVISION)."
    info "Revision reported by the API: $deployed"

    errors=$(docker logs --since "$START_TS" "$API_CONTAINER" 2>&1 | grep -c ' ERROR ' || true)
    if [ "$errors" != "0" ]; then
        warn "$errors lines with ERROR in the log of the API since the start. Review: docker logs --since $START_TS $API_CONTAINER"
    else
        info "No ERROR lines in the log of the API since the start."
    fi

    url=$(env_value "$ENV_FILE" PUBLIC_SERVER_URL)
    code=$(curl -ksSL -o /dev/null -w '%{http_code}' --max-time 15 "$url" 2>/dev/null || true)
    if [ "$code" = "200" ]; then
        info "Web application: HTTP 200 at the official address."
    else
        warn "The official address did not answer HTTP 200 from the server (got: ${code:-none}). Check it from a browser."
    fi
}

cmd_update() {
    local key missing_keys count
    trap on_error ERR

    STEP="checks"
    say "1/9 Checks"
    check_tools
    check_env
    check_repo
    check_disk
    check_base_images
    LOGGING=1

    STEP="fetch"
    say "2/9 New source"
    info "Remote: $(git remote get-url origin), branch $BRANCH"
    git fetch origin "$BRANCH"
    OLD_REV=$(git rev-parse HEAD)
    NEW_REV=$(git rev-parse "origin/$BRANCH")
    git merge-base --is-ancestor "$OLD_REV" "$NEW_REV" || die "The update is not a fast-forward. Stop and review the clone."
    info "Current revision: $OLD_REV"
    info "New revision:     $NEW_REV"
    if [ "$OLD_REV" = "$NEW_REV" ]; then
        if stack_running; then
            confirm "The clone is already at the newest revision. Build and restart anyway?" || cancel "nothing to update."
        fi
    else
        count=$(git rev-list --count "$OLD_REV..$NEW_REV")
        info "$count new commits (newest first, 20 at most):"
        git log --oneline -n 20 "$OLD_REV..$NEW_REV" | sed 's/^/      /'
    fi
    confirm "Continue with the deployment of $NEW_REV?" || cancel "by the user."

    STEP="backup"
    say "3/9 Backup"
    if stack_running; then
        for key in "$DB_CONTAINER" "$MINIO_CONTAINER" "$API_CONTAINER"; do
            info "$key: $(container_state "$key")"
        done
        if [ "$SKIP_BACKUP" = 1 ]; then
            confirm "--skip-backup: continue WITHOUT a backup?" || cancel "backup required."
            warn "Backup skipped at the request of the user."
        else
            do_backup
        fi
    elif docker volume inspect "$DB_VOLUME" >/dev/null 2>&1; then
        if [ "$SKIP_BACKUP" = 1 ]; then
            confirm "The stack is stopped and has data. Continue WITHOUT a backup?" || cancel "backup required."
            warn "Backup skipped at the request of the user."
        else
            die "The stack is stopped but its data volume exists: no backup can be made. Start it (docker compose up -d --no-build) and run 'update' again."
        fi
    else
        info "New installation: there is nothing to back up."
    fi

    STEP="tag images"
    say "4/9 Keep the current images"
    for key in $BUILT_IMAGES; do
        if docker image inspect "$key:local" >/dev/null 2>&1; then
            docker tag "$key:local" "$key:pre-${NEW_REV:0:8}"
            info "$key:local kept as $key:pre-${NEW_REV:0:8}"
        fi
    done

    STEP="git fast-forward"
    say "5/9 Fast-forward of the clone"
    git merge --ff-only "$NEW_REV"

    STEP="env check"
    say "6/9 Configuration"
    missing_keys=$(comm -23 <(grep -oE '^[A-Z0-9_]+=' .env.example | sort -u) <(grep -oE '^[A-Z0-9_]+=' "$ENV_FILE" | sort -u) | tr -d '=' | tr '\n' ' ')
    if [ -n "$missing_keys" ]; then
        warn "Variables of .env.example that .env does not have: $missing_keys"
        confirm "Continue with their default values?" || cancel "review .env and run 'update' again."
    else
        info ".env has all the variables of .env.example."
    fi
    set_source_revision
    info "SOURCE_REVISION updated in .env (no other line was changed)."

    STEP="build"
    say "7/9 Build of the images (several minutes)"
    docker compose build api frontend

    STEP="start"
    say "8/9 Start"
    START_TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)
    docker compose up -d --no-build

    STEP="verify"
    say "9/9 Verification"
    verify

    log_line "update" "OK"
    LOGGING=0
    say "Deployment finished: $NEW_REV"
    info "Log: $LOG_FILE"
    info "Pending, by hand: sign in from a browser and review a request, a work order and an attachment."
    if [ "$BACKUP_DEST" != "-" ]; then
        info "REMINDER: copy $BACKUP_DEST outside the server."
    fi
}

cmd_status() {
    say "Revision"
    info "Clone:  $(git rev-parse HEAD) ($(git rev-parse --abbrev-ref HEAD))"
    if [ -f "$ENV_FILE" ]; then
        info ".env:   $(env_value "$ENV_FILE" SOURCE_REVISION)"
    fi
    say "Containers"
    local container
    for container in "$DB_CONTAINER" "$MINIO_CONTAINER" "$API_CONTAINER" "$WEB_CONTAINER" "$NGINX_CONTAINER"; do
        info "$container: $(container_state "$container")"
    done
    say "Last deployments"
    if [ -f "$LOG_FILE" ]; then
        tail -n 5 "$LOG_FILE" | sed 's/^/    /'
    else
        info "(none)"
    fi
}

main() {
    local command="${1:-}" base_archive=""
    [ "$#" -gt 0 ] && shift
    while [ "$#" -gt 0 ]; do
        case "$1" in
            -y|--yes) ASSUME_YES=1 ;;
            --skip-backup) SKIP_BACKUP=1 ;;
            -h|--help) usage; exit 0 ;;
            -*) usage >&2; exit 1 ;;
            *) base_archive="$1" ;;
        esac
        shift
    done

    case "$command" in
        init)   resolve_paths; cmd_init ;;
        base)   resolve_paths; cmd_base "$base_archive" ;;
        update) resolve_paths; cmd_update ;;
        status) resolve_paths; cmd_status ;;
        -h|--help|help) usage ;;
        *) usage >&2; exit 1 ;;
    esac
}

# The whole file is parsed before main runs, so "git merge" can replace this script safely.
main "$@"
exit 0
