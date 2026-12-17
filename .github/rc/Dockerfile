# RC image, built by .github/workflows/rc-deploy.yml from the verified tarball only.
# node:24 is pinned to its multi-arch index digest; Dependabot (.github/dependabot.yml) bumps it.
FROM node:24@sha256:2eff7bfe375e165896a9398f15ec98647a1882909c9fb31fca16dd3e1dfe3624
ENV NODE_PATH=/usr/local/lib/node_modules
COPY twilio.tgz /tmp/twilio.tgz
RUN npm install -g --ignore-scripts /tmp/twilio.tgz && rm /tmp/twilio.tgz
WORKDIR /twilio
