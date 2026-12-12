# Simulador do banco (laboratorio). Nao e imagem de producao.
FROM node:24.24.0-trixie-slim
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund
COPY src ./src
RUN mkdir -p /data && chown node:node /data
USER node
EXPOSE 8443
CMD ["node", "src/server.mjs"]
