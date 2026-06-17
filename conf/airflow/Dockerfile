# Airflow con el provider de Trino preinstalado.
# Se instala con el fichero de constraints oficial para NO romper el core de
# Airflow (el truco de _PIP_ADDITIONAL_REQUIREMENTS en runtime sí lo rompía).
ARG AIRFLOW_IMAGE=apache/airflow:2.10.3
FROM ${AIRFLOW_IMAGE}

# Airflow 2.10.3 corre sobre Python 3.12 en esta imagen
RUN pip install --no-cache-dir \
      "apache-airflow-providers-trino" \
      --constraint "https://raw.githubusercontent.com/apache/airflow/constraints-2.10.3/constraints-3.12.txt"
