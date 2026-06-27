#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../lib/prune.sh
source "$ROOT/lib/prune.sh"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FAILS=0

ok() {
  printf 'ok: %s\n' "$1"
}

fail() {
  printf 'not ok: %s\n' "$1" >&2
  FAILS=$((FAILS + 1))
}

cache="$TMP/cache"
mkdir -p "$cache"
old_file="$cache/old-model.bin"
new_file="$cache/new-model.bin"
printf 'old' > "$old_file"
printf 'new' > "$new_file"
touch -d '40 days ago' "$old_file"
touch -d '1 day ago' "$new_file"

cfg="$TMP/cache-prune.json"
cat > "$cfg" <<EOF
{
  "roots": ["$cache"],
  "min_age_days": 30,
  "dry_run": true
}
EOF

parse_config "$cfg"
[[ ${#ROOTS[@]} -eq 1 ]] && ok "config loads one root" || fail "config root count"
[[ $MIN_AGE_DAYS -eq 30 ]] && ok "config loads age" || fail "config age"
[[ $DRY_RUN -eq 1 ]] && ok "config loads dry run" || fail "config dry run"

out=$(bash "$ROOT/bin/cache-prune" --config "$cfg" --older-than 30 --dry-run)
[[ -f $old_file ]] && ok "dry run keeps old file" || fail "dry run removed file"
[[ $out == *"would remove"* ]] && ok "dry run reports file" || fail "dry run output"

bash "$ROOT/bin/cache-prune" --config "$cfg" --older-than 30 --apply >/dev/null
[[ ! -e $old_file ]] && ok "apply removes old file" || fail "apply kept old file"
[[ -e $new_file ]] && ok "apply keeps new file" || fail "apply removed new file"

set +e
bash "$ROOT/bin/cache-prune" --config "$cfg" --older-than nope >/dev/null 2>&1
status=$?
set -e
[[ $status -eq 2 ]] && ok "invalid age exits 2" || fail "invalid age exit"

if (( FAILS > 0 )); then
  printf '%d test(s) failed\n' "$FAILS" >&2
  exit 1
fi
printf 'all tests passed\n'
