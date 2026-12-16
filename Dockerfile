FROM node:20

RUN mkdir /twilio
WORKDIR /twilio

ENV NODE_PATH /usr/local/lib/node_modules

# Copies the whole checkout (minus .dockerignore) so the same Dockerfile builds main's legacy
# layout and a v*-rc-* branch, which adds Fern's src/, tsconfig.*.json and scripts/.
COPY . .

# Fern's packageManager pin (pnpm@10.33.0, no hash) makes corepack verify npm's signing keys,
# which the corepack bundled with older Node 20 images lacks; a pinned corepack has them.
RUN npm install -g corepack@0.37.0 && corepack enable && pnpm install --frozen-lockfile && pnpm build
RUN npm install -g .
