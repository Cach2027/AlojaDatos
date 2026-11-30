#!/usr/bin/env bash
# =====================================================================
# run.sh — carga el .env y arranca la API de AlojaDatos
# =====================================================================
# Lee las variables DB_URL / DB_USER / DB_PASSWORD del archivo .env de la
# raíz y arranca Spring Boot. Si no existe .env, avisa cómo crearlo.
#
# Uso:  ./run.sh
# =====================================================================
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$DIR/.env"

if [ ! -f "$ENV_FILE" ]; then
  echo "No existe .env. Créalo copiando la plantilla:" >&2
  echo "    cp .env.example .env   # y pon tu contraseña" >&2
  exit 1
fi

# Exporta todas las variables del .env (set -a) y las descarga (set +a).
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

cd "$DIR/alojadatos-project"
exec ./mvnw spring-boot:run
