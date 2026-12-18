# Twilio Node SDK — Release Plan

## ci.yml (CI)

**Triggers:** PRs to main | Push to main | Manual dispatch | Cron (Monday 9AM IST)

### Jobs

1. **lockfile-hygiene** _(all triggers)_
   - Checkout
   - [`npm-lockfile-hygiene`](https://github.com/twilio/sdk-actions/blob/main/npm-lockfile-hygiene/action.yml) — fails if internal Artifactory hosts found in lockfile

2. **test** (Node matrix) — _needs: lockfile-hygiene_ _(all triggers)_
   - Checkout
   - [Artifactory OIDC Auth](https://github.com/twilio/sdk-actions/tree/main/artifactory-oidc)
   - Setup Node + cache
   - `pnpm install --frozen-lockfile`
   - `pnpm run ci` (unit tests + security check + formatting check)
   - `pnpm build`
   - Cluster tests (pack → install → run integration tests against live Twilio APIs)
   - Matrix: `lts/*` on PRs/pushes, `[22, 24]` on cron/manual with `all`

3. **deploy-dry-run** (Release Readiness Check - Build artifact) — _needs: test_ _(cron + manual dispatch only)_
   - Checkout
   - [Artifactory OIDC Auth](https://github.com/twilio/sdk-actions/tree/main/artifactory-oidc)
   - Setup Node 24
   - `pnpm install --frozen-lockfile`
   - `pnpm build`
   - `pnpm pack` (creates tarball locally)
   - Print summary (version, artifact size)
   - **Does NOT publish**

---

## deploy.yml — Publish to npm

**Triggers:** Tag push matching `X.Y.Z*` (Librarian) | Manual dispatch on a tag (`gh workflow run deploy.yml --ref X.Y.Z -f tag=X.Y.Z`, used by `fern-release-tag.yml`)

Only stable tags (no `-`) reach the `deploy` job; prereleases are published by `rc-deploy.yml`.

### Jobs

1. **test** (Node 22, 24 matrix)
   - Checkout, Artifactory OIDC Auth, Setup Node
   - `pnpm install --frozen-lockfile`, `pnpm run ci`, `pnpm build`

2. **deploy** (Publish to npm) — _needs: test, requires `production` env approval_
   - Checkout, Artifactory OIDC Auth, Setup Node 24
   - Create GitHub Release: notes are the tag's `## [X.Y.Z]` section of `changelog.md`, else GitHub's generated notes
   - `pnpm install --frozen-lockfile`, `pnpm build`
   - Validate tag matches `package.json` version, publish to `registry.npmjs.org` (`latest`, OIDC, provenance)
   - Docker Hub `twilio/twilio-node:X.Y.Z` and `:latest`

---

## fern-release-tag.yml — Tag a merged Fern release

**Trigger:** Push to `main`

Tags the pushed commit `X.Y.Z` and dispatches `deploy.yml` on that tag only when all hold:

- the commit is the merge commit of a PR authored by `fern-api[bot]` and merged into `main`
- `package.json` `version` differs from the parent commit's
- the version is stable `X.Y.Z` (no `-`)
- tag `X.Y.Z` does not exist yet

Librarian commits never match (Librarian pushes its own tags). A tag pushed with `GITHUB_TOKEN` does not trigger `deploy.yml`'s tag push trigger, so the workflow dispatches it.

If the tag exists but `deploy.yml` never ran for it (e.g. the dispatch failed), the workflow only warns. Dispatch it by hand: `gh workflow run deploy.yml -R twilio/twilio-node --ref X.Y.Z -f tag=X.Y.Z`.

---

## Changelog

`changelog.md` (`## [X.Y.Z] - YYYY-MM-DD`, any breaking-change note, then one `### <Category>` heading per category, e.g. `### Api`, `### Library - Chore`) is the changelog. `CHANGES.md` only points to it. Fern updates `changelog.md` in its release PRs; only main releases need entries, not release candidates.

---

## End-to-end release flows

### Librarian (6.x)

| Step | Action |
| --- | --- |
| Weekly | Monday cron runs CI workflow — confirms infra is healthy (full matrix + dry run) |
| On every PR | CI workflow runs lockfile-hygiene + test (lts/*) + cluster tests |
| 1 | [ **_Librarian_** ] Bump `package.json` version on `main` |
| 2 | [ **_Librarian_** ] Push tag `X.Y.Z` |
| 3 | `deploy.yml` fires on the tag, tests run (Node 22 + 24) |
| 4 | [ **_Manual_** ] Approve `production` environment gate |
| 5 | GitHub Release created, package published to npm with provenance, Docker image pushed |
| 6 | [ **_Manual_** ] Verify: `npm view twilio@X.Y.Z` + provenance badge on npmjs.org |

### Fern (stable)

| Step | Action |
| --- | --- |
| 1 | [ **_Fern_** ] Opens a release PR to `main` (version bump in `package.json` and `.fern/metadata.json`, `changelog.md` entry for AUTO releases). Auto-merge is off. |
| 2 | [ **_Manual_** ] MANUAL releases only: the pipeline writes no changelog entry. Add a `## [X.Y.Z] - YYYY-MM-DD` section with `### <Category>` headings to `changelog.md` on the PR branch. |
| 3 | [ **_Manual_** ] Review and merge the PR |
| 4 | `fern-release-tag.yml` tags the merge commit `X.Y.Z` and dispatches `deploy.yml` |
| 5 | [ **_Manual_** ] Approve `production` environment gate |
| 6 | GitHub Release created, package published to npm with provenance, Docker image pushed |
| 7 | [ **_Manual_** ] Verify: `npm view twilio@X.Y.Z` + provenance badge on npmjs.org |

### Runbook: Librarian and Fern releases at the same time

Don't run a Librarian release and a Fern release on `main` at the same time. The second release's tag can fail `deploy.yml`'s tag/version check (the tagged `package.json` version doesn't match). Let the first release finish, then redo the second: re-run the Librarian release, or for Fern delete the failed tag and dispatch `deploy.yml` on a correct one.

### After PR #1248 merges (one-time)

1. Dispatch CI (`ci.yml`) on `main` so `deploy-dry-run` (Release Readiness Check - Build artifact) rehearses the pnpm deploy path.
2. Watch the first Librarian 6.x `deploy.yml` run.
3. Delete repo variable `RC_BASE_BRANCH` and branch `rc-staging`.

---

## Platform Team Dependencies

| Dependency | Owner | Breaks if... |
| --- | --- | --- |
| Artifactory OIDC provider (`github-actions`) | SSC / Platform | Repo renamed, org changed, trust not configured |
| `vars.ARTIFACTORY_URL` | Repo admin | Variable not set or URL changes |
| `virtual-npm-thirdparty` Artifactory repo | SSC / Artifactory admin | Repo missing, packages not proxied |
| `production` GitHub environment | Repo admin | Environment doesn't exist or approvals misconfigured |
| `ubuntu-x64` runner group | Enterprise admin | Repo not added to runner group, or runner pool down |
| npm trusted publisher | npm org admin | Not registered, or workflow filename / environment mismatch |
