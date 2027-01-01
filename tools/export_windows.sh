#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT_BIN:-$HOME/Applications/Godot/Godot.x86_64}"
OUT_DIR="$ROOT/export/windows"

mkdir -p "$OUT_DIR"
"$GODOT" --headless --path "$ROOT" --export-release "Windows Desktop" "$OUT_DIR/bheroes.exe"

echo "Exported to $OUT_DIR:"
ls -lh "$OUT_DIR/bheroes.exe" "$OUT_DIR/bheroes.pck"
