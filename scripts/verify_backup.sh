#!/usr/bin/env bash
# Лабораторна робота № 5. Перевірка резервної копії: відновлення у тимчасову БД і порівняння кількості рядків.
# Запуск:  ./scripts/verify_backup.sh [файл.sql.gz]     (без аргументу береться найновіша копія)
set -uo pipefail
cd "$(dirname "$0")/.."
source .env

DB="${MYSQL_DATABASE:-pcshop}"
VERIFY_DB="${DB}_verify"
BACKUP_DIR="${BACKUP_DIR:-./backups}"
FILE="${1:-$(ls -1t "$BACKUP_DIR"/"${DB}"_*.sql.gz 2>/dev/null | head -n1)}"

if [ -z "$FILE" ] || [ ! -f "$FILE" ]; then
  echo "Копію не знайдено. Спершу виконайте scripts/backup.sh" >&2
  exit 2
fi

rootsql() {
  docker compose exec -T primary sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$@" 2>/dev/null' sh "$@"
}

cleanup() { rootsql -e "DROP DATABASE IF EXISTS \`$VERIFY_DB\`"; }
trap cleanup EXIT

echo "Файл копії: $FILE"
rootsql -e "DROP DATABASE IF EXISTS \`$VERIFY_DB\`; CREATE DATABASE \`$VERIFY_DB\` CHARACTER SET utf8mb4"
gunzip -c "$FILE" | rootsql "$VERIFY_DB"

TABLES="$(rootsql -N -B -e "SELECT table_name FROM information_schema.tables WHERE table_schema='$DB' AND table_type='BASE TABLE' ORDER BY table_name")"

printf "%-20s %9s %9s  %s\n" TABLE ORIGINAL RESTORED RESULT
BAD=0
for T in $TABLES; do
  A="$(rootsql -N -B -e "SELECT COUNT(*) FROM \`$DB\`.\`$T\`" | tr -d '\r')"
  B="$(rootsql -N -B -e "SELECT COUNT(*) FROM \`$VERIFY_DB\`.\`$T\`" | tr -d '\r')"
  if [ "$A" = "$B" ]; then R=OK; else R=MISMATCH; BAD=1; fi
  printf "%-20s %9s %9s  %s\n" "$T" "$A" "$B" "$R"
done

if [ "$BAD" -eq 0 ]; then
  echo "Копія придатна до відновлення."
else
  echo "УВАГА: є розбіжності, копія непридатна." >&2
  exit 1
fi
