# usage-rotate

Monthly gzip rotation for token usage logs. Reads a small JSON config, archives non-empty `usage-*.log` files under `archive_dir/YYYY-MM/`, then truncates the originals for the next collection window.

## Quick start

```sh
git clone https://github.com/anessaedwards/usage-rotate.git
cd usage-rotate
./bin/usage-rotate --config config/usage-rotate.json --month 2026-05
```

`usage-rotate` keeps the source files in place and only empties them after a successful gzip write.

## Flags

| flag | value | notes |
| --- | --- | --- |
| `--config PATH` | JSON file | defaults to `config/usage-rotate.json` |
| `--month YYYY-MM` | archive bucket | defaults to current UTC month |
| `--dry-run` | none | prints planned work, writes nothing |
| `-h`, `--help` | none | prints usage |

## Config

| key | type | notes |
| --- | --- | --- |
| `log_dir` | string | source directory |
| `archive_dir` | string | root for `YYYY-MM` folders |
| `pattern` | string | shell glob, for example `usage-*.log` |
| `retention_months` | integer | archive months kept after each run |

```json
{
  "log_dir": "/var/log/token-usage",
  "archive_dir": "/var/log/token-usage-archive",
  "pattern": "usage-*.log",
  "retention_months": 6
}
```

## Example

```sh
./bin/usage-rotate --config config/usage-rotate.json --month 2026-05 --dry-run
```

```text
would archive /var/log/token-usage/usage-2026-05.log -> /var/log/token-usage-archive/2026-05/usage-2026-05.log.gz
dry run: 1 file(s) would rotate
```

Non-empty source files are compressed and then truncated. Existing archive files are skipped, so reruns do not overwrite a previous gzip.

## Exit codes

| code | meaning |
| --- | --- |
| 0 | rotation completed or dry run completed |
| 2 | bad arguments, missing config, or archive failure |

## Tests

```sh
./tests/test_rotate.sh
```

The test suite uses temporary directories and checks config loading, gzip creation, truncation, and dry-run behavior.

## Limits

Archives are local only. The rotator does not parse log contents or infer endpoint names; it operates on the configured filename glob and archive month.
