# Hive Metastore 3.1.3 (distribución completa, incluye hive-exec con el
# HiveMetaStoreAuthorizer) + Hadoop 3.3.4 (S3A/MinIO) + driver Postgres +
# plugin Hive de Apache Ranger 2.5.0 (compatible con Hive 3.1.3).
#
# El plugin se engancha como PRE-EVENT LISTENER del metastore, de modo que
# Ranger autoriza las llamadas Thrift (get_table, create_table, drop, ...).
FROM eclipse-temurin:8-jdk-jammy

ARG HIVE_VERSION=3.1.3
ARG HADOOP_VERSION=3.3.4
ARG HIVE_PLUGIN_VERSION=2.5.0
ARG POSTGRES_JDBC_VERSION=42.7.4

ENV HIVE_HOME=/opt/hive
ENV HADOOP_HOME=/opt/hadoop
ENV PATH="${PATH}:/opt/hive/bin:/opt/hadoop/bin"

RUN apt-get update && apt-get install -y --no-install-recommends \
      curl netcat postgresql-client procps && \
    rm -rf /var/lib/apt/lists/*

# --- Hive 3.1.3 y Hadoop 3.3.4 ---
RUN curl -fSL "https://archive.apache.org/dist/hive/hive-${HIVE_VERSION}/apache-hive-${HIVE_VERSION}-bin.tar.gz" \
      | tar xz -C /opt && ln -s /opt/apache-hive-${HIVE_VERSION}-bin /opt/hive
RUN curl -fSL "https://archive.apache.org/dist/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz" \
      | tar xz -C /opt && ln -s /opt/hadoop-${HADOOP_VERSION} /opt/hadoop

# --- Conflicto de Guava: Hive 3.1.3 trae guava-19, Hadoop 3.3 necesita 27+ ---
RUN rm -f /opt/hive/lib/guava-*.jar && \
    cp /opt/hadoop/share/hadoop/common/lib/guava-*.jar /opt/hive/lib/

# --- S3A (MinIO): hadoop-aws + aws-sdk-bundle al classpath de Hive ---
RUN cp /opt/hadoop/share/hadoop/tools/lib/hadoop-aws-${HADOOP_VERSION}.jar /opt/hive/lib/ && \
    cp /opt/hadoop/share/hadoop/tools/lib/aws-java-sdk-bundle-*.jar /opt/hive/lib/

# --- Driver PostgreSQL ---
RUN curl -fSL "https://repo1.maven.org/maven2/org/postgresql/postgresql/${POSTGRES_JDBC_VERSION}/postgresql-${POSTGRES_JDBC_VERSION}.jar" \
      -o /opt/hive/lib/postgresql-${POSTGRES_JDBC_VERSION}.jar

# --- Plugin Hive de Ranger 2.5.0 ---
COPY ranger-${HIVE_PLUGIN_VERSION}-hive-plugin.tar.gz /tmp/ranger-hive-plugin.tar.gz
RUN mkdir -p /opt/ranger && tar xz -f /tmp/ranger-hive-plugin.tar.gz -C /opt/ranger && \
    ln -s /opt/ranger/ranger-${HIVE_PLUGIN_VERSION}-hive-plugin /opt/ranger/ranger-hive-plugin && \
    rm -f /tmp/ranger-hive-plugin.tar.gz
COPY install.properties /opt/ranger/ranger-hive-plugin/install.properties
# enable-hive-plugin.sh copia los jars del plugin a /opt/hive/lib y genera
# ranger-hive-security.xml / ranger-hive-audit.xml en /opt/hive/conf
RUN cd /opt/ranger/ranger-hive-plugin && ./enable-hive-plugin.sh

# --- Configuración del metastore (incluye el authorizer Ranger) ---
COPY hive-site.xml /opt/hive/conf/hive-site.xml
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 9083
ENTRYPOINT ["/entrypoint.sh"]
