# Audio Source Notes

Every generated audio file must be recorded here before commit or release. API keys, raw downloads, and `.env` files must never be committed.

| Asset | Path | Source/tool | Endpoint | Model | Prompt/status | License/status | Public use | Notes |
|---|---|---|---|---|---|---|---|---|
| UI click | `assets/audio/ui/click.ogg` | ElevenLabs, generated 2026-05-15 | `/v1/sound-generation` | `eleven_text_to_sound_v2` | manifest id `ui_click` | Starter commercial license, verify dashboard terms before release | MVP candidate | Raw MP3 discarded; converted to OGG locally. |
| UI invalid | `assets/audio/ui/invalid.ogg` | ElevenLabs, generated 2026-05-15 | `/v1/sound-generation` | `eleven_text_to_sound_v2` | manifest id `ui_invalid` | Starter commercial license, verify dashboard terms before release | MVP candidate | Raw MP3 discarded; converted to OGG locally. |
| Fractality UI SFX | `assets/audio/ui/fractality_*.ogg` | ElevenLabs, generated 2026-05-15 | `/v1/sound-generation` | `eleven_text_to_sound_v2` | manifest ids `ui_fractality_*` | Starter commercial license, verify dashboard terms before release | MVP candidate | Prompt/success/fail one-shots; raw MP3 discarded. |
| Character mark SFX | `assets/audio/characters/*/mark_place.ogg` | ElevenLabs, generated 2026-05-16 | `/v1/sound-generation` | `eleven_text_to_sound_v2` | manifest ids `scorpion_mark_place`, `sub_zero_mark_place` | Starter commercial license, verify dashboard terms before release | MVP candidate | Separate ember/ice placement sounds; raw MP3 discarded. |
| Scorpion finisher SFX | `assets/audio/finishers/scorpion/*.ogg` | ElevenLabs, generated 2026-05-15 | `/v1/sound-generation` | `eleven_text_to_sound_v2` | manifest ids `scorpion_finisher_*` | Starter commercial license, verify dashboard terms before release | MVP candidate | Hook/ember impact and victim meow; raw MP3 discarded. |
| Sub-Zero finisher SFX | `assets/audio/finishers/sub_zero/*.ogg` | ElevenLabs, generated 2026-05-15 | `/v1/sound-generation` | `eleven_text_to_sound_v2` | manifest ids `sub_zero_finisher_*` | Starter commercial license, verify dashboard terms before release | MVP candidate | Ice/slip impact and victim meow; raw MP3 discarded. |
| Draw scene SFX | `assets/audio/draw_scene/*.ogg` | ElevenLabs, generated 2026-05-15 | `/v1/sound-generation` | `eleven_text_to_sound_v2` | manifest ids `draw_*` | Starter commercial license, verify dashboard terms before release | MVP candidate | Disco jingle and milk sip loop; raw MP3 discarded. |
| Startup music | `assets/audio/music/splash_intro.ogg` | ElevenLabs, generated 2026-05-16 | `/v1/music?output_format=mp3_44100_128` | `music_v1` | manifest id `music_splash_intro` | Starter commercial license, verify dashboard terms before release | MVP candidate | Prompt requests original 90s arcade-fighter techno energy with meow chant, no copied melody/samples/references; raw MP3 discarded. |
| Title announcer | `assets/audio/announcer/fractality_title.ogg` | ElevenLabs, generated 2026-05-16 | `/v1/text-to-speech/:voice_id?output_format=mp3_44100_128` | `eleven_multilingual_v2` | manifest id `announcer_fractality_title`, male announcer voice `pNInz...` | Starter commercial license, verify dashboard terms before release | MVP candidate | Original dark arcade announcer, not an imitation of a specific actor; raw MP3 discarded. |
| Character announcer lines | `assets/audio/announcer/*_wins_*.ogg` | planned ElevenLabs | `/v1/text-to-speech/:voice_id?output_format=mp3_44100_128` | `eleven_multilingual_v2` | manifest ids `announcer_*_wins_*`; current Codex network returned 403 after first TTS request | Starter commercial license, verify dashboard terms before release | pending | Old local placeholders were removed; missing refs safely fall back to silence until generated from an allowed network/UI. |
| Menu/battle music | `assets/audio/music/*.ogg` | planned ElevenLabs | `/v1/music` | `music_v1` | disabled in manifest by default | Starter commercial license, verify dashboard terms before release | planned | Generate only after SFX approval. |

## Generation Rule

Use `tools/elevenlabs_audio/generate_audio.py --dry-run` before spending credits. Real generation requires `ELEVENLABS_API_KEY` in the local environment. Keep raw MP3 files in `tools/elevenlabs_audio/out/` only when explicitly needed; committed runtime files should be `.ogg`.

One-shot SFX are converted/postprocessed with a short fade-out to avoid abrupt tail clicks. Loop assets should stay unfaded unless the loop seam is intentionally redesigned.
