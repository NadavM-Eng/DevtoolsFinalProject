#!/usr/bin/env bash

set -Eeuo pipefail
export MSYS_NO_PATHCONV=1

readonly PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly BACKUP_DIR="$PROJECT_DIR/backups"
readonly DATABASE_BACKUP="$BACKUP_DIR/drupal-database.sql.gz"
readonly SITES_BACKUP="$BACKUP_DIR/drupal-sites.tar.gz"
readonly CHECKSUM_FILE="$BACKUP_DIR/SHA256SUMS"

cd "$PROJECT_DIR"

log() {
  printf '[restore] %s\n' "$*"
}

fail() {
  printf '[restore] ERROR: %s\n' "$*" >&2
  exit 1
}

command -v docker >/dev/null 2>&1 || fail 'Docker is not installed.'
command -v gzip >/dev/null 2>&1 || fail 'gzip is not installed.'
command -v sha256sum >/dev/null 2>&1 || fail 'sha256sum is not installed.'

[[ -s "$DATABASE_BACKUP" ]] || fail "Missing database backup: $DATABASE_BACKUP"
[[ -s "$SITES_BACKUP" ]] || fail "Missing Drupal files backup: $SITES_BACKUP"
[[ -s "$CHECKSUM_FILE" ]] || fail "Missing checksum file: $CHECKSUM_FILE"

log 'Verifying backup checksums...'
(
  cd "$BACKUP_DIR"
  sha256sum --check "$(basename "$CHECKSUM_FILE")"
)
gzip --test "$DATABASE_BACKUP"

log 'Starting the database container...'
docker compose up --detach mysql-db

for attempt in $(seq 1 60); do
  health="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' mysql-db 2>/dev/null || true)"
  [[ "$health" == 'healthy' ]] && break
  [[ "$health" == 'unhealthy' ]] && fail 'MySQL reported an unhealthy status.'
  sleep 2
done
[[ "${health:-}" == 'healthy' ]] || fail 'Timed out while waiting for MySQL.'

log 'Stopping Drupal before replacing its data...'
docker compose stop drupal-site >/dev/null 2>&1 || true

log 'Replacing the MySQL database from the backup...'
docker compose exec --no-TTY mysql-db sh -c \
  'exec mysql --user=root --password="$MYSQL_ROOT_PASSWORD" --execute="DROP DATABASE IF EXISTS drupal;"'
gzip --decompress --stdout "$DATABASE_BACKUP" \
  | docker compose exec --no-TTY mysql-db sh -c \
      'exec mysql --user=root --password="$MYSQL_ROOT_PASSWORD"'

log 'Replacing the Drupal sites volume from the backup...'
docker compose run --rm --no-deps --no-TTY --entrypoint sh drupal-site -c \
  'find /var/www/html/sites -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +; tar -xzf - -C /var/www/html; chown -R www-data:www-data /var/www/html/sites' \
  <"$SITES_BACKUP"

log 'Starting Drupal with the restored data...'
docker compose up --detach --no-deps drupal-site

for attempt in $(seq 1 60); do
  health="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' drupal-site 2>/dev/null || true)"
  if [[ "$health" == 'healthy' ]]; then
    log 'Restore completed successfully.'
    log 'Drupal is available at http://localhost:8080'
    exit 0
  fi
  [[ "$health" == 'unhealthy' ]] && fail 'Drupal reported an unhealthy status after the restore.'
  sleep 2
done

docker compose logs --no-color --tail=100 drupal-site
fail 'Timed out while waiting for the restored Drupal site.'
