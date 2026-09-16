#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../lib/config.sh
source "${ROOT_DIR}/lib/config.sh"
# shellcheck source=../lib/rotate.sh
source "${ROOT_DIR}/lib/rotate.sh"

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

test_load_config() (
  local tmp
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' EXIT
  local cfg="${tmp}/usage-rotate.json"
  cat > "$cfg" <<'JSON'
{
  "log_dir": "/tmp/rpc-usage",
  "archive_dir": "/tmp/rpc-usage-archive",
  "pattern": "usage-*.log",
  "retention_months": 3
}
JSON
  load_config "$cfg"
  [[ "$LOG_DIR" == "/tmp/rpc-usage" ]] || fail 'log_dir not loaded'
  [[ "$ARCHIVE_DIR" == "/tmp/rpc-usage-archive" ]] || fail 'archive_dir not loaded'
  [[ "$PATTERN" == "usage-*.log" ]] || fail 'pattern not loaded'
  [[ "$RETENTION_MONTHS" == "3" ]] || fail 'retention not loaded'
)

test_rotation() (
  local tmp month
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' EXIT
  month="$(date -u +%Y-%m)"
  LOG_DIR="${tmp}/logs"
  ARCHIVE_DIR="${tmp}/archive"
  PATTERN='usage-*.log'
  RETENTION_MONTHS=2
  mkdir -p -- "$LOG_DIR"
  printf 'tokens=42\n' > "$LOG_DIR/usage-${month}.log"
  rotate_month "$month" 0 >/dev/null
  [[ -s "$ARCHIVE_DIR/${month}/usage-${month}.log.gz" ]] || fail 'archive missing'
  [[ ! -s "$LOG_DIR/usage-${month}.log" ]] || fail 'source not truncated'
  rotate_month "$month" 0 >/dev/null
  [[ -s "$ARCHIVE_DIR/${month}/usage-${month}.log.gz" ]] || fail 'archive lost on rerun'
)

test_dry_run() (
  local tmp month
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' EXIT
  month="$(date -u +%Y-%m)"
  LOG_DIR="${tmp}/logs"
  ARCHIVE_DIR="${tmp}/archive"
  PATTERN='usage-*.log'
  RETENTION_MONTHS=2
  mkdir -p -- "$LOG_DIR"
  printf 'tokens=5\n' > "$LOG_DIR/usage-${month}.log"
  rotate_month "$month" 1 >/dev/null
  [[ -s "$LOG_DIR/usage-${month}.log" ]] || fail 'dry run touched source'
  [[ ! -e "$ARCHIVE_DIR/${month}/usage-${month}.log.gz" ]] || fail 'dry run wrote archive'
)

test_load_config
test_rotation
test_dry_run
printf 'ok\n'
