# Apache Ranger — gobernanza del Trino del lakehouse

> Este montaje **reutiliza el Apache Ranger oficial** ya compilado en
> `~/ranger/dev-support/ranger-docker` (Ranger 3.0.0-SNAPSHOT, **con Kerberos**,
> red `rangernw`). No usamos imágenes propias de Ranger.

## 1. Arrancar el core de Ranger

```bash
cd ~/ranger/dev-support/ranger-docker
RANGER_DB_TYPE=postgres docker compose -f docker-compose.ranger.yml up -d
# Admin: http://localhost:6080  (admin / rangerR0cks!)
```

Servicios: `ranger` (admin), `ranger-postgres`, `ranger-solr`, `ranger-zk`, `ranger-kdc`.

> Nota: el Postgres del lakehouse se publica en el host en **5433** para no chocar
> con el Postgres de Ranger (5432). Internamente sigue en 5432.

## 2. Registrar el servicio `trino` en Ranger

```bash
curl -s -u admin:rangerR0cks! -X POST http://localhost:6080/service/public/v2/api/service \
  -H "Content-Type: application/json" \
  -d '{"name":"trino","type":"trino","configs":{
        "username":"admin",
        "jdbc.driverClassName":"io.trino.jdbc.TrinoDriver",
        "jdbc.url":"jdbc:trino://trino:8080"}}'
```

## 3. Permitir que el plugin descargue políticas (SOLO LAB)

El Ranger admin kerberizado rechaza la descarga sin autenticar
(`"Unauthenticated access not allowed"`). Como el Trino del lakehouse **no usa
Kerberos**, habilitamos la descarga no autenticada (debilita la auth de Ranger,
aceptable solo en local):

```bash
SITE=/opt/ranger/admin/ews/webapp/WEB-INF/classes/conf/ranger-admin-site.xml
docker exec -u root ranger bash -c "sed -i 's#</configuration>#  <property><name>ranger.admin.allow.unauthenticated.download.access</name><value>true</value></property>\n</configuration>#' $SITE"
# Reiniciar el admin (el contenedor; el cambio sobrevive a start/stop, NO a un recreate):
docker restart ranger
```

> ⚠️ Esta edición vive en la capa de escritura del contenedor: **se pierde si
> recreas `ranger`** (no si lo paras/arrancas). Para hacerlo permanente, añade la
> propiedad a la plantilla `conf.dist/ranger-admin-site.xml` de la imagen.

## 4. Activar el plugin en el Trino del lakehouse

```bash
docker compose -f docker-compose.yml -f docker-compose.ranger.yml up -d trino
```

Esto conecta Trino también a `rangernw` y monta `conf/trino/ranger/*`
(`access-control.properties` + los 3 XML). La autorización va por REST a
`http://ranger:6080`; el **audit se queda en log4j** (logs de Trino), no en el
Solr kerberizado de Ranger.

## 5. Comprobar el enforcement

```bash
# admin tiene la política por defecto del servicio → PERMITIDO
docker exec trino trino --user admin --execute "SELECT count(*) FROM iceberg.analytics.trips_by_vendor"
# bob no tiene política → DENEGADO
docker exec trino trino --user bob   --execute "SELECT 1"
#   → Access Denied: Principal bob cannot become user bob
```

Para dar acceso a otros usuarios o probar **column-masking / row-level filter**,
crea políticas en el servicio `trino` desde la UI de Ranger.

## Implicaciones (con el plugin activo)

- El Trino del lakehouse pasa a ser **default-deny**: solo `admin` (y quien tenga
  política) puede consultar. El DAG de Airflow ya conecta como `admin`, así que sigue OK.
- **Spark/Jupyter NO está gobernado**: escribe directo a HMS+MinIO, sin pasar por
  Trino. Gobernar esa ruta requeriría el plugin Hive en el Metastore.
- Para **desactivar** Ranger en Trino y volver al modo abierto:
  `docker compose -f docker-compose.yml up -d --force-recreate trino`.
