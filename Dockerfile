FROM node:20

RUN mkdir /twilio
WORKDIR /twilio

ENV NODE_PATH /usr/local/lib/node_modules

COPY src ./src
COPY spec ./spec
COPY examples ./examples
COPY index.* package.json pnpm-lock.yaml pnpm-workspace.yaml babel.config.js tsconfig.json ./

RUN corepack enable && pnpm install --frozen-lockfile && pnpm build
RUN npm install -g .
