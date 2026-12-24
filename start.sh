#!/usr/bin/env bash
set -euo pipefail

timed() { /usr/bin/time -p "$@"; }

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

PORT="${PORT:-3000}"
OPENCODE_WEB_DIR="${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}"
DIST_DIR="$PROJECT_DIR/dist"

mkdir -p "$OPENCODE_WEB_DIR"
mkdir -p "$DIST_DIR"

if [[ -f package-lock.json || -f npm-shrinkwrap.json ]]; then
  timed npm ci --no-audit --no-fund
else
  timed npm install --no-audit --no-fund
fi

# The game is a static bundle. Copy the source assets into the built directory.
timed npm run build
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"
cp index.html styles.css game.js server.js package.json "$DIST_DIR/"

printf '{"project":"%s","directory":"%s"}\n' "$PROJECT_DIR" "$DIST_DIR" > "$OPENCODE_WEB_DIR/deployment-output.json"

cd "$DIST_DIR"
/usr/bin/time -p node server.js
