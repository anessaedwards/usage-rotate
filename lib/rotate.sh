#!/usr/bin/env bash
# shellcheck shell=bash

cutoff_month() {
  local retention="$1"
  python3 - "$retention" <<'PY'
from datetime import date
import sys

months = int(sys.argv[1])
today = date.today()
index = today.year * 12 + today.month - 1 - (months - 1)
year, month = divmod(index, 12)
print(f"{year:04d}-{month + 1:02d}")
PY
}

prune_archives() {
  local retention="$1"
  local dry_run="$2"
  local cutoff
  cutoff="$(cutoff_month "$retention")" || return 2
  local dir name
  for dir in "$ARCHIVE_DIR"/*; do
    [[ -d "$dir" ]] || continue
    name="$(basename -- "$dir")"
    [[ "$name" =~ ^[0-9]{4}-[0-9]{2}$ ]] || continue
    if [[ "$name" < "$cutoff" ]]; then
      if (( dry_run == 1 )); then
        printf 'would prune %s\n' "$dir"
      else
        rm -rf -- "$dir"
      fi
    fi
  done
}

rotate_month() {
  local month="$1"
  local dry_run="$2"
  local target_dir="${ARCHIVE_DIR}/${month}"
  local file base dest tmp
  local count=0

  if [[ ! -d "$LOG_DIR" ]]; then
    printf 'log dir not found: %s\n' "$LOG_DIR" >&2
    return 2
  fi

  if (( dry_run == 0 )); then
    mkdir -p -- "$target_dir"
  fi

  while IFS= read -r -d '' file; do
    [[ -s "$file" ]] || continue
    base="$(basename -- "$file")"
    dest="${target_dir}/${base}.gz"
    if [[ -e "$dest" ]]; then
      printf 'skip existing %s\n' "$dest"
      continue
    fi
    if (( dry_run == 1 )); then
      printf 'would archive %s -> %s\n' "$file" "$dest"
      count=$((count + 1))
      continue
    fi
    tmp="${dest}.tmp.$$"
    if gzip -c -- "$file" > "$tmp"; then
      mv -- "$tmp" "$dest"
      : > "$file"
      count=$((count + 1))
    else
      rm -f -- "$tmp"
      printf 'gzip failed: %s\n' "$file" >&2
      return 2
    fi
  done < <(find "$LOG_DIR" -maxdepth 1 -type f -name "$PATTERN" -print0)

  if (( dry_run == 1 )); then
    printf 'dry run: %d file(s) would rotate\n' "$count"
  else
    printf 'rotated %d file(s) into %s\n' "$count" "$target_dir"
    prune_archives "$RETENTION_MONTHS" "$dry_run"
  fi
}
