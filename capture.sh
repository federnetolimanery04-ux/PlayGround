#!/usr/bin/env bash
set -euo pipefail

timed() { /usr/bin/time -p "$@"; }

if [[ -z "${CAPTURE_URL:-}" || -z "${CAPTURE_DIR:-}" ]]; then
  echo "Set CAPTURE_URL and CAPTURE_DIR." >&2
  exit 1
fi

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
mkdir -p "$CAPTURE_DIR"

RUNTIME_DIR="${RUNTIME_DIR:-/home/runner/work/_temp/omgithub-runtime}"
export RUNTIME_DIR CAPTURE_URL CAPTURE_DIR
export CAPTURE_READY_SELECTOR="#selection"
export CAPTURE_AUTO_START="true"
export CAPTURE_STRICT="1"

if [[ -f "$RUNTIME_DIR/scripts/default-capture.mjs" ]]; then
  timed node "$RUNTIME_DIR/scripts/default-capture.mjs"
else
  echo "Temporary capture infrastructure unavailable: default-capture.mjs missing." >&2
  exit 75
fi

[[ -f "$CAPTURE_DIR/final-desktop.png" && -f "$CAPTURE_DIR/final-mobile.png" ]] || {
  echo "Rendering defect: final screenshots were not produced." >&2
  exit 1
}
