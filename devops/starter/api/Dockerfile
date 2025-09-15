# Stage 1: Build
FROM node:22.18-alpine3.22 AS builder

WORKDIR /usr/src/app

COPY package*.json ./

RUN npm install

COPY . .


# Stage 2: Production
FROM node:22.18-alpine3.22

WORKDIR /usr/src/app

COPY --from=builder /usr/src/app/node_modules ./node_modules
COPY --from=builder /usr/src/app/package.json ./package.json

COPY . .

EXPOSE 3000

CMD [ "node", "index.js" ]