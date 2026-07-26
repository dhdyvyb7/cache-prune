# cache-prune

`cache-prune` finds old model and package cache files, shows what a dry run would remove, and only deletes them when you pass `--apply`. It is a small Bash tool that reads a JSON config file and skips roots that do not exist.

## Quick start

Run a dry run against the sample config:

```bash
bin/cache-prune --config config/cache-prune.json --older-than 30 --dry-run
```

Sample output:

```text
root: /tmp/cache-prune-demo/models (older than 30 days)
would remove 12.4 MiB /tmp/cache-prune-demo/models/old-model.bin
dry run: 1 file(s), 12.4 MiB reclaimable
```

Remove the same files after checking the list:

```bash
bin/cache-prune --config config/cache-prune.json --older-than 30 --apply
```

## How it works

The tool loads `roots` from the config file, then calls `find` with `-mtime` for each root. A root can be a model cache, a package cache, or any directory you control.

- `--dry-run` is the default and never deletes files.
- `--apply` deletes matching regular files.
- `--older-than DAYS` overrides `min_age_days` from the config.
- Missing roots are skipped with a warning instead of failing the whole run.

Only files older than the age threshold are selected. Directories are left in place so empty cache folders can be reused.

## Configuration

`config/cache-prune.json` is a small JSON object:

```json
{
  "roots": ["/tmp/cache-prune-demo/models"],
  "min_age_days": 30,
  "dry_run": true
}
```

| Key | Type | Meaning |
| --- | --- | --- |
| `roots` | array of strings | Cache directories to scan |
| `min_age_days` | number | Default age threshold in days |
| `dry_run` | boolean | Default mode when no flag is given |

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Run completed |
| 2 | Bad command-line option or age value |
| 3 | Config file missing or invalid |

## Development and tests

Run the shell tests from the repository root:

```bash
tests/run-tests.sh
```

The tests create temporary cache directories, check dry-run behaviour, and confirm that `--apply` removes only old files.

## Limits

The parser expects the JSON shape shown above and does not follow symlinked roots. It also relies on `find -mtime`, so age is counted in whole days.
