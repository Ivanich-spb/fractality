#!/usr/bin/env python3
import json
import importlib.util
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


TOOL_DIR = Path(__file__).resolve().parent
SCRIPT = TOOL_DIR / "generate_audio.py"


class GenerateAudioTests(unittest.TestCase):
	def run_tool(self, *args, env=None):
		target_env = os.environ.copy()
		target_env.pop("ELEVENLABS_API_KEY", None)
		target_env["ELEVENLABS_AUDIO_ENV_FILE"] = str(TOOL_DIR / "missing-test.env")
		if env:
			target_env.update(env)
		return subprocess.run(
			[sys.executable, str(SCRIPT), *args],
			cwd=str(TOOL_DIR.parents[1]),
			env=target_env,
			text=True,
			stdout=subprocess.PIPE,
			stderr=subprocess.PIPE,
			check=False,
		)

	def test_dry_run_does_not_require_api_key(self):
		result = self.run_tool("--dry-run", "--only", "sfx")

		self.assertEqual(result.returncode, 0, result.stderr)
		plan = json.loads(result.stdout)
		self.assertGreater(plan["count"], 0)
		self.assertTrue(all(entry["kind"] == "sfx" for entry in plan["entries"]))
		self.assertTrue(all("output_format=mp3_44100_128" in entry["endpoint"] for entry in plan["entries"]))

	def test_missing_api_key_fails_for_real_generation(self):
		result = self.run_tool("--id", "ui_click")

		self.assertEqual(result.returncode, 2)
		self.assertIn("ELEVENLABS_API_KEY is required", result.stderr)

	def test_local_env_file_can_supply_api_key(self):
		module = self._load_generate_audio_module()
		with tempfile.TemporaryDirectory() as tmpdir:
			env_path = Path(tmpdir) / ".env"
			env_path.write_text(
				"ELEVENLABS_API_KEY='local-test-key'\n"
				"ELEVENLABS_ANNOUNCER_VOICE_ID=voice-test-id\n",
				encoding="utf-8",
			)

			self.assertEqual(module._read_api_key(env_path), "local-test-key")
			self.assertEqual(module._read_env_values(env_path)["ELEVENLABS_ANNOUNCER_VOICE_ID"], "voice-test-id")

	def test_only_music_lists_all_enabled_music_entries(self):
		# Изначально были только splash + два disabled loop'а; теперь
		# menu_loop / battle_loop включены для геймплея, и все три попадают в план.
		result = self.run_tool("--dry-run", "--only", "music")

		self.assertEqual(result.returncode, 0, result.stderr)
		plan = json.loads(result.stdout)
		ids = [entry["id"] for entry in plan["entries"]]
		self.assertIn("music_splash_intro", ids)
		self.assertIn("music_menu_loop", ids)
		self.assertIn("music_battle_loop", ids)
		for entry in plan["entries"]:
			self.assertIn("/v1/music?output_format=mp3_44100_128", entry["endpoint"])

	def test_tts_dry_run_uses_text_to_speech_endpoint(self):
		result = self.run_tool("--dry-run", "--id", "announcer_fractality_title")

		self.assertEqual(result.returncode, 0, result.stderr)
		plan = json.loads(result.stdout)
		self.assertEqual(plan["count"], 1)
		self.assertEqual(plan["entries"][0]["kind"], "tts")
		self.assertIn("/text-to-speech/", plan["entries"][0]["endpoint"])
		self.assertIn("output_format=mp3_44100_128", plan["entries"][0]["endpoint"])

	def test_request_headers_include_user_agent_to_bypass_cdn_block(self):
		# Cloudflare фронт ElevenLabs CDN иногда отдаёт 302→403 на запросы без
		# User-Agent (стандартный Python urllib попадает под фильтр). Заголовки
		# должны содержать xi-api-key, Content-Type, Accept и User-Agent.
		module = self._load_generate_audio_module()
		headers = module._build_request_headers("test-key")
		self.assertEqual(headers["xi-api-key"], "test-key")
		self.assertEqual(headers["Content-Type"], "application/json")
		self.assertEqual(headers["Accept"], "audio/mpeg")
		self.assertIn("User-Agent", headers)
		self.assertTrue(headers["User-Agent"].strip(),
			"User-Agent должен быть непустым, иначе Cloudflare даёт 403")


	def _load_generate_audio_module(self):
		spec = importlib.util.spec_from_file_location("generate_audio", SCRIPT)
		module = importlib.util.module_from_spec(spec)
		spec.loader.exec_module(module)
		return module


if __name__ == "__main__":
	unittest.main()
