# Asset Source Notes

Keep one row per asset before committing or publishing it. If an asset is temporary and not public, still mark it as `internal placeholder`.

| Asset | Path | Type | Source/tool | License/status | Public use | Notes |
|---|---|---|---|---|---|---|
| Ice avatar SVG | `promo/assets/avatars/fractality-avatar-ice.svg` | vector placeholder | hand-authored SVG | project-owned placeholder | yes, temporary | Original cat/fraction mark, no external source. |
| Ice avatar PNG | `promo/assets/avatars/fractality-avatar-ice.png` | raster export | exported from hand-authored SVG with headless Chrome | project-owned placeholder | yes, temporary | 1024x1024 profile upload version. |
| Ember avatar SVG | `promo/assets/avatars/fractality-avatar-ember.svg` | vector placeholder | hand-authored SVG | project-owned placeholder | yes, temporary | Original cat/fraction mark, no external source. |
| Ember avatar PNG | `promo/assets/avatars/fractality-avatar-ember.png` | raster export | exported from hand-authored SVG with headless Chrome | project-owned placeholder | yes, temporary | 1024x1024 profile upload version. |
| Mono avatar SVG | `promo/assets/avatars/fractality-avatar-mono.svg` | vector placeholder | hand-authored SVG | project-owned placeholder | yes, temporary | Original cat/fraction mark, no external source. |
| Mono avatar PNG | `promo/assets/avatars/fractality-avatar-mono.png` | raster export | exported from hand-authored SVG with headless Chrome | project-owned placeholder | yes, temporary | 1024x1024 profile upload version. |
| Ember cat portrait | `assets/sprites/portraits/ember_cat_portrait.png` | bitmap portrait | OpenAI built-in imagegen, resized with `sips` | AI-generated MVP placeholder | internal/playable placeholder | Original feline ember fighter, no franchise logos or text. |
| Frost cat portrait | `assets/sprites/portraits/frost_cat_portrait.png` | bitmap portrait | OpenAI built-in imagegen, resized with `sips` | AI-generated MVP placeholder | internal/playable placeholder | Original feline frost fighter, no franchise logos or text. |
| Scorpion finisher placeholders | `assets/sprites/finishers/scorpion/*.png` | pixel-art bitmap | deterministic project script | project-owned MVP placeholder | internal/playable placeholder | Original hook/ember payoff frames, no external source. |
| Sub-Zero finisher placeholders | `assets/sprites/finishers/sub_zero/*.png` | pixel-art bitmap | deterministic project script | project-owned MVP placeholder | internal/playable placeholder | Original ice/slip payoff frames, no external source. |
| Draw scene placeholders | `assets/sprites/draw_scene/*.png` | pixel-art bitmap | deterministic project script | project-owned MVP placeholder | internal/playable placeholder | Disco ball, bowls, and milk-break cats for draw payoff. |
| Cover image | TBD | bitmap | TBD | TBD | TBD | Add imagegen/source notes before upload. |
| Gameplay screenshots 1-3 | `promo/shipping/gameplay/gameplay-{menu,match-start,match-played}.png` | screenshot | recorded from web build via `tools/web_smoke/play_smoke.mjs` | project-owned | baseline, заменяемый | Real gameplay из собранного web-билда (versus-меню, старт партии, ход игры). Killer finisher-кадр пока не записан. |
| Gameplay GIF 1 | `promo/shipping/gameplay/gameplay.gif` | GIF/video | recorded from web build via `play_smoke.mjs` + ffmpeg | project-owned | baseline, заменяемый | Живая партия (ходы + AI). |
| Finisher GIF | `promo/shipping/gameplay/finisher.gif` | GIF/video | recorded from `?demo=finisher` demo mode via `record_finisher.mjs` + ffmpeg | project-owned | baseline, заменяемый | Победа + Fractality + character finisher, чередует Scorched Paw/Sub-Furro. Тайминги payoff можно докрутить под более «сочный» killer-кадр. |
| itch theme: Background | `promo/shipping/itch-page-background.{png,jpg}` | bitmap 1920×1080 | imagegen (Codex), styled from finisher banner | AI-generated | itch page theme | Тёмный читаемый центр под текст, кото-пилоны + лава/лёд по краям. JPG для лёгкой загрузки. AI-assisted, оригинальный мотив. |
| itch theme: Embed BG | `promo/shipping/itch-embed-bg.{png,jpg}` | bitmap 1920×1080 | imagegen (Codex), styled from finisher banner | AI-generated | itch page theme | Фон за игровым плеером: морда кота с горящими глазами сверху, арена с лавой, лёд в углах, тёмный центр под окно 960×540. AI-assisted, оригинальный мотив. |
| Fighter cards ×4 | `promo/shipping/spotlight_{scorched_paw,sub_furro,raithunder,shawmancer}.{png,jpg}` | bitmap 1024×1536 | imagegen (Codex); raithunder/shawmancer styled from scorched_paw/sub_furro cards | AI-generated | promo galleries | Вертикальные карточки бойцов (имя + способность). Комплект из 4 для галерей/тредов. JPG — лёгкие для соцсетей. AI-assisted, оригинальные коты. |
| UI sound pack | TBD | audio | TBD, possible ElevenLabs | TBD | TBD | No API keys in repo. |

## AI Disclosure Rule

If a generated image or audio asset is included in the itch page or playable build, update this file and fill the itch.io AI Disclosure honestly. Do not publish unlabeled generated assets.
