# Apache Superset con el driver de Trino instalado (no viene por defecto).
# La imagen usa 'uv' + venv en /app/.venv (no hay pip), así que instalamos con uv.
FROM apache/superset:latest
USER root
RUN VIRTUAL_ENV=/app/.venv uv pip install "trino[sqlalchemy]"
USER superset
