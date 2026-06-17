#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────
#  Construye las imágenes de Apache Ranger desde el repo oficial.
#  Apache Ranger NO publica imágenes en Docker Hub: hay que compilarlas.
#  Esto descarga el repo y ejecuta el build de Maven dentro de Docker.
#
#  Uso:   ./scripts/setup-ranger.sh
#  Tarda bastante la primera vez (compila Ranger con Maven).
# ─────────────────────────────────────────────────────────────────────
set -euo pipefail

RANGER_TAG="${RANGER_TAG:-release-ranger-2.5.0}"
SRC_DIR="$(cd "$(dirname "$0")/.." && pwd)/ranger-src"

if [ ! -d "$SRC_DIR" ]; then
  echo ">> Clonando apache/ranger ($RANGER_TAG)..."
  git clone --depth 1 --branch "$RANGER_TAG" https://github.com/apache/ranger.git "$SRC_DIR"
else
  echo ">> Repo ya presente en $SRC_DIR"
fi

cd "$SRC_DIR/dev-support/ranger-docker"

echo ">> Construyendo Ranger (base + admin + solr). Esto compila con Maven..."
# El repo trae varios compose: base, ranger (admin+db+solr), y plugins (hive, trino).
docker compose \
  -f docker-compose.ranger-base.yml \
  -f docker-compose.ranger.yml \
  build

echo
echo "✅ Imágenes de Ranger construidas."
echo "   Para arrancar Ranger junto al lago:"
echo "     docker compose -f docker-compose.yml -f docker-compose.ranger.yml up -d"
echo
echo "   Ranger Admin → http://localhost:6080  (admin / rangerR0cks!)"
