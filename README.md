# openlakehouse

Lakehouse de **laboratorio** 100% open source sobre Docker Compose: **MinIO** (S3) +
**Hive Metastore** + **Trino** + **Spark/Jupyter**, con **Apache Ranger** (gobernanza),
**Airflow** (orquestación), **OpenMetadata** (catálogo) y **CloudBeaver/Superset**
(exploración). Soporta tablas **Iceberg** y **Delta** a la vez sobre el mismo catálogo
y almacenamiento.

> ⚠️ **Solo para uso local / experimentación.** Las credenciales del repo (`.env`,
> configs) son valores por defecto de laboratorio (`minioadmin`, `admin`, etc.).
> **No usar tal cual en ningún entorno expuesto a internet.**

## ⚠️ Requisitos de memoria

El stack completo es **pesado**. Tu WSL2 tiene ~8 GB, así que **no arranques todo a
la vez**. Recomendado: ampliar la RAM de WSL2 editando `C:\Users\<tú>\.wslconfig`:

```ini
[wsl2]
memory=16GB
processors=4
```

y reiniciar WSL (`wsl --shutdown`). Con 8 GB, arranca por bloques (ver abajo).

## Arranque por fases

```bash
# Fase 1+2 — núcleo: lago + catálogo + cómputo (MinIO, Postgres, HMS, Trino, Spark/Jupyter)
docker compose up -d
#  La primera vez construye la imagen del Metastore y Spark descarga Delta.

# Fase 3 — gobernanza (Apache Ranger). Antes hay que construir sus imágenes:
./scripts/setup-ranger.sh
docker compose -f docker-compose.yml -f docker-compose.ranger.yml up -d \
  ranger-db ranger-solr ranger-admin trino

# Fase 4a — orquestación (Airflow, ligero)
docker compose -f docker-compose.yml -f docker-compose.airflow.yml up -d \
  airflow-init airflow-webserver airflow-scheduler

# Fase 4b — catálogo (OpenMetadata, el más pesado: mejor solo)
docker compose -f docker-compose.yml -f docker-compose.openmetadata.yml up -d \
  opensearch openmetadata-migrate openmetadata-server
```

Parar todo: `docker compose -f docker-compose.yml -f ... down` (añade `-v` para borrar volúmenes).

## Puertos y credenciales

| Servicio          | URL                      | Credenciales                         |
|-------------------|--------------------------|--------------------------------------|
| MinIO (consola)   | http://localhost:9001    | `minioadmin` / `minioadmin`          |
| MinIO (API S3)    | http://localhost:9000    | idem                                 |
| PostgreSQL        | localhost:**5433**       | `postgres` / `postgres` (5432 lo usa Ranger) |
| Hive Metastore    | thrift://localhost:9083  | —                                    |
| Trino             | http://localhost:8080    | usuario `admin` (sin password)       |
| Jupyter (Spark)   | http://localhost:8888    | sin token (imagen tabulario)         |
| Spark UI          | http://localhost:4040    | —                                    |
| Ranger Admin      | http://localhost:6080    | `admin` / `rangerR0cks!`             |
| Solr (audits)     | http://localhost:8983    | —                                    |
| Airflow           | http://localhost:8081    | `admin` / `admin`                    |
| OpenMetadata      | http://localhost:8585    | `admin@open-metadata.org` / `admin`  |

## Estructura

```
docker-compose.yml              # núcleo (MinIO, Postgres, HMS, Trino, Spark/Jupyter)
docker-compose.ranger.yml       # override: Ranger Admin + Solr + BD + plugin Trino
docker-compose.airflow.yml      # override: Airflow LocalExecutor
docker-compose.openmetadata.yml # override: OpenMetadata + OpenSearch
.env                            # credenciales y versiones
conf/                           # configs de hive, trino, spark, ranger
dags/                           # DAGs de Airflow (demo_lakehouse)
dbt/                            # proyecto dbt-trino (capa gold)
notebooks/                      # Jupyter (00_quickstart.ipynb)
data/seed/                      # datasets de ejemplo
scripts/                        # init de Postgres y build de Ranger
```

## Formatos de tabla: Iceberg **y** Delta

Conviven sin conflicto:
- **Trino** los expone como catálogos distintos: `iceberg.*` y `delta.*` (más `hive.*`
  para Parquet clásico), todos sobre el mismo HMS + MinIO.
- **Spark** carga ambas extensiones (`conf/spark/spark-defaults.conf`): catálogo
  `iceberg` para Iceberg y `spark_catalog` (Delta) por defecto.

Recomendación: **Iceberg como formato principal** (mejor soporte en Trino, time travel,
evolución de esquema) y Delta para compatibilidad/experimentación.

## Verificación end-to-end

1. **Storage**: en http://localhost:9001 existe el bucket `warehouse`.
2. **Iceberg vía Trino** (`docker exec -it trino trino`):
   ```sql
   CREATE SCHEMA IF NOT EXISTS iceberg.demo;
   CREATE TABLE iceberg.demo.t (id int, v double);
   INSERT INTO iceberg.demo.t VALUES (1, 1.5);
   SELECT * FROM iceberg.demo.t;
   ```
3. **Delta vía Spark**: ejecuta `notebooks/00_quickstart.ipynb` (crea tabla Delta en MinIO).
4. **Ranger**: ejecuta el notebook **`notebooks/01_ranger_governance.ipynb`** (en Jupyter,
   http://localhost:8888). Crea `iceberg.demo.customers`, da a `bob` lectura con **email
   enmascarado**, y muestra admin (claro) vs bob (enmascarado) vs carol (denegado).
   Detalles y setup en `conf/ranger/README.md`.
5. **Airflow**: en http://localhost:8081 activa y ejecuta el DAG `demo_lakehouse`
   (crea datos + corre dbt → `iceberg.analytics.trips_by_vendor`).
6. **OpenMetadata**: en http://localhost:8585 configura un *ingestion* hacia Trino y
   verás las tablas Iceberg/Delta con su esquema y linaje.

## Recomendaciones / extras

- **dbt-trino** (ya incluido): capas silver/gold versionadas; orquestado por Airflow.
- **Cliente SQL**: `docker exec -it trino trino`, o DBeaver en el host contra `localhost:8080`.
- **Dataset real**: NYC Taxi (ver `data/seed/README.md`).
- **Observabilidad (opcional)**: Prometheus + Grafana (Trino y MinIO exponen métricas).
- **Catálogo alternativo**: Nessie / Iceberg REST Catalog (versionado tipo git) si algún
  día quieres sustituir HMS.

## Troubleshooting

- **Spark tarda en arrancar**: la primera vez descarga el paquete de Delta (internet).
- **HMS no levanta**: revisa que Postgres esté `healthy`; el esquema se inicializa solo
  (idempotente en Hive 4). Logs: `docker logs hive-metastore`.
- **Trino + Ranger**: el plugin nativo necesita Trino ≥474 y Ranger ≥2.5.0; el servicio
  `trino` debe existir en Ranger con el nombre de `ranger.service-name`.
- **Poca RAM**: arranca solo el bloque que necesites; OpenMetadata + OpenSearch solos.
