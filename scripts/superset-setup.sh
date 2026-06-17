#!/usr/bin/env bash
# Crea en Superset las conexiones a Trino (catálogos del HMS) CON impersonation,
# para que la identidad del usuario logueado en Superset llegue a Trino y Ranger
# aplique sus políticas por-usuario. Idempotente.
#
#   ./scripts/superset-setup.sh
set -euo pipefail

docker exec -i superset python - <<'PY'
import requests
base="http://localhost:8088"
s=requests.Session()
tok=s.post(f"{base}/api/v1/security/login",
           json={"username":"admin","password":"admin","provider":"db","refresh":True}).json()["access_token"]
s.headers["Authorization"]=f"Bearer {tok}"
s.headers["X-CSRFToken"]=s.get(f"{base}/api/v1/security/csrf_token/").json()["result"]

existing={d["database_name"] for d in s.get(f"{base}/api/v1/database/?q=(page_size:100)").json()["result"]}
for cat in ["iceberg","delta","hive"]:
    name=f"Trino {cat} (Ranger)"
    if name in existing:
        print("ya existe:",name); continue
    r=s.post(f"{base}/api/v1/database/", json={
        "database_name":name,
        "sqlalchemy_uri":f"trino://trino:8080/{cat}",
        "impersonate_user":True,     # <-- clave: usa el usuario logueado en Superset
        "expose_in_sqllab":True,
        "allow_dml":True,
    })
    print(name,"->",r.status_code)
PY
echo "Listo. En Superset (Settings -> Database Connections) verás 'Trino iceberg/delta/hive (Ranger)'."
