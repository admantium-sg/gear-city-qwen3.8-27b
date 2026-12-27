#!/usr/bin/env bash
set -uo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 1

failed=0

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

[ -s index.html ] || { echo "FAIL: index.html is missing"; failed=1; }

awk '/<script type="module">/{f=1;next} /<\/script>/{f=0} f' index.html > "$tmp/app.mjs"
[ -s "$tmp/app.mjs" ] || { echo "FAIL: the module script of index.html is empty"; failed=1; }
node --check "$tmp/app.mjs" || { echo "FAIL: the module script of index.html does not parse"; failed=1; }

node <<'NODE' || failed=1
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

bash -n auto-pi.sh || { echo "FAIL: auto-pi.sh does not parse"; failed=1; }

[ "$failed" -eq 0 ] && echo "OK: the page parses and its references resolve"

exit "$failed"
