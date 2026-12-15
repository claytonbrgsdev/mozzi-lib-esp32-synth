#!/usr/bin/env bash
# Compiles the firmware, the reference sketch and every debug sketch with arduino-cli.
# Used by CI (.github/workflows/firmware-build.yml) and locally:
#   ./scripts/compile-all.sh
# Requires the core and libraries listed in the README ("Build") to be installed.
set -euo pipefail

FQBN="${FQBN:-esp32:esp32:esp32}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

sketches=("$ROOT/esp32_synth" "$ROOT/archive/reference_unified")

# The debug sketches share one folder, but arduino-cli needs one folder per
# sketch with a matching name, so each one is copied to its own folder first.
for ino in "$ROOT"/debug/*.ino; do
  name="$(basename "$ino" .ino)"
  mkdir -p "$WORK/$name"
  cp "$ino" "$WORK/$name/"
  sketches+=("$WORK/$name")
done

failed=()
for sketch in "${sketches[@]}"; do
  echo "::group::$(basename "$sketch")"
  if arduino-cli compile --fqbn "$FQBN" --warnings default "$sketch"; then
    echo "::endgroup::"
  else
    echo "::endgroup::"
    failed+=("$(basename "$sketch")")
  fi
done

if ((${#failed[@]})); then
  echo "Failed: ${failed[*]}" >&2
  exit 1
fi
echo "All ${#sketches[@]} sketches compiled."
