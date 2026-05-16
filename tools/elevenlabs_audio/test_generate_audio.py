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

	def test_only_music_includes_splash_but_not_disabled_loops(self):
		result = self.run_tool("--dry-run", "--only", "music")

		self.assertEqual(result.returncode, 0, result.stderr)
		plan = json.loads(result.stdout)
		self.assertEqual(plan["count"], 1)
		self.assertEqual(plan["entries"][0]["id"], "music_splash_intro")
		self.assertIn("/v1/music?output_format=mp3_44100_128", plan["entries"][0]["endpoint"])

	def test_tts_dry_run_uses_text_to_speech_endpoint(self):
		result = self.run_tool("--dry-run", "--id", "announcer_fractality_title")

		self.assertEqual(result.returncode, 0, result.stderr)
		plan = json.loads(result.stdout)
		self.assertEqual(plan["count"], 1)
		self.assertEqual(plan["entries"][0]["kind"], "tts")
		self.assertIn("/text-to-speech/", plan["entries"][0]["endpoint"])
		self.assertIn("output_format=mp3_44100_128", plan["entries"][0]["endpoint"])

	def _load_generate_audio_module(self):
		spec = importlib.util.spec_from_file_location("generate_audio", SCRIPT)
		module = importlib.util.module_from_spec(spec)
		spec.loader.exec_module(module)
		return module


if __name__ == "__main__":
	unittest.main()
