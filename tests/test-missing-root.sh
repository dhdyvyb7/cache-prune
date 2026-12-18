#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

out=$(bash "$ROOT/bin/cache-prune" --config "$ROOT/config/cache-prune.json" --root "$TMP/missing" --dry-run 2>&1)
[[ $out == *"skip missing root"* ]]
printf 'missing root test passed\n'
