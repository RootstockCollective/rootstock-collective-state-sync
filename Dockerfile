# Stage 1: Build
FROM node:24.23.0-alpine@sha256:c20202e30389495313c0525dea9595a486ff2b09dda6bdf40bf95706e2498a54 AS builder
WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .
RUN npm run build

# Stage 2: Runtime
FROM node:24.23.0-alpine@sha256:c20202e30389495313c0525dea9595a486ff2b09dda6bdf40bf95706e2498a54
WORKDIR /app

COPY --from=builder /app/package*.json ./
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/config ./config/

# Download AWS RDS CA certificate
RUN node -e "\
  fetch('https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem').then(async (res) => { \
    if (!res.ok) throw new Error('Failed to download RDS CA bundle: HTTP ' + res.status); \
    const pem = await res.text(); \
    if (!pem.includes('-----BEGIN CERTIFICATE-----')) throw new Error('RDS CA bundle is not a PEM file'); \
    require('fs').writeFileSync('rds-ca-cert.pem', pem); \
  })"

RUN npm ci --omit=dev

CMD ["node", "dist/app/main.js"]
