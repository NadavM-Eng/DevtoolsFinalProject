#!/usr/bin/env bash

set -Eeuo pipefail
export MSYS_NO_PATHCONV=1

readonly PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

log() {
  printf '[cleanup] %s\n' "$*"
}

if [[ "${1:-}" != '--yes' ]]; then
  printf '%s\n' 'This removes the project containers, network, volumes, and downloaded service images.'
  read -r -p 'Continue? [y/N] ' answer
  [[ "$answer" =~ ^[Yy]$ ]] || {
    log 'Cleanup cancelled.'
    exit 0
  }
fi

log 'Removing project containers, network, volumes, and service images...'
docker compose down --volumes --remove-orphans --rmi all

for resource in mysql-db drupal-init drupal-site; do
  if docker container inspect "$resource" >/dev/null 2>&1; then
    printf '[cleanup] ERROR: Container still exists: %s\n' "$resource" >&2
    exit 1
  fi
done

for volume in devtools-mysql-data devtools-drupal-sites devtools-drupal-vendor; do
  if docker volume inspect "$volume" >/dev/null 2>&1; then
    printf '[cleanup] ERROR: Volume still exists: %s\n' "$volume" >&2
    exit 1
  fi
done

if docker network inspect devtools-net >/dev/null 2>&1; then
  printf '%s\n' '[cleanup] ERROR: Network still exists: devtools-net' >&2
  exit 1
fi

log 'Cleanup completed. The Git repository and backup files were preserved.'
