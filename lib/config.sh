#!/usr/bin/env bash
# shellcheck shell=bash

load_config() {
  local path="$1"
  if [[ ! -f "$path" ]]; then
    printf 'config not found: %s\n' "$path" >&2
    return 2
  fi

  local assignments
  if ! assignments="$(python3 - "$path" <<'PY'
import json
import shlex
import sys

path = sys.argv[1]
try:
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
except (OSError, json.JSONDecodeError) as exc:
    print(f"config parse error: {exc}", file=sys.stderr)
    raise SystemExit(2)

required = {
    "log_dir": str,
    "archive_dir": str,
    "pattern": str,
    "retention_months": int,
}
for key, expected in required.items():
    value = data.get(key)
    if not isinstance(value, expected) or isinstance(value, bool):
        print(f"config field {key!r} has wrong type", file=sys.stderr)
        raise SystemExit(2)

if data["retention_months"] < 1:
    print("retention_months must be positive", file=sys.stderr)
    raise SystemExit(2)

for key in ("log_dir", "archive_dir", "pattern"):
    print(f"export {key.upper()}={shlex.quote(data[key])}")
print(f"export RETENTION_MONTHS={data['retention_months']}")
PY
)"; then
    return 2
  fi
  # Values are shell-quoted by Python before evaluation.
  eval "$assignments"
}
