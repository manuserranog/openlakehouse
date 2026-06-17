"""
DAG de demostración del lakehouse (totalmente autocontenido, solo Trino).

Flujo:
  1. crear_esquema_y_datos → crea iceberg.demo.taxi e inserta filas de ejemplo
  2. construir_gold        → crea la capa gold iceberg.analytics.trips_by_vendor

Usa únicamente el provider de Trino (TrinoHook). La misma transformación
existe también como modelo dbt en dbt/ por si quieres ejecutarla con dbt-trino.
"""
from __future__ import annotations

from datetime import datetime

from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.trino.hooks.trino import TrinoHook

SEED = [
    "CREATE SCHEMA IF NOT EXISTS iceberg.demo",
    """
    CREATE TABLE IF NOT EXISTS iceberg.demo.taxi (
        trip_id       BIGINT,
        vendor_id     VARCHAR,
        trip_distance DOUBLE,
        total_amount  DOUBLE,
        pickup_ts     TIMESTAMP(6)
    )
    """,
    "DELETE FROM iceberg.demo.taxi",
    """
    INSERT INTO iceberg.demo.taxi VALUES
      (1, 'A', 3.2, 14.5, TIMESTAMP '2026-01-01 08:00:00'),
      (2, 'B', 1.1,  7.0, TIMESTAMP '2026-01-01 09:30:00'),
      (3, 'A', 8.7, 31.2, TIMESTAMP '2026-01-01 10:15:00'),
      (4, 'C', 0.6,  5.5, TIMESTAMP '2026-01-01 11:00:00')
    """,
]

GOLD = [
    "CREATE SCHEMA IF NOT EXISTS iceberg.analytics",
    "DROP TABLE IF EXISTS iceberg.analytics.trips_by_vendor",
    """
    CREATE TABLE iceberg.analytics.trips_by_vendor AS
    SELECT
        vendor_id,
        count(*)           AS num_trips,
        sum(total_amount)  AS total_revenue,
        avg(trip_distance) AS avg_distance
    FROM iceberg.demo.taxi
    GROUP BY vendor_id
    """,
]


def _run(statements):
    hook = TrinoHook(trino_conn_id="trino_default")
    for stmt in statements:
        hook.run(stmt)


with DAG(
    dag_id="demo_lakehouse",
    start_date=datetime(2026, 1, 1),
    schedule=None,
    catchup=False,
    tags=["demo", "lakehouse"],
) as dag:

    crear_datos = PythonOperator(
        task_id="crear_esquema_y_datos",
        python_callable=_run,
        op_args=[SEED],
    )

    construir_gold = PythonOperator(
        task_id="construir_gold",
        python_callable=_run,
        op_args=[GOLD],
    )

    crear_datos >> construir_gold
