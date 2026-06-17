#!/bin/bash
# Crea las bases de datos adicionales en el Postgres compartido.
# Se ejecuta automáticamente la primera vez que arranca el contenedor
# (todo lo que hay en /docker-entrypoint-initdb.d/).
set -euo pipefail

create_db() {
  local db="$1"
  echo "  -> creando base de datos '$db' (si no existe)"
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-SQL
    SELECT 'CREATE DATABASE $db'
    WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = '$db')\gexec
SQL
}

create_db "${METASTORE_DB:-metastore}"
create_db "${AIRFLOW_DB:-airflow}"
create_db "openmetadata_db"

echo "Bases de datos inicializadas."
