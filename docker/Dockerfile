# Spark 3.5.5, Iceberg 1.8.1 and Jupyter are already in this image.
FROM tabulario/spark-iceberg:3.5.5_1.8.1

# Two extra jars: the PostgreSQL driver, and the Spark Connect server. The download retries,
# because Maven sometimes answers "too many requests".
RUN cd /opt/spark/jars \
 && curl -fsSL --retry 6 --retry-all-errors \
      -O https://repo1.maven.org/maven2/org/postgresql/postgresql/42.7.7/postgresql-42.7.7.jar \
      -O https://repo1.maven.org/maven2/org/apache/spark/spark-connect_2.12/3.5.5/spark-connect_2.12-3.5.5.jar \
 && echo "157963d60ae66d607e09466e8c0cdf8087e9cb20d0159899ffca96bca2528460  postgresql-42.7.7.jar" | sha256sum -c \
 && echo "ad64f1d0ab7ca629ff47e208cb122a3cea8a24d96c85e0873c355112315f6668  spark-connect_2.12-3.5.5.jar" | sha256sum -c

# Reads Iceberg's Avro manifest files as JSON
RUN mkdir -p /opt/tools && curl -fsSL --retry 6 --retry-all-errors -o /opt/tools/avro-tools.jar \
      https://repo1.maven.org/maven2/org/apache/avro/avro-tools/1.12.0/avro-tools-1.12.0.jar

# The data generator uses this to write to PostgreSQL
RUN pip install --no-cache-dir psycopg2-binary==2.9.10

COPY spark-defaults.conf /opt/spark/conf/spark-defaults.conf

# Run as an ordinary user with ID 1000, the usual first user on Linux, so notebooks you save
# belong to you and not to root.
RUN useradd --create-home --uid 1000 learner && mkdir -p /work && chown learner /work
USER learner
WORKDIR /work

# The base image would start five Spark services here. We only need Jupyter.
ENTRYPOINT []
# No password, because the port is only open to this computer.
CMD ["jupyter", "lab", "--ip=0.0.0.0", "--port=8888", "--no-browser", "--IdentityProvider.token=", "--ServerApp.root_dir=/work"]
