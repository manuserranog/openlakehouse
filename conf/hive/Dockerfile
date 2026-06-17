# Hive Metastore standalone con soporte S3A (MinIO) y driver PostgreSQL.
# La imagen base apache/hive no incluye el driver de Postgres ni siempre
# las dependencias S3A, así que las añadimos aquí.
# OJO: la imagen base no trae curl/wget → usamos ADD (BuildKit descarga la URL).
ARG HIVE_IMAGE=apache/hive:4.0.1
FROM ${HIVE_IMAGE}

USER root

# Versiones alineadas con Hadoop 3.3.x que usa Hive 4.0
ARG HADOOP_AWS_VERSION=3.3.6
ARG AWS_SDK_BUNDLE_VERSION=1.12.367
ARG POSTGRES_JDBC_VERSION=42.7.4

ADD https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/${HADOOP_AWS_VERSION}/hadoop-aws-${HADOOP_AWS_VERSION}.jar /opt/hive/lib/
ADD https://repo1.maven.org/maven2/com/amazonaws/aws-java-sdk-bundle/${AWS_SDK_BUNDLE_VERSION}/aws-java-sdk-bundle-${AWS_SDK_BUNDLE_VERSION}.jar /opt/hive/lib/
ADD https://repo1.maven.org/maven2/org/postgresql/postgresql/${POSTGRES_JDBC_VERSION}/postgresql-${POSTGRES_JDBC_VERSION}.jar /opt/hive/lib/

# ADD desde URL deja los ficheros con permisos restrictivos: hazlos legibles
RUN chmod 0644 \
      /opt/hive/lib/hadoop-aws-${HADOOP_AWS_VERSION}.jar \
      /opt/hive/lib/aws-java-sdk-bundle-${AWS_SDK_BUNDLE_VERSION}.jar \
      /opt/hive/lib/postgresql-${POSTGRES_JDBC_VERSION}.jar

USER hive
