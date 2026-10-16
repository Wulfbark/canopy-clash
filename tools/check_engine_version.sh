#!/usr/bin/env bash
# Fails unless the given Godot binary is exactly the pinned version + checksum in ENGINE_VERSION.
set -u
BIN="${1:-${GODOT:-godot}}"
here="$(cd "$(dirname "$0")/.." && pwd)"
want_ver=$(grep '^version=' "$here/ENGINE_VERSION" | cut -d= -f2)
want_sha=$(grep '^binary_sha256=' "$here/ENGINE_VERSION" | cut -d= -f2)
got_ver=$("$BIN" --headless --version 2>/dev/null | tail -1)
got_sha=$(sha256sum "$(command -v "$BIN" || echo "$BIN")" | cut -d' ' -f1)
echo "engine version: got=$got_ver want=$want_ver"
echo "engine sha256 : got=$got_sha want=$want_sha"
if [[ "$got_ver" != "$want_ver" ]]; then echo "FAIL: engine version mismatch"; exit 1; fi
if [[ "$got_sha" != "$want_sha" ]]; then echo "FAIL: engine checksum mismatch"; exit 1; fi
echo "OK: engine pinned"
