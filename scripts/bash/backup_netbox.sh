#!/usr/bin/env bash
# Бэкап базы NetBox (PostgreSQL в Docker) с ротацией старых копий.
set -euo pipefail

BACKUP_DIR="${BACKUP_DIR:-/var/backups/netbox}"
KEEP_DAYS="${KEEP_DAYS:-7}"
DB_CONTAINER="${DB_CONTAINER:-netbox-postgres}"
DB_USER="${DB_USER:-netbox}"
DB_NAME="${DB_NAME:-netbox}"

log() {
  echo "$(date '+%F %T') [$1] $2"
}

mkdir -p "$BACKUP_DIR"
file="$BACKUP_DIR/netbox_$(date +%Y%m%d_%H%M%S).sql.gz"

log INFO "Старт бэкапа: $file"
if ! docker exec "$DB_CONTAINER" pg_dump -U "$DB_USER" "$DB_NAME" | gzip > "$file"; then
  rm -f "$file"
  log ERROR "pg_dump завершился с ошибкой"
  exit 1
fi
log INFO "Готово, размер: $(du -h "$file" | cut -f1)"

# Удаляем копии старше KEEP_DAYS дней
find "$BACKUP_DIR" -name 'netbox_*.sql.gz' -mtime +"$KEEP_DAYS" -delete
log INFO "Ротация выполнена, храним $KEEP_DAYS дней"