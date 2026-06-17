#!/bin/bash
set -e
export HADOOP_HOME=/opt/hadoop
export HIVE_HOME=/opt/hive

echo "[entrypoint] esperando a PostgreSQL..."
until pg_isready -h postgres -U postgres >/dev/null 2>&1; do sleep 3; done

echo "[entrypoint] creando base 'metastore313' si no existe..."
PGPASSWORD=postgres psql -h postgres -U postgres -tc \
  "SELECT 1 FROM pg_database WHERE datname='metastore313'" | grep -q 1 || \
  PGPASSWORD=postgres psql -h postgres -U postgres -c "CREATE DATABASE metastore313"

echo "[entrypoint] verificando esquema del metastore..."
if ! "$HIVE_HOME/bin/schematool" -dbType postgres -info >/dev/null 2>&1; then
  echo "[entrypoint] inicializando esquema Hive 3.1.3 en postgres..."
  "$HIVE_HOME/bin/schematool" -dbType postgres -initSchema
fi

echo "[entrypoint] arrancando Hive Metastore 3.1.3 (con autorización Ranger)..."
exec "$HIVE_HOME/bin/hive" --service metastore
