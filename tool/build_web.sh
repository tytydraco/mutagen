#!/usr/bin/env bash
# Builds the web app into docs/ for GitHub Pages.
# Usage: tool/build_web.sh /repository-name/
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --release --no-web-resources-cdn --base-href "${1:?base path, such as /mutagen/}"
rm -rf docs
cp -r build/web docs
# Only the CanvasKit renderer is used; the rest is 20 MB of other engines.
find docs/canvaskit -mindepth 1 -maxdepth 1 ! -name canvaskit.js ! -name canvaskit.wasm ! -name chromium -exec rm -rf {} +
find docs -name '*.symbols' -delete
# Without this, GitHub Pages runs the files through Jekyll.
touch docs/.nojekyll
