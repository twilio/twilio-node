.PHONY: current-tag docker-build docker-push githooks test-install install test test-docker docs clean prettier

githooks:
	ln -sf ../../githooks/pre-commit .git/hooks/pre-commit

test-install:
	pnpm install

install: githooks
	@node --version || (echo "Node is not installed, please install Node >= 20"; exit 1);
	pnpm install

test:
	pnpm test

test-docker:
	docker build -t twilio/twilio-node .
	docker run twilio/twilio-node pnpm run ci

docs:
	pnpm typedoc

clean:
	rm -rf node_modules lib

prettier:
	pnpm prettier

API_DEFINITIONS_SHA=$(shell git log --oneline | grep Regenerated | head -n1 | cut -d ' ' -f 5)
CURRENT_TAG=$(shell expr "${GITHUB_TAG}" : ".*-rc.*" >/dev/null && echo "rc" || echo "latest")
current-tag:
	@echo ${CURRENT_TAG}

# An RC image (CURRENT_TAG=rc) is built from Fern's code: it gets no apidefs tag, so it can't move a Librarian release's.
docker-build:
	docker build -t twilio/twilio-node .
	docker tag twilio/twilio-node twilio/twilio-node:${GITHUB_TAG}
	if [ "${CURRENT_TAG}" = latest ]; then docker tag twilio/twilio-node twilio/twilio-node:apidefs-${API_DEFINITIONS_SHA}; fi
	docker tag twilio/twilio-node twilio/twilio-node:${CURRENT_TAG}

docker-push:
	docker push twilio/twilio-node:${GITHUB_TAG}
	if [ "${CURRENT_TAG}" = latest ]; then docker push twilio/twilio-node:apidefs-${API_DEFINITIONS_SHA}; fi
	docker push twilio/twilio-node:${CURRENT_TAG}
