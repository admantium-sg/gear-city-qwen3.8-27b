#!/usr/bin/env bash
# The checks of the repository: the single page app has to parse and every
# local file it names has to exist. The ci-gate of the repository is this script.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() { echo "FAIL: $*" >&2; exit 1; }

[ -s index.html ] || fail "index.html is missing"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# The inline module script of the page has to parse as an ES module.
awk '/<script type="module">/{f=1;next} /<\/script>/{f=0} f' index.html > "$tmp/app.mjs"
[ -s "$tmp/app.mjs" ] || fail "the module script of index.html is empty"
node --check "$tmp/app.mjs" || fail "the module script of index.html does not parse"

# The import map of the page has to be valid JSON, has to map three and every
# local file it names has to exist.
node <<'NODE' || fail "the import map or a reference of index.html is broken"
const fs = require("node:fs");
const html = fs.readFileSync("index.html", "utf8");

const map = html.match(/<script type="importmap">([\s\S]*?)<\/script>/);
if (!map) {
  console.error("the page has no import map");
  process.exit(1);
}
const imports = JSON.parse(map[1]).imports || {};
if (!imports.three) {
  console.error("the import map does not map three");
  process.exit(1);
}

const local = (ref) => ref.startsWith("./") || ref.startsWith("../");
for (const target of Object.values(imports)) {
  if (local(target) && !fs.existsSync(target)) {
    console.error(`the import map names the missing file ${target}`);
    process.exit(1);
  }
}
for (const [, ref] of html.matchAll(/(?:src|href)="([^"]+)"/g)) {
  if (/^(https?:|data:|#|mailto:)/.test(ref)) continue;
  if (!fs.existsSync(ref)) {
    console.error(`the page names the missing file ${ref}`);
    process.exit(1);
  }
}
NODE

# The driver of the local model has to parse.
bash -n auto-pi.sh || fail "auto-pi.sh does not parse"

echo "OK: the page parses and its references resolve"
