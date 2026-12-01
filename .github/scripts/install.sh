#!/usr/bin/env bash
# Installs dependencies for CI and release jobs.
# Workaround until Fern's lockfile respects a minimum release age: Artifactory curation blocks
# package versions under 48 hours old and Fern pins the newest ones, so drop the lockfile and
# resolve past the cooldown. Replace with `pnpm install --frozen-lockfile` once Fern fixes it.
set -euo pipefail
rm -f pnpm-lock.yaml
pnpm install --config.minimum-release-age=4320
