#!/bin/sh
# Build and run the http package tests + examples.
#
#   sh tests/run_tests.sh
#
# Needs an XPhage compiler: $XPHAGE_BIN, or `xphage` on PATH.
# $XPHAGE_HOME must point at a tree containing library/ (a release
# archive root or a compiler source tree); when unset it is derived
# from the compiler's location. The compiler's multi-file path does
# not resolve ~link, so -- exactly as XPM stages a consumer build --
# the stdlib modules and src/*.xh are passed explicitly,
# dependencies first, lib.xh last.
#
# The loopback checks need a second process (the client blocks), so
# this script starts tests/echo_server.py on 127.0.0.1 when python3
# is available. Without python3 the pure-logic checks still run and
# the loopback checks report SKIP.
set -eu

cd "$(dirname "$0")/.."
ROOT=$PWD

BIN=${XPHAGE_BIN:-xphage}
command -v "$BIN" >/dev/null 2>&1 || {
    echo "run_tests: xphage compiler not found (set XPHAGE_BIN)" >&2
    exit 1
}
BIN=$(command -v "$BIN")

if [ -z "${XPHAGE_HOME:-}" ]; then
    for cand in "$(dirname "$BIN")/.." "$(dirname "$BIN")/../.."; do
        if [ -f "$cand/library/net/net.xh" ]; then
            XPHAGE_HOME=$(cd "$cand" && pwd)
            break
        fi
    done
fi
[ -n "${XPHAGE_HOME:-}" ] && [ -f "$XPHAGE_HOME/library/net/net.xh" ] || {
    echo "run_tests: set XPHAGE_HOME to a tree containing library/" >&2
    exit 1
}
export XPHAGE_HOME
L="$XPHAGE_HOME/library"
STDLIB="$L/core/core.xh $L/string/string.xh $L/io/io.xh $L/collections/collections.xh $L/json/json.xh $L/task/task.xh $L/net/net.xh $L/os/os.xh"
PKG="$ROOT/src/url.xh $ROOT/src/headers.xh $ROOT/src/status.xh $ROOT/src/lib.xh"

TMP=$(mktemp -d)
SERVER_PID=""
cleanup() {
    [ -n "$SERVER_PID" ] && kill "$SERVER_PID" 2>/dev/null || true
    rm -rf "$TMP"
}
trap cleanup EXIT INT TERM

echo "== building tests/test_http.xp"
# shellcheck disable=SC2086
"$BIN" build -o "$TMP/test_http" $STDLIB $PKG "$ROOT/tests/test_http.xp"

echo "== pure-logic checks (offline)"
env -u XHTTP_TEST_BASE "$TMP/test_http"

if command -v python3 >/dev/null 2>&1; then
    echo "== loopback checks (127.0.0.1 echo server)"
    python3 "$ROOT/tests/echo_server.py" "$TMP/port" &
    SERVER_PID=$!
    i=0
    while [ ! -s "$TMP/port" ] && [ "$i" -lt 50 ]; do
        sleep 0.1
        i=$((i + 1))
    done
    [ -s "$TMP/port" ] || { echo "run_tests: echo server did not start" >&2; exit 1; }
    XHTTP_TEST_BASE="http://127.0.0.1:$(cat "$TMP/port")" "$TMP/test_http"
    kill "$SERVER_PID" 2>/dev/null || true
    SERVER_PID=""
else
    echo "== python3 not found: loopback checks skipped"
fi

echo "== building examples (basic.xp, modular/)"
# shellcheck disable=SC2086
"$BIN" build -o "$TMP/basic" $STDLIB $PKG "$ROOT/examples/basic.xp"
# shellcheck disable=SC2086
"$BIN" build -o "$TMP/modular" $STDLIB $PKG \
    "$ROOT/examples/modular/report.xh" "$ROOT/examples/modular/main.xp0"
echo "== running modular example (offline)"
"$TMP/modular"

echo "run_tests: all http checks passed"
