#!/usr/bin/env python3
"""Batch-masters raw SFX files into game-ready 44.1 kHz WAVs in assets/sfx/.

Drop raw recordings, CC0 foley cuts, or AI-generated SFX (wav/ogg/mp3/flac)
into art_source/sfx_raw/ named after the event (for example:
  art_source/sfx_raw/hit_light.wav
  art_source/sfx_raw/hit_light_2.mp3
  art_source/sfx_raw/parry.ogg
) and run:

    python3 tools/master_sfx.py                  # master everything in art_source/sfx_raw/
    python3 tools/master_sfx.py parry hit_light  # only matching events
    python3 tools/master_sfx.py --audit          # report coverage & loudness of assets/sfx/

What it does to every file (via ffmpeg):
  1. Removes DC offset / subsonic rumble below 30 Hz.
  2. Strips leading silence so combat hits trigger with zero lag.
  3. Trims trailing dead silence without chopping natural reverb tails.
  4. Normalizes to a consistent -1.0 dBFS peak with a clean soft limiter.
  5. Exports 44.1 kHz 16-bit PCM WAV into assets/sfx/<name>.wav.

Needs Python 3.10+ and ffmpeg on PATH. No pip packages required.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "art_source" / "sfx_raw"
OUT_DIR = ROOT / "assets" / "sfx"
SFX_GD = ROOT / "scripts" / "core" / "sfx.gd"
AUDIO_EXTS = {".wav", ".ogg", ".mp3", ".flac", ".aif", ".aiff", ".m4a"}
RATE = 44100


def _rel(path: Path) -> str:
    try:
        return str(path.relative_to(ROOT))
    except ValueError:
        return str(path)


def known_events() -> set[str]:
    text = SFX_GD.read_text(encoding="utf-8")
    m = re.search(r"const EVENTS := \{(.*?)\n\}", text, re.S)
    if not m:
        return set()
    return set(re.findall(r'&"([a-z0-9_]+)"\s*:', m.group(1)))


def base_event_name(stem: str) -> str:
    return re.sub(r"_[2-8]$", "", stem)


def run_cmd(cmd: list[str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(cmd, capture_output=True, text=True)


def probe_audio(path: Path) -> dict[str, float | int | str]:
    res = run_cmd([
        "ffprobe", "-v", "error", "-select_streams", "a:0",
        "-show_entries", "stream=sample_rate,channels:format=duration",
        "-of", "json", str(path),
    ])
    info: dict[str, float | int | str] = {"duration": 0.0, "rate": 0, "channels": 0, "peak_db": -99.0}
    if res.returncode == 0 and res.stdout.strip():
        data = json.loads(res.stdout)
        streams = data.get("streams") or [{}]
        info["rate"] = int(streams[0].get("sample_rate") or 0)
        info["channels"] = int(streams[0].get("channels") or 0)
        info["duration"] = float((data.get("format") or {}).get("duration") or 0.0)
    vol = run_cmd(["ffmpeg", "-hide_banner", "-i", str(path), "-af", "volumedetect", "-f", "null", "-"])
    m_peak = re.search(r"max_volume:\s*([-\d.]+)\s*dB", vol.stderr)
    if m_peak:
        info["peak_db"] = float(m_peak.group(1))
    return info


def master_file(
    src: Path,
    dst: Path,
    *,
    target_peak_db: float = -1.0,
    stereo: bool = False,
    trim_silence: bool = True,
) -> dict[str, float | int | str]:
    dst.parent.mkdir(parents=True, exist_ok=True)
    pre_filters = ["highpass=f=30"]
    if trim_silence:
        pre_filters.append("silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.002")
        pre_filters.append("areverse")
        pre_filters.append("silenceremove=start_periods=1:start_threshold=-55dB:start_silence=0.01")
        pre_filters.append("areverse")

    pre_chain = ",".join(pre_filters)
    detect = run_cmd([
        "ffmpeg", "-hide_banner", "-i", str(src),
        "-af", f"{pre_chain},volumedetect",
        "-f", "null", "-",
    ])
    m_peak = re.search(r"max_volume:\s*([-\d.]+)\s*dB", detect.stderr)
    peak_db = float(m_peak.group(1)) if m_peak else 0.0
    gain_db = max(-24.0, min(24.0, target_peak_db - peak_db))

    post_filters = list(pre_filters)
    post_filters.append(f"volume={gain_db:.2f}dB")
    post_filters.append("alimiter=limit=0.92:attack=2:release=40:level=disabled")

    channels = "2" if stereo else "1"
    res = run_cmd([
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-i", str(src),
        "-af", ",".join(post_filters),
        "-ar", str(RATE), "-ac", channels, "-c:a", "pcm_s16le",
        str(dst),
    ])
    if res.returncode != 0:
        raise RuntimeError(f"ffmpeg failed on {src.name}: {res.stderr.strip()}")
    return probe_audio(dst)


def audit(events: set[str], target_dir: Path) -> int:
    found: dict[str, list[Path]] = {}
    for p in sorted(target_dir.glob("*.wav")):
        base = base_event_name(p.stem)
        found.setdefault(base, []).append(p)

    missing = sorted(events - set(found))
    unknown = sorted(set(found) - events)
    total_files = sum(len(v) for v in found.values())

    print(f"SFX audit: {_rel(target_dir)}")
    print(f"  Events covered : {len(events) - len(missing)} / {len(events)} ({total_files} files)")
    if missing:
        print(f"  Using fallback : {', '.join(missing)}")
    if unknown:
        print(f"  Unknown files  : {', '.join(unknown)}")

    issues = 0
    for base in sorted(found):
        for p in found[base]:
            info = probe_audio(p)
            flags = []
            if info["rate"] != RATE:
                flags.append(f"rate={info['rate']}")
            if float(info["peak_db"]) > -0.1:
                flags.append(f"hot={info['peak_db']:.1f}dB")
            if float(info["peak_db"]) < -12.0:
                flags.append(f"quiet={info['peak_db']:.1f}dB")
            if float(info["duration"]) < 0.02:
                flags.append("too_short")
            if flags:
                issues += 1
                print(f"  WARN {p.name}: {', '.join(flags)} ({info['duration']:.2f}s)")
    if issues == 0:
        print("  Quality check  : all files 44.1 kHz, clean headroom, valid durations.")
    return 0 if not unknown else 1


def main() -> int:
    if not shutil.which("ffmpeg") or not shutil.which("ffprobe"):
        sys.exit("ffmpeg and ffprobe are required on PATH.")

    parser = argparse.ArgumentParser(description="Master raw SFX into assets/sfx/.")
    parser.add_argument("filters", nargs="*", help="Optional event names to process.")
    parser.add_argument("--in-dir", type=Path, default=RAW_DIR, help="Source directory of raw SFX.")
    parser.add_argument("--out-dir", type=Path, default=OUT_DIR, help="Output directory (default assets/sfx).")
    parser.add_argument("--peak", type=float, default=-1.0, help="Target peak in dBFS (default -1.0).")
    parser.add_argument("--stereo", action="store_true", help="Keep stereo instead of mono.")
    parser.add_argument("--no-trim", action="store_true", help="Keep leading/trailing silence.")
    parser.add_argument("--allow-unknown", action="store_true", help="Allow filenames not in Sfx.EVENTS.")
    parser.add_argument("--audit", action="store_true", help="Audit assets/sfx/ without writing files.")
    args = parser.parse_args()

    events = known_events()
    if args.audit:
        return audit(events, args.out_dir)

    if not args.in_dir.exists():
        args.in_dir.mkdir(parents=True, exist_ok=True)
        print(f"Created {_rel(args.in_dir)}/. Drop raw SFX files there and re-run.")
        return 0

    raw_files = sorted(p for p in args.in_dir.iterdir() if p.is_file() and p.suffix.lower() in AUDIO_EXTS)
    if args.filters:
        wanted = set(args.filters)
        raw_files = [p for p in raw_files if base_event_name(p.stem) in wanted or p.stem in wanted]

    if not raw_files:
        print(f"No matching audio files in {_rel(args.in_dir)}/.")
        return 0

    processed = 0
    for src in raw_files:
        base = base_event_name(src.stem)
        if not args.allow_unknown and base not in events:
            print(f"  SKIP {src.name} (unknown event '{base}'; pass --allow-unknown to force)")
            continue
        dst = args.out_dir / f"{src.stem}.wav"
        info = master_file(
            src,
            dst,
            target_peak_db=args.peak,
            stereo=args.stereo,
            trim_silence=not args.no_trim,
        )
        print(f"  OK   {dst.name:<24} {info['duration']:.2f}s  {info['rate']}Hz  peak {info['peak_db']:.1f}dB")
        processed += 1

    print(f"Mastered {processed} file(s) into {_rel(args.out_dir)}/.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
