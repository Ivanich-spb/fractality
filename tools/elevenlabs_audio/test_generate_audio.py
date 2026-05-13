#!/usr/bin/env python3
import json
import os
import subprocess
import sys
import unittest
from pathlib import Path


TOOL_DIR = Path(__file__).resolve().parent
SCRIPT = TOOL_DIR / "generate_audio.py"


class GenerateAudioTests(unittest.TestCase):
	def run_tool(self, *args, env=None):
		target_env = os.environ.copy()
		target_env.pop("ELEVENLABS_API_KEY", None)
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

	def test_missing_api_key_fails_for_real_generation(self):
		result = self.run_tool("--id", "ui_click")

		self.assertEqual(result.returncode, 2)
		self.assertIn("ELEVENLABS_API_KEY is required", result.stderr)

	def test_disabled_music_is_skipped_by_default(self):
		result = self.run_tool("--dry-run", "--only", "music")

		self.assertEqual(result.returncode, 0, result.stderr)
		plan = json.loads(result.stdout)
		self.assertEqual(plan["count"], 0)


if __name__ == "__main__":
	unittest.main()
