#!/usr/bin/env python3
"""Build and upload Fractality Web export to itch.io through butler."""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
DEFAULT_GODOT = ROOT / "Godot.app" / "Contents" / "MacOS" / "Godot"
DEFAULT_EXPORT_TARGET = ROOT / "export" / "web" / "index.html"
DEFAULT_CHANNEL = "kukuruzo/fractality:web"


def load_dotenv(path: Path) -> None:
	if not path.exists():
		return

	for raw_line in path.read_text(encoding="utf-8").splitlines():
		line = raw_line.strip()
		if not line or line.startswith("#") or "=" not in line:
			continue
		key, value = line.split("=", 1)
		key = key.strip()
		value = value.strip().strip('"').strip("'")
		if key and key not in os.environ:
			os.environ[key] = value


def run_command(args: list[str], cwd: Path, dry_run: bool = False) -> None:
	print("$ " + " ".join(args))
	if dry_run:
		return
	subprocess.run(args, cwd=cwd, check=True)


def require_executable(path_or_name: str, label: str, dry_run: bool = False) -> str:
	if "/" in path_or_name:
		path = Path(path_or_name)
		if path.exists() and os.access(path, os.X_OK):
			return str(path)
	else:
		found = shutil.which(path_or_name)
		if found:
			return found
	if dry_run:
		print(f"WARNING: Missing {label}: {path_or_name}")
		return path_or_name
	raise SystemExit(f"Missing {label}: {path_or_name}")


def main() -> int:
	parser = argparse.ArgumentParser(
		description="Export Fractality Web build and upload it to itch.io via butler."
	)
	parser.add_argument("--channel", default=os.getenv("ITCH_CHANNEL", DEFAULT_CHANNEL))
	parser.add_argument("--godot", default=os.getenv("GODOT_BIN", str(DEFAULT_GODOT)))
	parser.add_argument("--export-preset", default=os.getenv("GODOT_EXPORT_PRESET", "Web MVP"))
	parser.add_argument("--export-target", default=str(DEFAULT_EXPORT_TARGET))
	parser.add_argument("--env-file", default=str(ROOT / ".env"))
	parser.add_argument("--dry-run", action="store_true")
	parser.add_argument("--skip-tests", action="store_true")
	parser.add_argument("--skip-export", action="store_true")
	parser.add_argument("--skip-smoke", action="store_true")
	parser.add_argument("--message", default=os.getenv("ITCH_VERSION_MESSAGE", "Fractality Web MVP update"))
	args = parser.parse_args()

	load_dotenv(Path(args.env_file))

	token = os.getenv("BUTLER_API_KEY") or os.getenv("ITCH_API_KEY")
	if token:
		os.environ["BUTLER_API_KEY"] = token
	elif not args.dry_run:
		raise SystemExit(
			"Missing itch.io API key. Add BUTLER_API_KEY or ITCH_API_KEY to .env or shell env."
		)

	godot = require_executable(args.godot, "Godot binary", args.dry_run)
	butler = require_executable("butler", "butler CLI", args.dry_run)
	export_target = Path(args.export_target)
	export_dir = export_target.parent

	if not args.skip_tests:
		run_command(
			[
				godot,
				"--headless",
				"-s",
				"addons/gut/gut_cmdln.gd",
				"-gdir=res://test",
				"-gexit",
			],
			ROOT,
			args.dry_run,
		)

	if not args.skip_export:
		run_command(
			[
				godot,
				"--headless",
				"--export-release",
				args.export_preset,
				str(export_target.relative_to(ROOT)),
			],
			ROOT,
			args.dry_run,
		)

	if not args.skip_smoke:
		run_command(["npm", "run", "smoke"], ROOT / "tools" / "web_smoke", args.dry_run)

	if not args.dry_run and not (export_dir / "index.html").exists():
		raise SystemExit(f"Missing Web export: {export_dir / 'index.html'}")

	run_command(
		[
			butler,
			"push",
			str(export_dir),
			args.channel,
			"--userversion",
			args.message,
		],
		ROOT,
		args.dry_run,
	)

	print(f"itch.io upload target: {args.channel}")
	return 0


if __name__ == "__main__":
	try:
		raise SystemExit(main())
	except subprocess.CalledProcessError as exc:
		raise SystemExit(exc.returncode)
