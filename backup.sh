#!/usr/bin/env bash

set -Eeuo pipefail
export MSYS_NO_PATHCONV=1

readonly PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly BACKUP_DIR="$PROJECT_DIR/backups"
readonly DATABASE_BACKUP="$BACKUP_DIR/drupal-database.sql.gz"
readonly SITES_BACKUP="$BACKUP_DIR/drupal-sites.tar.gz"
readonly CHECKSUM_FILE="$BACKUP_DIR/SHA256SUMS"

cd "$PROJECT_DIR"
umask 077

log() {
  printf '[backup] %s\n' "$*"
}

fail() {
  printf '[backup] ERROR: %s\n' "$*" >&2
  exit 1
}

command -v docker >/dev/null 2>&1 || fail 'Docker is not installed.'
command -v gzip >/dev/null 2>&1 || fail 'gzip is not installed.'
command -v tar >/dev/null 2>&1 || fail 'tar is not installed.'
command -v sha256sum >/dev/null 2>&1 || fail 'sha256sum is not installed.'

[[ "$(docker inspect --format '{{.State.Running}}' mysql-db 2>/dev/null || true)" == 'true' ]] || fail 'mysql-db is not running. Run ./setup.sh first.'
[[ "$(docker inspect --format '{{.State.Running}}' drupal-site 2>/dev/null || true)" == 'true' ]] || fail 'drupal-site is not running. Run ./setup.sh first.'

mkdir -p "$BACKUP_DIR"
database_tmp="$DATABASE_BACKUP.tmp"
sites_tmp="$SITES_BACKUP.tmp"
trap 'rm -f "$database_tmp" "$sites_tmp"' EXIT

log 'Backing up the MySQL database...'
docker compose exec --no-TTY mysql-db sh -c \
  'exec mysqldump --single-transaction --quick --routines --triggers --events --set-gtid-purged=OFF --databases "$MYSQL_DATABASE" --user=root --password="$MYSQL_ROOT_PASSWORD"' \
  | gzip -9 >"$database_tmp"
gzip --test "$database_tmp"

log 'Backing up Drupal site configuration and uploaded files...'
docker compose exec --no-TTY drupal-site \
  tar --create --gzip --file=- --directory=/var/www/html sites \
  >"$sites_tmp"
tar --list --gzip --file="$sites_tmp" >/dev/null

mv "$database_tmp" "$DATABASE_BACKUP"
mv "$sites_tmp" "$SITES_BACKUP"

(
  cd "$BACKUP_DIR"
  sha256sum "$(basename "$DATABASE_BACKUP")" "$(basename "$SITES_BACKUP")" >"$(basename "$CHECKSUM_FILE")"
)

trap - EXIT
log "Database backup: $DATABASE_BACKUP"
log "Drupal files backup: $SITES_BACKUP"
log "Checksums: $CHECKSUM_FILE"
log 'Backup completed successfully.'
