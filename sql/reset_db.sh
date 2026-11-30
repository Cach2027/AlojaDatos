#!/usr/bin/env bash
# =====================================================================
# reset_db.sh — recrea la base de pruebas y carga los scripts en orden
# =====================================================================
# Borra (si existe) y vuelve a crear la base, luego ejecuta
#   01_create.sql -> 02_datos.sql -> 03_procedimientos_triggers.sql
# en ese orden obligatorio: si el 03 se carga antes que el 02, los triggers
# de historial rechazan los INSERT de datos (exigen app.usuario_id).
#
# Variables de entorno (con valores por defecto):
#   DB_NAME      nombre de la base         (alojadatos_dev)
#   DB_USER      usuario de PostgreSQL     (postgres)
#   DB_HOST      host                      (localhost)
#   DB_PORT      puerto                    (5432)
#   PGPASSWORD   contraseña (requerida si el servidor la pide)
#
# Uso:
#   PGPASSWORD=postgres ./sql/reset_db.sh
#   DB_NAME=otra_base PGPASSWORD=xxx ./sql/reset_db.sh
# =====================================================================
set -euo pipefail

DB_NAME="${DB_NAME:-alojadatos_dev}"
DB_USER="${DB_USER:-postgres}"
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"

# Carpeta donde está este script (los .sql están junto a él)
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Localiza psql: primero el del PATH, si no, rutas típicas de macOS.
PSQL="$(command -v psql || true)"
if [ -z "$PSQL" ]; then
  for c in /Library/PostgreSQL/*/bin/psql \
           /Applications/Postgres.app/Contents/Versions/*/bin/psql \
           /opt/homebrew/bin/psql /usr/local/bin/psql; do
    if [ -x "$c" ]; then PSQL="$c"; break; fi
  done
fi
if [ -z "$PSQL" ]; then
  echo "ERROR: no se encontró psql. Instala PostgreSQL o ajusta el PATH." >&2
  exit 1
fi

PSQL_BASE=("$PSQL" -U "$DB_USER" -h "$DB_HOST" -p "$DB_PORT")

echo ">> Recreando la base '$DB_NAME' en $DB_HOST:$DB_PORT (usuario $DB_USER)"
"${PSQL_BASE[@]}" -d postgres -c "DROP DATABASE IF EXISTS $DB_NAME;"
"${PSQL_BASE[@]}" -d postgres -c "CREATE DATABASE $DB_NAME;"

# ON_ERROR_STOP=1: si un script falla, el proceso se detiene con error.
run() {
  echo ">> Ejecutando $1"
  "${PSQL_BASE[@]}" -d "$DB_NAME" -v ON_ERROR_STOP=1 -q -f "$DIR/$1"
}

run 01_create.sql
run 02_datos.sql
run 03_procedimientos_triggers.sql

echo ">> Listo. Conteos de control:"
"${PSQL_BASE[@]}" -d "$DB_NAME" -c \
  "SELECT (SELECT count(*) FROM reserva) AS reservas,
          (SELECT count(*) FROM incluye) AS incluye,
          (SELECT count(*) FROM pago)    AS pagos,
          (SELECT count(*) FROM historial_estado) AS historial;"
