# tq

Print a value from a TOML file by dotted path. A small Crush CLI on the
`toml` library.

```sh
tq capsule.toml capsule.version   # 0.1.0
tq capsule.toml capsule           # the table, as key = value lines
tq capsule.toml                   # the whole document
tq --help                         # usage
```

## Behavior

- The path is table keys only. There is no array indexing:
  `versions.0.version` is a missing key, not the first element.
- Scalars print bare: strings as-is, numbers and bools via
  `conv.to_str`.
- Tables print via `toml_stringify` (`key = value` lines, `[section]`
  headers for nested tables).
- Arrays print one element per line (scalars bare, tables via
  `toml_stringify`).
- Missing file, invalid TOML, or missing key prints `tq: error: ...`
  and exits 1. Loud failure, never silent, never a partial answer.

## Capabilities

`tq` needs exactly `--fs: fs.exists, fs.read` (see `crush-run caps`).
`io.print` is ambient. No network, no other grants. Note: errors print
to stdout — 0.13.0 has no stderr print — so the non-zero exit is what
marks a failure.

## Limits

- Dotted paths split on `.`; keys containing dots are not addressable.
- Arrays of tables render with no separator between tables.
- `fs.read` is text-only; a non-UTF-8 file fails at read time.

## Tests

```sh
./run-tests.sh
```

Four stages: capability audit, crush-test suite, CLI fixture tests
(exact stdout and exit codes), `crush-pkg check`.

## Publish

Not published yet. When it is: public repo + tag, then a PR to
`nixpt/capsules` adding `packages/tq.toml` (category `cli`).
