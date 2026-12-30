#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT_BIN:-$HOME/Applications/Godot/Godot.x86_64}"
OUT_DIR="$ROOT/export/web"
ZIP_PATH="$ROOT/export/bheroes-itch-html5.zip"
MUSIC_DIR="$ROOT/assets/music"
IMPORTED_DIR="$ROOT/.godot/imported"
VORBIS_Q="${WEB_MUSIC_QUALITY:-0}"

# Temporarily transcode music to smaller Ogg Vorbis so index.pck stays under
# itch.io's 200 MB per-file limit, then restore the original 192 kbps tracks.
BACKUP_DIR="$(mktemp -d "$ROOT/.web_music_backup.XXXXXX")"
mkdir -p "$BACKUP_DIR/music" "$BACKUP_DIR/imported"

restore() {
	rm -f "$MUSIC_DIR"/*.ogg
	mv "$BACKUP_DIR/music"/*.ogg "$MUSIC_DIR"/ 2>/dev/null || true
	rm -f "$IMPORTED_DIR"/*.oggvorbisstr "$IMPORTED_DIR"/*.ogg-*.md5
	mv "$BACKUP_DIR/imported"/* "$IMPORTED_DIR"/ 2>/dev/null || true
	rm -rf "$BACKUP_DIR"
}
trap restore EXIT

echo "Backing up original music tracks..."
mv "$MUSIC_DIR"/*.ogg "$BACKUP_DIR/music/"
mv "$IMPORTED_DIR"/*.oggvorbisstr "$BACKUP_DIR/imported/" 2>/dev/null || true
mv "$IMPORTED_DIR"/*.ogg-*.md5 "$BACKUP_DIR/imported/" 2>/dev/null || true

echo "Transcoding music for Web (Vorbis -q:a $VORBIS_Q)..."
export MUSIC_DIR VORBIS_Q
find "$BACKUP_DIR/music" -maxdepth 1 -name '*.ogg' -print0 | xargs -0 -P "$(nproc)" -I {} bash -c '
	src="$1"
	dst="$MUSIC_DIR/$(basename "$src")"
	ffmpeg -y -v error -i "$src" -c:a libvorbis -q:a "$VORBIS_Q" "$dst"
' _ {}

echo "Web music total: $(du -sh "$MUSIC_DIR" | cut -f1)"

echo "Re-importing compressed music and exporting Web release..."
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"
"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$ROOT" --export-release "Web" "$OUT_DIR/index.html"

PCK_BYTES="$(stat -c%s "$OUT_DIR/index.pck")"
PCK_MB="$(awk "BEGIN { printf \"%.2f\", $PCK_BYTES / 1048576 }")"
echo "index.pck size: ${PCK_MB} MB (itch.io limit: 200.00 MB)"
if [ "$PCK_BYTES" -gt 209715200 ]; then
	echo "ERROR: index.pck exceeds itch.io 200 MB limit!" >&2
	exit 1
fi

rm -f "$ZIP_PATH"
(cd "$OUT_DIR" && zip -q -r "$ZIP_PATH" . -x "*.import")

echo "Exported itch.io HTML5 zip:"
ls -lh "$ZIP_PATH"
unzip -l "$ZIP_PATH"
