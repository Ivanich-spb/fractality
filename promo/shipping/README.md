# Shipping assets — itch.io + Reddit

Готовые визуалы для публикации Fractality. Тексты страницы и постов — в
`promo/02_itch_draft_page.md` и `promo/03_reddit_warmup.md`.

## Источник / лицензия
AI-сгенерировано через `gen-image` MCP (OpenAI Codex `gpt-image-1`), стиль
сведён по референс-портретам `assets/sprites/portraits/{ember,frost}_cat_portrait.png`.
Перед публичным релизом: проверить читаемость, отсутствие артефактов в тексте
лого, и условия лицензии OpenAI на сгенерированные изображения. AI Disclosure на
itch отметить честно.

## Cover (главный thumbnail itch)
itch требует **630×500** (показывается 315×250). Готовые кропы:
| Файл | Концепт | Когда брать |
|---|---|---|
| `cover_faceoff_itch_630x500.png` | Огонь vs Лёд, чистое лого | Дефолт — сразу понятно «кото-файтинг» |
| `cover_finisher_itch_630x500.png` | Файтинг-добивание, виральный | Если хотим юмор/эмоцию в каталоге |
| `cover_cute_duo_itch_630x500.png` | Коты у X/O доски, 1P/2P | Подчёркивает «крестики-нолики + коты» |

Полноразмерные оригиналы рядом: `cover_faceoff.png` (1672×941),
`cover_finisher.png` (1536×1024), `cover_cute_duo.png`, `cover_faceoff_alt.png`
(динамичный вариант, лого чуть рвётся паучьей лапой — запасной).

## Баннеры / соцсети / Reddit (1280×720, 16:9)
| Файл | Применение |
|---|---|
| `banner_faceoff_1280x720.png` | Шапка/шеринг, твиттер/дискорд карточка |
| `banner_finisher_1280x720.png` | **Reddit hero** (r/WebGames, r/IndieGaming) — цепляет эмоцией |

## Спотлайты бойцов (постеры, 1024×1536, портрет)
| Файл | Боец |
|---|---|
| `spotlight_scorched_paw.png` | Scorched Paw (огонь, Spear) |
| `spotlight_sub_furro.png` | Sub-Furro (лёд, Freeze) |
Под посты-анонсы персонажей, карусель на itch, превью в Discord.

## Чего ещё не хватает (нельзя сгенерить картинкой — нужен билд)
- **3–5 реальных скриншотов** геймплея (меню/выбор → доска → finisher → ничья).
  Снимать из реального Web-билда (`tools/web_smoke/snap_board.mjs` снимает доску).
- **Finisher-GIF 6–10 с** — killer-хук для r/WebGames и itch. Записывать с экрана.
Эти два — приоритет A1 из `IMPROVEMENT_PLAN.md`; визуалы выше их дополняют, не заменяют.

## Рекомендация
- Cover: **faceoff** (дефолт) или **finisher** (если ставка на вирусность).
- Первым визуалом на itch-странице ставить **finisher-баннер/GIF**, не правила.
- Reddit-пост: `banner_finisher` + 6-сек GIF добивания.
