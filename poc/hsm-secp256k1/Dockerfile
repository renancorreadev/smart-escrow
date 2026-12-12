# PoC P29: SoftHSM2 + SunPKCS11 + secp256k1. Laboratory image, not a production one.
FROM maven:3.9.16-eclipse-temurin-21-noble AS build
WORKDIR /src
COPY pom.xml .
# Dependencies in their own layer, keyed on pom.xml: the CI reuses it from the GitHub Actions cache and only reaches
# Maven Central when the pom changes. When it does, short resolver timeouts plus retries replace a single 300 s wait
# that used to fail the job whenever Central was slow.
ARG MAVEN_RESOLVER_OPTS="-Daether.connector.connectTimeout=20000 -Daether.connector.requestTimeout=60000 -Daether.connector.http.retryHandler.count=3"
RUN for attempt in 1 2 3; do \
      mvn -q -B $MAVEN_RESOLVER_OPTS dependency:go-offline && exit 0; \
      echo "dependency:go-offline failed (attempt $attempt of 3), retrying in 15 s" >&2; \
      sleep 15; \
    done; \
    exit 1
COPY src ./src
RUN mvn -q -B $MAVEN_RESOLVER_OPTS package -DskipTests

FROM eclipse-temurin:21.0.13_9-jre-noble
# softhsm2: software HSM; opensc: pkcs11-tool to inspect the token
RUN apt-get update \
 && apt-get install -y --no-install-recommends softhsm2 opensc \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --system --uid 10001 --home /app poc \
 && mkdir -p /var/lib/softhsm/tokens \
 && chown -R poc:poc /var/lib/softhsm
COPY --from=build /src/target/hsm-poc.jar /app/hsm-poc.jar
COPY --from=build /src/target/lib /app/lib
COPY init-token.sh run.sh inspect-token.sh softhsm2.conf /poc/
# The default configuration in /etc/softhsm belongs to root; the application user uses the PoC one.
ENV SOFTHSM2_CONF=/poc/softhsm2.conf
USER poc
ENTRYPOINT ["sleep", "infinity"]
