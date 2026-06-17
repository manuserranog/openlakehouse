# Datos de ejemplo

Coloca aquí datasets para ingestar (CSV/Parquet). Esta carpeta se monta en
Spark/Jupyter en `/home/iceberg/data`.

Ejemplo: descargar un mes de NYC Yellow Taxi (Parquet) para cargarlo como tabla:

```bash
curl -L -o data/seed/yellow_tripdata_2024-01.parquet \
  https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2024-01.parquet
```

Luego desde el notebook:

```python
df = spark.read.parquet("/home/iceberg/data/yellow_tripdata_2024-01.parquet")
df.writeTo("iceberg.demo.yellow_taxi").using("iceberg").createOrReplace()
```

> El DAG `demo_lakehouse` y el notebook `00_quickstart.ipynb` ya crean datos
> sintéticos, así que no necesitas descargar nada para la primera prueba.
