# Audio Source Notes

Every generated audio file must be recorded here before commit or release. API keys, raw downloads, and `.env` files must never be committed.

| Asset | Path | Source/tool | Endpoint | Model | Prompt/status | License/status | Public use | Notes |
|---|---|---|---|---|---|---|---|---|
| UI click | `assets/audio/ui/click.ogg` | planned ElevenLabs | `/v1/sound-generation` | `eleven_text_to_sound_v2` | see `tools/elevenlabs_audio/fractality_audio_manifest.json#ui_click` | Starter commercial license, verify dashboard terms before release | planned | Not generated yet. |
| UI invalid | `assets/audio/ui/invalid.ogg` | planned ElevenLabs | `/v1/sound-generation` | `eleven_text_to_sound_v2` | see manifest `ui_invalid` | Starter commercial license, verify dashboard terms before release | planned | Not generated yet. |
| Fractality UI SFX | `assets/audio/ui/fractality_*.ogg` | planned ElevenLabs | `/v1/sound-generation` | `eleven_text_to_sound_v2` | see manifest `ui_fractality_*` | Starter commercial license, verify dashboard terms before release | planned | Prompt/success/fail one-shots. |
| Scorpion finisher SFX | `assets/audio/finishers/scorpion/*.ogg` | planned ElevenLabs | `/v1/sound-generation` | `eleven_text_to_sound_v2` | see manifest `scorpion_finisher_*` | Starter commercial license, verify dashboard terms before release | planned | Hook/ember impact and victim meow. |
| Sub-Zero finisher SFX | `assets/audio/finishers/sub_zero/*.ogg` | planned ElevenLabs | `/v1/sound-generation` | `eleven_text_to_sound_v2` | see manifest `sub_zero_finisher_*` | Starter commercial license, verify dashboard terms before release | planned | Ice/slip impact and victim meow. |
| Draw scene SFX | `assets/audio/draw_scene/*.ogg` | planned ElevenLabs | `/v1/sound-generation` | `eleven_text_to_sound_v2` | see manifest `draw_*` | Starter commercial license, verify dashboard terms before release | planned | Disco jingle and milk sip loop. |
| Menu/battle music | `assets/audio/music/*.ogg` | planned ElevenLabs | `/v1/music` | `music_v1` | disabled in manifest by default | Starter commercial license, verify dashboard terms before release | planned | Generate only after SFX approval. |

## Generation Rule

Use `tools/elevenlabs_audio/generate_audio.py --dry-run` before spending credits. Real generation requires `ELEVENLABS_API_KEY` in the local environment. Keep raw MP3 files in `tools/elevenlabs_audio/out/` only when explicitly needed; committed runtime files should be `.ogg`.
