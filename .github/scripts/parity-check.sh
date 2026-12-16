#!/usr/bin/env bash
# Checks that a packed twilio tarball keeps the legacy 6.x surface of a published release.
#
# Usage: parity-check.sh <candidate.tgz> [reference]
#   reference is a published version or a path to a reference .tgz; defaults to npm `latest`.
#
# Checks:
#   1. lib/ is byte-identical to the reference's lib/. With PARITY_ALLOW_LIB_DIFF=1 (PR CI, where
#      a Librarian regeneration legitimately changes lib/) a difference is only reported.
#   2. Every legacy require path (twilio, twilio/index[.js], twilio/lib, twilio/lib/<x>[.js],
#      twilio/package.json) resolves to the same file in both packages.
#   3. ESM: `import twilio from "twilio"` and `import("twilio/lib/<x>")` expose the same keys.
#   4. TypeScript: a consumer file type-checks against both packages under node10, node16 and
#      bundler resolution.
#   5. If the candidate ships core/, `twilio/core` loads under require and import. With
#      PARITY_REQUIRE_CORE=1 (RC releases) a candidate without core/ fails.
set -euo pipefail

CANDIDATE=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
REF=${2:-$(npm view twilio dist-tags.latest --registry https://registry.npmjs.org)}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
echo "Candidate: $CANDIDATE"
if [ -f "$REF" ]; then REF_SPEC=$(cd "$(dirname "$REF")" && pwd)/$(basename "$REF")
else
  # The reference comes from registry.npmjs.org: a mirror with a minimum release age (Artifactory
  # curation) hides a release for its first 48 hours.
  mkdir "$WORK/refpack"
  (cd "$WORK/refpack" && npm pack --silent --registry https://registry.npmjs.org "twilio@$REF" >/dev/null)
  REF_SPEC=$(ls "$WORK"/refpack/twilio-*.tgz)
fi
echo "Reference: $REF_SPEC"

install() { # <dir> <spec>
  mkdir -p "$1"
  (cd "$1" && echo '{"name":"parity-consumer","private":true}' > package.json \
    && npm install --no-audit --no-fund --ignore-scripts --no-package-lock "$2" typescript@5.9 @types/node@20 >/dev/null)
}
install "$WORK/cand" "$CANDIDATE"
install "$WORK/ref" "$REF_SPEC"
C="$WORK/cand/node_modules/twilio"
R="$WORK/ref/node_modules/twilio"
FAIL=0

echo "--- 1. lib/ identical"
if diff -rq "$R/lib" "$C/lib"; then echo "ok"
elif [ "${PARITY_ALLOW_LIB_DIFF:-}" = 1 ]; then echo "differs (allowed: PARITY_ALLOW_LIB_DIFF=1)"
else echo "FAIL: lib/ differs"; FAIL=1; fi

echo "--- 2. require paths"
cat > "$WORK/resolve.cjs" <<'EOF'
const fs = require("fs"), path = require("path");
const pkgDir = path.dirname(require.resolve("twilio/package.json"));
const specs = ["twilio", "twilio/index", "twilio/index.js", "twilio/lib", "twilio/package.json"];
(function walk(d) {
  for (const e of fs.readdirSync(path.join(pkgDir, d), { withFileTypes: true })) {
    const rel = path.posix.join(d, e.name);
    if (e.isDirectory()) walk(rel);
    else if (e.name.endsWith(".js")) specs.push(`twilio/${rel}`, `twilio/${rel.slice(0, -3)}`);
  }
})("lib");
// With a reference map (argv[2]), a path that resolves elsewhere still passes when it loads the
// same module object as the reference's file (e.g. exports "." -> index.js re-exporting lib/).
const ref = process.argv[2] ? JSON.parse(fs.readFileSync(process.argv[2])) : {};
const out = {};
for (const s of specs) {
  try {
    out[s] = path.relative(pkgDir, require.resolve(s));
    const r = ref[s];
    if (r && r !== out[s] && !r.startsWith("ERR") && require(s) === require(path.join(pkgDir, r))) out[s] = r;
  } catch (e) { out[s] = `ERR ${e.code}`; }
}
console.log(JSON.stringify(out));
EOF
cp "$WORK/resolve.cjs" "$WORK/cand/" && cp "$WORK/resolve.cjs" "$WORK/ref/"
(cd "$WORK/ref" && node resolve.cjs) > "$WORK/ref-paths.json"
(cd "$WORK/cand" && node resolve.cjs "$WORK/ref-paths.json") > "$WORK/cand-paths.json"
node -e '
const [r, c] = process.argv.slice(1).map((f) => JSON.parse(require("fs").readFileSync(f)));
let bad = 0;
for (const k of Object.keys(r)) if (r[k] !== c[k]) { if (bad++ < 20) console.log(`  ${k}: ref=${r[k]} cand=${c[k]}`); }
console.log(bad ? `FAIL: ${bad} of ${Object.keys(r).length} paths differ` : `ok (${Object.keys(r).length} paths)`);
process.exit(bad ? 1 : 0);
' "$WORK/ref-paths.json" "$WORK/cand-paths.json" || FAIL=1

echo "--- 3. ESM"
cat > "$WORK/esm.mjs" <<'EOF'
import twilio from "twilio";
const keys = (o) => Object.keys(o).sort().join(",");
const out = { default: keys(twilio), client: keys(twilio("AC00000000000000000000000000000000", "x")) };
for (const s of ["twilio/lib/webhooks/webhooks.js", "twilio/lib/rest/Twilio.js", "twilio/lib/twiml/VoiceResponse.js", "twilio/lib/jwt/AccessToken.js"]) {
  out[s] = keys(await import(s));
}
console.log(JSON.stringify(out));
EOF
cp "$WORK/esm.mjs" "$WORK/cand/" && cp "$WORK/esm.mjs" "$WORK/ref/"
ESM_REF=$(cd "$WORK/ref" && node esm.mjs) || ESM_REF=
ESM_CAND=$(cd "$WORK/cand" && node esm.mjs) || ESM_CAND=
if [ -n "$ESM_REF" ] && [ "$ESM_REF" = "$ESM_CAND" ]; then echo "ok"; else echo "FAIL: ESM exports differ or failed to load"; FAIL=1; fi

echo "--- 4. TypeScript"
TS_FAIL=0
cat > "$WORK/consumer.ts" <<'EOF'
import twilio from "twilio";
import Twilio from "twilio/lib/rest/Twilio";
import VoiceResponse from "twilio/lib/twiml/VoiceResponse";
import { validateRequest } from "twilio/lib/webhooks/webhooks";
const client: Twilio = twilio("AC00000000000000000000000000000000", "x");
const v: string = new VoiceResponse().toString();
const ok: boolean = validateRequest("t", "s", "u", {});
const p: Promise<unknown> = client.messages.create({ to: "+1", from: "+1", body: v });
const j = new twilio.jwt.AccessToken("AC", "SK", "s", { identity: "i" });
export { p, ok, j };
EOF
for dir in ref cand; do
  cp "$WORK/consumer.ts" "$WORK/$dir/"
  for res in "node10 commonjs" "node16 node16" "bundler esnext"; do
    set -- $res
    if ! (cd "$WORK/$dir" && npx --no-install tsc --noEmit --strict --esModuleInterop --skipLibCheck \
        --moduleResolution "$1" --module "$2" --target es2020 consumer.ts); then
      echo "FAIL: tsc ($dir, moduleResolution $1)"; TS_FAIL=1; FAIL=1
    fi
  done
done
[ $TS_FAIL -eq 0 ] && echo "ok"

echo "--- 5. twilio/core"
if [ -d "$C/core" ]; then
  if (cd "$WORK/cand" && node -e 'const c=require("twilio/core");if(!Object.keys(c).length)process.exit(1)' \
      && node --input-type=module -e 'const c=await import("twilio/core");if(!Object.keys(c).length)process.exit(1)'); then
    echo "ok"
  else echo "FAIL: twilio/core does not load"; FAIL=1; fi
elif [ "${PARITY_REQUIRE_CORE:-}" = 1 ]; then
  echo "FAIL: candidate has no core/ (PARITY_REQUIRE_CORE=1)"; FAIL=1
else
  echo "skipped (candidate has no core/)"
fi

[ $FAIL -eq 0 ] && echo "PARITY OK" || { echo "PARITY FAILED"; exit 1; }
