#!/usr/bin/env bash
# Runs the tq checks: capability audit, crush-test suite, CLI fixture
# tests, crush-pkg check. Expects a crush 0.13.0 toolchain (or set
# CRUSH_BIN), a toml-crush checkout (or set TOML_SRC), and a crush-test
# checkout (or set CRUSH_TEST_SRC).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
CRUSH_BIN="${CRUSH_BIN:-$HOME/workspace/crush-bin/crush-0.13.0-x86_64-unknown-linux-gnu}"
CRUSH_RUN="${CRUSH_RUN:-$CRUSH_BIN/crush-run}"
CRUSH_PKG="${CRUSH_PKG:-$CRUSH_BIN/crush-pkg}"
TOML_SRC="${TOML_SRC:-$HOME/workspace/toml-crush/src}"
CRUSH_TEST_SRC="${CRUSH_TEST_SRC:-$HOME/workspace/crush-test/src}"

fail() { echo "FAIL: $*" >&2; exit 1; }

run_tq() {
    "$CRUSH_RUN" run -L "$TOML_SRC" --fs --fs-root "$ROOT" --max-steps 50000000 "$ROOT/src/tq.crush" -- "$@" < /dev/null
}

echo "=== 1. Capability audit on src/tq.crush ==="
CAPS_OUT="$("$CRUSH_RUN" caps -L "$TOML_SRC" "$ROOT/src/tq.crush")"
echo "$CAPS_OUT"
echo "$CAPS_OUT" | grep -qE -- "--fs(-read-only)?: fs\.exists, fs\.read" \
    || fail "caps must list exactly fs.exists, fs.read"
echo "$CAPS_OUT" | grep -qF -- "--polyglot" \
    && fail "caps must not list polyglot"
echo "OK: tq needs only fs.exists, fs.read"

echo ""
echo "=== 2. Running tests/test_tq.crush (powered by crush-test) ==="
"$CRUSH_RUN" run -L "$ROOT/src" -L "$TOML_SRC" -L "$CRUSH_TEST_SRC" --max-steps 50000000 "$ROOT/tests/test_tq.crush" < /dev/null

echo ""
echo "=== 3. CLI fixture tests ==="
OUT="$(run_tq tests/fixtures/sample.toml capsule.version)"
[ "$OUT" = "0.1.0" ] || fail "scalar query must print 0.1.0 (got: $OUT)"
echo "OK: scalar query"

OUT="$(run_tq tests/fixtures/sample.toml capsule.meta)"
[ "$OUT" = 'owner = "nix"' ] || fail "table query must print owner line (got: $OUT)"
echo "OK: table query"

OUT="$(run_tq tests/fixtures/entry.toml versions)"
echo "$OUT" | grep -qF 'version = "0.1.0"' || fail "array query must list 0.1.0"
echo "$OUT" | grep -qF 'version = "0.1.1"' || fail "array query must list 0.1.1"
echo "$OUT" | grep -qF 'tag = "v0.1.1"' || fail "array query must list the 0.1.1 tag"
echo "OK: array-of-tables query"

OUT="$(run_tq tests/fixtures/sample.toml)"
echo "$OUT" | grep -qF 'name = "demo"' || fail "whole-doc must include the name"
echo "$OUT" | grep -qF '[capsule.meta]' || fail "whole-doc must include the meta section"
echo "OK: whole-document query"

if run_tq tests/fixtures/sample.toml capsule.nope > /tmp/tq-out.txt 2>&1; then
    fail "missing key must exit 1"
fi
grep -qF "missing key: capsule.nope" /tmp/tq-out.txt || fail "missing key must say which key"
echo "OK: missing key exits 1"

if run_tq tests/fixtures/nope.toml capsule.version > /tmp/tq-out.txt 2>&1; then
    fail "missing file must exit 1"
fi
grep -qF "no such file" /tmp/tq-out.txt || fail "missing file must say so"
echo "OK: missing file exits 1"

if run_tq tests/fixtures/bad.toml capsule > /tmp/tq-out.txt 2>&1; then
    fail "invalid TOML must exit 1"
fi
grep -qF "tq: error:" /tmp/tq-out.txt || fail "invalid TOML must print an error"
echo "OK: invalid TOML exits 1"

OUT="$(run_tq --help)"
echo "$OUT" | grep -qF "usage: tq" || fail "--help must print usage"
echo "OK: --help exits 0"

if run_tq tests/fixtures/sample.toml capsule.version extra > /tmp/tq-out.txt 2>&1; then
    fail "too many arguments must exit 1"
fi
echo "OK: too many arguments exits 1"

echo ""
echo "=== 4. crush-pkg check ==="
(cd "$ROOT" && "$CRUSH_PKG" check)

echo ""
echo "ALL TQ CHECKS PASSED."
