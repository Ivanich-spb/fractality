# itch.io Upload

This directory contains the local deploy wrapper for updating the Fractality Web build on itch.io.

Game page: `https://kukuruzo.itch.io/fractality`

Use itch.io's official `butler` CLI instead of a hand-written upload API client. `butler push` uploads only changed chunks, keeps channel history, and is the supported workflow for repeatable game updates.

## One-Time Setup

1. Install `butler` and make sure it is in `PATH`.

   Recommended options:

   - Install the itch app and use its bundled butler.
   - Or install the standalone CLI from itch.io's butler docs.

2. Create an itch.io API key:

   `https://itch.io/user/settings/api-keys`

3. Put the token into local `.env` at the repository root. Do not commit it.

   ```sh
   BUTLER_API_KEY=itchio_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
   ITCH_CHANNEL=kukuruzo/fractality:web
   ITCH_VERSION_MESSAGE=Fractality Web MVP update
   ```

4. Confirm that `.env` stays ignored by git.

## Dry Run

From the repository root:

```sh
python3 tools/itch_upload/itch_upload.py --dry-run
```

This prints the commands that would run. It still checks that `Godot` and `butler` are available.

## Upload

```sh
python3 tools/itch_upload/itch_upload.py
```

Default behavior:

1. Run full GUT tests.
2. Export `Web MVP` to `export/web/index.html`.
3. Run the Playwright web smoke gate.
4. Push `export/web` to `kukuruzo/fractality:web` with `butler`.

## Faster Upload After Local Verification

If tests/export/smoke already passed:

```sh
python3 tools/itch_upload/itch_upload.py --skip-tests --skip-export --skip-smoke
```

## Notes

- Upload the directory `export/web`, not a ZIP, when using `butler`.
- Keep the itch.io page Draft/Restricted until the public release is explicitly approved.
- If the itch.io project slug changes, update `ITCH_CHANNEL` in local `.env`.
