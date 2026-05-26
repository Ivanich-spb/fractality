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
DEFAULT_ENV_PATH = ROOT / ".env"
SFX_ENDPOINT = "https://api.elevenlabs.io/v1/sound-generation"
MUSIC_ENDPOINT = "https://api.elevenlabs.io/v1/music"
TTS_ENDPOINT_TEMPLATE = "https://api.elevenlabs.io/v1/text-to-speech/{voice_id}"
DEFAULT_ANNOUNCER_VOICE_ID = "pNInz6obpgDQGcFmaJgB"

# Без явного User-Agent Cloudflare-фронт CDN отдаёт 302→403 на urllib-запросы
# (см. assets/audio/source_notes.md). Зашиваем стабильный UA, чтобы реальная
# генерация шла через штатный --id без curl-фоллбэка.
USER_AGENT = "fractality-elevenlabs-audio/1.0 (+https://github.com/fractality)"


def _build_request_headers(api_key: str) -> dict[str, str]:
	return {
		"xi-api-key": api_key,
		"Content-Type": "application/json",
		"Accept": "audio/mpeg",
		"User-Agent": USER_AGENT,
	}


def main() -> int:
	parser = argparse.ArgumentParser(description="Generate Fractality audio with ElevenLabs")
	parser.add_argument("--manifest", default=str(MANIFEST_PATH), help="Path to audio manifest JSON")
	parser.add_argument("--dry-run", action="store_true", help="Validate and print requests without API key")
	parser.add_argument("--only", choices=["all", "sfx", "music", "tts"], default="all", help="Entry kind filter")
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

	env_values = _read_env_values()
	api_key = env_values.get("ELEVENLABS_API_KEY", "")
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
		_request_elevenlabs(entry, manifest["defaults"], env_values, api_key, raw_path)
		_convert_to_ogg(raw_path, target, loop=bool(entry.get("loop", False)))
		if not args.keep_raw:
			raw_path.unlink(missing_ok=True)

	return 0


def _read_api_key(env_path: Path | None = None) -> str:
	return _read_env_values(env_path).get("ELEVENLABS_API_KEY", "")


def _read_env_values(env_path: Path | None = None) -> dict[str, str]:
	values: dict[str, str] = {}
	for key in ["ELEVENLABS_API_KEY", "ELEVENLABS_ANNOUNCER_VOICE_ID"]:
		value = os.environ.get(key, "").strip()
		if value:
			values[key] = value
	if env_path is None:
		env_path = Path(os.environ.get("ELEVENLABS_AUDIO_ENV_FILE", str(DEFAULT_ENV_PATH)))
	if not env_path.exists():
		return values

	for line in env_path.read_text(encoding="utf-8").splitlines():
		stripped = line.strip()
		if not stripped or stripped.startswith("#") or "=" not in stripped:
			continue
		key, value = stripped.split("=", 1)
		clean_key = key.strip()
		if clean_key not in ["ELEVENLABS_API_KEY", "ELEVENLABS_ANNOUNCER_VOICE_ID"]:
			continue
		values.setdefault(clean_key, _clean_env_value(value))
	return values


def _clean_env_value(value: str) -> str:
	cleaned = value.strip()
	if len(cleaned) >= 2 and cleaned[0] == cleaned[-1] and cleaned[0] in ["'", '"']:
		cleaned = cleaned[1:-1]
	return cleaned.strip()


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
		if entry.get("kind") not in ["sfx", "music", "tts"]:
			raise SystemExit(f"{entry_id}: kind must be sfx, music or tts")
		if not str(entry.get("prompt", "")).strip():
			raise SystemExit(f"{entry_id}: prompt is required")
		if entry.get("kind") == "tts" and not str(entry.get("text", "")).strip():
			raise SystemExit(f"{entry_id}: text is required for tts")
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
				"endpoint": _endpoint_for_plan(entry, manifest["defaults"]),
				"target_path": entry["target_path"],
				"ref_scope": entry.get("ref_scope", ""),
				"ref_key": entry.get("ref_key", ""),
				"enabled": entry.get("enabled", True),
			}
			for entry in entries
		],
	}, ensure_ascii=False, indent=2))


def _endpoint_for_plan(entry: dict[str, Any], defaults: dict[str, Any]) -> str:
	if entry["kind"] == "music":
		return _endpoint_with_output_format(MUSIC_ENDPOINT, defaults)
	if entry["kind"] == "tts":
		voice_id = str(entry.get("voice_id", defaults.get("announcer_voice_id", DEFAULT_ANNOUNCER_VOICE_ID)))
		return _endpoint_with_output_format(
			TTS_ENDPOINT_TEMPLATE.format(voice_id=urllib.parse.quote(voice_id, safe="")),
			defaults)
	return _endpoint_with_output_format(SFX_ENDPOINT, defaults)


