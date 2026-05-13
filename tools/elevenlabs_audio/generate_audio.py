#!/usr/bin/env python3
"""Generate Fractality audio assets through ElevenLabs.

This wrapper intentionally keeps API keys and raw downloads out of git.
Use --dry-run first; real generation requires ELEVENLABS_API_KEY.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[2]
TOOL_DIR = Path(__file__).resolve().parent
MANIFEST_PATH = TOOL_DIR / "fractality_audio_manifest.json"
OUT_DIR = TOOL_DIR / "out"
SFX_ENDPOINT = "https://api.elevenlabs.io/v1/sound-generation"
MUSIC_ENDPOINT = "https://api.elevenlabs.io/v1/music"


def main() -> int:
	parser = argparse.ArgumentParser(description="Generate Fractality audio with ElevenLabs")
	parser.add_argument("--manifest", default=str(MANIFEST_PATH), help="Path to audio manifest JSON")
	parser.add_argument("--dry-run", action="store_true", help="Validate and print requests without API key")
	parser.add_argument("--only", choices=["all", "sfx", "music"], default="all", help="Entry kind filter")
	parser.add_argument("--id", action="append", dest="ids", help="Generate one manifest id; repeatable")
	parser.add_argument("--overwrite", action="store_true", help="Replace existing target files")
	parser.add_argument("--keep-raw", action="store_true", help="Keep raw MP3 responses in tools/elevenlabs_audio/out")
	args = parser.parse_args()

	manifest = _load_manifest(Path(args.manifest))
	entries = _select_entries(manifest, args.only, args.ids)
	_validate_entries(entries)

	if args.dry_run:
		_print_plan(manifest, entries)
		return 0

	api_key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
	if not api_key:
		print("ELEVENLABS_API_KEY is required for real generation. Run with --dry-run to validate only.", file=sys.stderr)
		return 2

	OUT_DIR.mkdir(parents=True, exist_ok=True)
	for entry in entries:
		target = _safe_target_path(entry["target_path"])
		if target.exists() and not args.overwrite:
			print(f"skip existing {target.relative_to(ROOT)}")
			continue
		target.parent.mkdir(parents=True, exist_ok=True)

		raw_path = _raw_output_path(entry)
		print(f"generate {entry['id']} -> {target.relative_to(ROOT)}")
		_request_elevenlabs(entry, manifest["defaults"], api_key, raw_path)
		_convert_to_ogg(raw_path, target)
		if not args.keep_raw:
			raw_path.unlink(missing_ok=True)

	return 0


def _load_manifest(path: Path) -> dict[str, Any]:
	with path.open("r", encoding="utf-8") as fh:
		data = json.load(fh)
	if "defaults" not in data or "entries" not in data:
		raise SystemExit("Manifest must contain defaults and entries")
	return data


def _select_entries(manifest: dict[str, Any], only: str, ids: list[str] | None) -> list[dict[str, Any]]:
	entries = list(manifest["entries"])
	if only != "all":
		entries = [entry for entry in entries if entry.get("kind") == only]
	entries = [entry for entry in entries if entry.get("enabled", True)]
	if ids:
		wanted = set(ids)
		entries = [entry for entry in entries if entry.get("id") in wanted]
		missing = wanted.difference(entry.get("id") for entry in entries)
		if missing:
			raise SystemExit("Unknown or disabled manifest ids: " + ", ".join(sorted(missing)))
	return entries


def _validate_entries(entries: list[dict[str, Any]]) -> None:
	seen: set[str] = set()
	for entry in entries:
		entry_id = str(entry.get("id", ""))
		if not entry_id or entry_id in seen:
			raise SystemExit(f"Invalid or duplicate id: {entry_id}")
		seen.add(entry_id)
		if entry.get("kind") not in ["sfx", "music"]:
			raise SystemExit(f"{entry_id}: kind must be sfx or music")
		if not str(entry.get("prompt", "")).strip():
			raise SystemExit(f"{entry_id}: prompt is required")
		target = _safe_target_path(str(entry.get("target_path", "")))
		if target.suffix != ".ogg":
			raise SystemExit(f"{entry_id}: target_path must end with .ogg")


def _safe_target_path(path_text: str) -> Path:
	if not path_text:
		raise SystemExit("target_path is required")
	path = (ROOT / path_text).resolve()
	audio_root = (ROOT / "assets/audio").resolve()
	raw_root = (TOOL_DIR / "out").resolve()
	if not (path == audio_root or audio_root in path.parents or path == raw_root or raw_root in path.parents):
		raise SystemExit(f"Unsafe output path outside allowed roots: {path_text}")
	return path


def _print_plan(manifest: dict[str, Any], entries: list[dict[str, Any]]) -> None:
	print(json.dumps({
		"defaults": manifest["defaults"],
		"count": len(entries),
		"entries": [
			{
				"id": entry["id"],
				"kind": entry["kind"],
				"endpoint": MUSIC_ENDPOINT if entry["kind"] == "music" else SFX_ENDPOINT,
				"target_path": entry["target_path"],
				"ref_scope": entry.get("ref_scope", ""),
				"ref_key": entry.get("ref_key", ""),
				"enabled": entry.get("enabled", True),
			}
			for entry in entries
		],
	}, ensure_ascii=False, indent=2))


def _request_elevenlabs(entry: dict[str, Any], defaults: dict[str, Any], api_key: str, raw_path: Path) -> None:
	if entry["kind"] == "music":
		endpoint = MUSIC_ENDPOINT
		payload = {
			"prompt": entry["prompt"],
			"music_length_ms": entry.get("music_length_ms", 24000),
			"model_id": defaults.get("music_model_id", "music_v1"),
			"output_format": defaults.get("output_format", "mp3_44100_128"),
		}
		if "force_instrumental" in entry:
			payload["force_instrumental"] = bool(entry["force_instrumental"])
	else:
		endpoint = SFX_ENDPOINT
		payload = {
			"text": entry["prompt"],
			"duration_seconds": entry.get("duration_seconds"),
			"prompt_influence": entry.get("prompt_influence", defaults.get("prompt_influence", 0.35)),
			"output_format": defaults.get("output_format", "mp3_44100_128"),
		}
		if "loop" in entry:
			payload["loop"] = bool(entry["loop"])
		if defaults.get("sound_model_id"):
			payload["model_id"] = defaults["sound_model_id"]

	data = json.dumps({k: v for k, v in payload.items() if v is not None}).encode("utf-8")
	request = urllib.request.Request(
		endpoint,
		data=data,
		method="POST",
		headers={
			"xi-api-key": api_key,
			"Content-Type": "application/json",
			"Accept": "audio/mpeg",
		},
	)
	try:
		with urllib.request.urlopen(request, timeout=120) as response:
			raw_path.write_bytes(response.read())
	except urllib.error.HTTPError as exc:
		body = exc.read().decode("utf-8", errors="replace")
		raise SystemExit(f"ElevenLabs HTTP {exc.code}: {body}") from exc


def _raw_output_path(entry: dict[str, Any]) -> Path:
	return OUT_DIR / f"{entry['id']}.mp3"


def _convert_to_ogg(raw_path: Path, target: Path) -> None:
	if shutil.which("ffmpeg") is None:
		raise SystemExit("ffmpeg is required to convert ElevenLabs MP3 output to OGG")
	with tempfile.NamedTemporaryFile(suffix=".ogg", delete=False) as tmp:
		tmp_path = Path(tmp.name)
	command = [
		"ffmpeg",
		"-y",
		"-hide_banner",
		"-loglevel",
		"error",
		"-i",
		str(raw_path),
		"-vn",
		"-c:a",
		"libvorbis",
		"-q:a",
		"5",
		str(tmp_path),
	]
	subprocess.run(command, check=True)
	tmp_path.replace(target)


if __name__ == "__main__":
	raise SystemExit(main())
