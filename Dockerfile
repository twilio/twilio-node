FROM node:20

RUN mkdir /twilio
WORKDIR /twilio

ENV NODE_PATH /usr/local/lib/node_modules

# Copies the whole checkout (minus .dockerignore) so the same Dockerfile builds main's legacy
# layout and a v*-rc-* branch, which adds Fern's src/, tsconfig.*.json and scripts/.
COPY . .

RUN corepack enable && pnpm install --frozen-lockfile && pnpm build
RUN npm install -g .