def _endpoint_with_output_format(endpoint: str, defaults: dict[str, Any]) -> str:
	query = urllib.parse.urlencode({
		"output_format": defaults.get("output_format", "mp3_44100_128"),
	})
	return endpoint + "?" + query


def _request_elevenlabs(entry: dict[str, Any], defaults: dict[str, Any],
		env_values: dict[str, str], api_key: str, raw_path: Path) -> None:
	if entry["kind"] == "music":
		endpoint = _endpoint_with_output_format(MUSIC_ENDPOINT, defaults)
		payload = {
			"prompt": entry["prompt"],
			"music_length_ms": entry.get("music_length_ms", 24000),
			"model_id": defaults.get("music_model_id", "music_v1"),
		}
		if "force_instrumental" in entry:
			payload["force_instrumental"] = bool(entry["force_instrumental"])
	elif entry["kind"] == "tts":
		voice_id = str(entry.get("voice_id", "")).strip()
		if not voice_id:
			voice_id = env_values.get("ELEVENLABS_ANNOUNCER_VOICE_ID",
				str(defaults.get("announcer_voice_id", DEFAULT_ANNOUNCER_VOICE_ID)))
		query = urllib.parse.urlencode({
			"output_format": defaults.get("output_format", "mp3_44100_128"),
		})
		endpoint = TTS_ENDPOINT_TEMPLATE.format(voice_id=urllib.parse.quote(voice_id, safe="")) + "?" + query
		payload = {
			"text": entry["text"],
			"model_id": entry.get("model_id", defaults.get("tts_model_id", "eleven_multilingual_v2")),
			"voice_settings": entry.get("voice_settings", defaults.get("announcer_voice_settings", {
				"stability": 0.45,
				"similarity_boost": 0.75,
				"style": 0.45,
				"use_speaker_boost": True,
			})),
		}
	else:
		endpoint = _endpoint_with_output_format(SFX_ENDPOINT, defaults)
		payload = {
			"text": entry["prompt"],
			"duration_seconds": entry.get("duration_seconds"),
			"prompt_influence": entry.get("prompt_influence", defaults.get("prompt_influence", 0.35)),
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
		headers=_build_request_headers(api_key),
	)
	try:
		with urllib.request.urlopen(request, timeout=120) as response:
			raw_path.write_bytes(response.read())
	except urllib.error.HTTPError as exc:
		body = exc.read().decode("utf-8", errors="replace")
		if exc.code == 403 and _looks_like_network_block(body):
			raise SystemExit(
				"ElevenLabs HTTP 403: generation blocked by network/provider. "
				"Run the same command from an allowed local network or export the asset from the ElevenLabs web UI. "
				"No placeholder audio was generated."
			) from exc
		raise SystemExit(f"ElevenLabs HTTP {exc.code}: {body[:1200]}") from exc


def _looks_like_network_block(body: str) -> bool:
	lowered = body.lower()
	return (
		"cloudflare" in lowered
		or "restrict access" in lowered
		or "blocked" in lowered
		or "access denied" in lowered
		or "<!doctype html" in lowered
	)


def _raw_output_path(entry: dict[str, Any]) -> Path:
	return OUT_DIR / f"{entry['id']}.mp3"


def _convert_to_ogg(raw_path: Path, target: Path, loop: bool = False) -> None:
	if shutil.which("ffmpeg") is None:
		raise SystemExit("ffmpeg is required to convert ElevenLabs MP3 output to OGG")
	errors: list[str] = []
	for encoder in ["libvorbis", "vorbis"]:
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
			"-ac",
			"2",
			"-c:a",
			encoder,
			"-q:a",
			"5",
		]
		if encoder == "vorbis":
			command.extend(["-strict", "-2"])
		if not loop:
			command.extend(["-af", "areverse,afade=t=in:st=0:d=0.05,areverse"])
		command.append(str(tmp_path))
		result = subprocess.run(command, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False)
		if result.returncode == 0:
			tmp_path.replace(target)
			return
		errors.append(f"{encoder}: {result.stderr.strip()}")
		tmp_path.unlink(missing_ok=True)
	raise SystemExit("ffmpeg could not convert MP3 to OGG:\n" + "\n".join(errors))


if __name__ == "__main__":
	raise SystemExit(main())
