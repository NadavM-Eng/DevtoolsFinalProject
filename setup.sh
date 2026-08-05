#!/usr/bin/env bash

set -Eeuo pipefail
export MSYS_NO_PATHCONV=1

readonly PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

log() {
  printf '[setup] %s\n' "$*"
}

fail() {
  printf '[setup] ERROR: %s\n' "$*" >&2
  exit 1
}

command -v docker >/dev/null 2>&1 || fail 'Docker is not installed.'
docker info >/dev/null 2>&1 || fail 'The Docker service is not running or is not accessible.'
docker compose version >/dev/null 2>&1 || fail 'Docker Compose v2 is not available.'

log 'Pulling the official Drupal and MySQL images...'
docker compose pull

log 'Creating the project network, volumes, and containers...'
docker compose up --detach --remove-orphans

log 'Waiting for Drupal to become healthy...'
for attempt in $(seq 1 90); do
  health="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' drupal-site 2>/dev/null || true)"
  if [[ "$health" == 'healthy' ]]; then
    docker compose ps --all
    log 'Drupal is ready at http://localhost:8080'
    log 'Administrator login: demoadmin / secretpass'
    exit 0
  fi

  if [[ "$health" == 'unhealthy' ]]; then
    docker compose logs --no-color --tail=100
    fail 'Drupal reported an unhealthy status.'
  fi

  sleep 2
done

docker compose logs --no-color --tail=100
fail 'Timed out while waiting for Drupal to become ready.'
