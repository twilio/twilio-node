#!/usr/bin/env bash
# Installs dependencies for CI and release jobs from the committed lockfile, which Fern resolves
# with minimumReleaseAge so Artifactory curation (no versions under 48 hours old) accepts it.
set -euo pipefail
pnpm install --frozen-lockfile
