#!/usr/bin/env bash
# Builds the web app into docs/ for GitHub Pages.
# Usage: tool/build_web.sh
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --release --no-web-resources-cdn
# GitHub keeps the site's own domain name in this file.
cname=$(cat docs/CNAME 2>/dev/null || true)
rm -rf docs
cp -r build/web docs
if [ -n "$cname" ]; then printf '%s' "$cname" > docs/CNAME; fi
# Look for files beside the page, so the site works both on a domain of its own
# and under /repository-name/.
sed -i.bak 's|<base href="/">|<base href="./">|' docs/index.html
rm docs/index.html.bak
grep -q '<base href="./">' docs/index.html
# Only the CanvasKit renderer is used; the rest is 20 MB of other engines.
find docs/canvaskit -mindepth 1 -maxdepth 1 ! -name canvaskit.js ! -name canvaskit.wasm ! -name chromium -exec rm -rf {} +
find docs -name '*.symbols' -delete
# Without this, GitHub Pages runs the files through Jekyll.
touch docs/.nojekyll
