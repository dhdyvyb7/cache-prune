# shellcheck shell=bash
# Shared helpers for cache-prune.

ROOTS=()
MIN_AGE_DAYS=30
DRY_RUN=1

log() {
  printf '%s\n' "$*"
}

warn() {
  printf 'warning: %s\n' "$*" >&2
}

die() {
  printf 'error: %s\n' "$1" >&2
  exit "${2:-1}"
}

is_uint() {
  [[ ${1:-} =~ ^[0-9]+$ ]]
}

expand_home() {
  case ${1:-} in
    "~") printf '%s' "$HOME" ;;
    "~/"*) printf '%s/%s' "$HOME" "${1#~/}" ;;
    *) printf '%s' "$1" ;;
  esac
}

format_bytes() {
  local bytes=${1:-0}
  if (( bytes >= 1048576 )); then
    printf '%d.%d MiB' "$((bytes / 1048576))" "$(((bytes % 1048576) * 10 / 1048576))"
  elif (( bytes >= 1024 )); then
    printf '%d.%d KiB' "$((bytes / 1024))" "$(((bytes % 1024) * 10 / 1024))"
  else
    printf '%d B' "$bytes"
  fi
}

parse_config() {
  local config=${1:-}
  local line value

  [[ -n $config ]] || die "config path is required" 3
  [[ -f $config ]] || die "config not found: $config" 3

  ROOTS=()
  MIN_AGE_DAYS=30
  DRY_RUN=1

  while IFS= read -r line || [[ -n $line ]]; do
    if [[ $line == *'"min_age_days"'* ]]; then
      value=${line#*:}
      value=${value//[!0-9]/}
      if [[ -n $value ]]; then
        MIN_AGE_DAYS=$value
      fi
    fi
    if [[ $line == *'"dry_run"'* ]]; then
      if [[ $line == *true* ]]; then
        DRY_RUN=1
      else
        DRY_RUN=0
      fi
    fi
  done < "$config"

  while IFS= read -r value; do
    [[ -n $value ]] || continue
    ROOTS+=("$(expand_home "$value")")
  done < <(sed -n '/"roots"/,/]/p' "$config" | grep -o '"[^"]*"' | sed '1d' | tr -d '"')

  is_uint "$MIN_AGE_DAYS" || die "min_age_days must be a non-negative integer" 3
  (( ${#ROOTS[@]} > 0 )) || die "config must define at least one root" 3
}
