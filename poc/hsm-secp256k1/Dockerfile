# PoC P29: SoftHSM2 + SunPKCS11 + secp256k1. Imagem de laboratorio, nao de producao.
FROM maven:3.9.16-eclipse-temurin-21-noble AS build
WORKDIR /src
COPY pom.xml .
RUN mvn -q -B dependency:go-offline
COPY src ./src
RUN mvn -q -B package -DskipTests

FROM eclipse-temurin:21.0.13_9-jre-noble
# softhsm2: HSM em software; opensc: pkcs11-tool para inspecionar o token
RUN apt-get update \
 && apt-get install -y --no-install-recommends softhsm2 opensc \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --system --uid 10001 --home /app poc \
 && mkdir -p /var/lib/softhsm/tokens \
 && chown -R poc:poc /var/lib/softhsm
COPY --from=build /src/target/hsm-poc.jar /app/hsm-poc.jar
COPY --from=build /src/target/lib /app/lib
COPY init-token.sh run.sh inspect-token.sh softhsm2.conf /poc/
# A configuracao padrao em /etc/softhsm e do root; o usuario da aplicacao usa a da PoC.
ENV SOFTHSM2_CONF=/poc/softhsm2.conf
USER poc
ENTRYPOINT ["sleep", "infinity"]
