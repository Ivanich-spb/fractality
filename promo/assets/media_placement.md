# Media Placement — какой ассет в какой пост

Карта: какие картинки/GIF куда вставлять. Все файлы — в `promo/shipping/`.
Ссылка везде: https://kukuruzo.itch.io/fractality

## Ассеты

| Ключ | Файл | Для чего |
|---|---|---|
| **finisher.gif** | `gameplay/finisher.gif` | Killer-визуал (FRACTALITY! + добивание). Showcase-каналы, первый кадр внимания. |
| **gameplay.gif** | `gameplay/gameplay.gif` | Понятная партия (ходы + AI). Feedback-каналы, «как играется». |
| **screen-menu** | `gameplay/gameplay-menu.png` | Versus-меню, 4 бойца, режимы. itch screenshots. |
| **screen-start** | `gameplay/gameplay-match-start.png` | Старт партии, хинт «играй где угодно». itch screenshots. |
| **screen-played** | `gameplay/gameplay-match-played.png` | Партия в процессе. itch screenshots. |
| **cards (×4)** | `spotlight_{scorched_paw,sub_furro,raithunder,shawmancer}.jpg` | Карточки бойцов + способности. Галереи/треды/«meet the fighters». JPG — лёгкие. |
| **banner** | `banner_finisher_1280x720.png` | Шапка постов/itch banner. |
| **cover** | `cover_*_itch_630x500.png` | itch cover (thumbnail). |
| **theme bg / embed** | `itch-page-background.jpg`, `itch-embed-bg.jpg` | itch theme (фон страницы / за плеером). |

## Куда что вставлять — по постам

### itch.io
- **Cover**: `cover_finisher_itch_630x500.png` (или faceoff/cute — на вкус).
- **Screenshots-галерея** (в порядке): `finisher.gif` → `spotlight_scorched_paw.jpg` → `spotlight_sub_furro.jpg` → `spotlight_raithunder.jpg` → `spotlight_shawmancer.jpg` → `gameplay-menu.png` → `gameplay-match-played.png`.
- **Theme → IMAGES**: Banner = `banner_finisher_1280x720.png`, Background = `itch-page-background.jpg`, Embed BG = `itch-embed-bg.jpg`.
- **Devlog-пост** (`dev_blog_release.md`): шапка — `finisher.gif`; в тело можно вставить 4 карточки бойцов под секцией «The fighters».

### Reddit
- **r/playmygame** — `gameplay.gif` (показывает, как играется).
- **r/godot** — `gameplay.gif`.
- **r/indiegames / r/gamedevscreens** — **галерея**: `finisher.gif` первым, затем 4 карточки `spotlight_*.jpg` (Reddit поддерживает мультизагрузку). Это «meet the roster» одним постом.

### X / Bluesky
- **Пост 1**: `finisher.gif` + release-текст (`social_posts.md` → Release).
- **Тред** (ответами): 4 карточки `spotlight_*.jpg`, по одной на твит, подпись = имя + способность («Scorched Paw — Spear: drag your opponent to a board you pick», и т.д.).

### Discord
- **Godot / Café** — `gameplay.gif` (5–8 сек, упор на читаемость доски).
- **GameDevNetwork / Indie showcase** — `gameplay.gif` + опц. 1–2 карточки `spotlight_*.jpg`.

### DTF / GameDev.ru (RU)
- **DTF** — `finisher.gif` в шапке + 4 карточки `spotlight_*.jpg` галереей в теле.
- **GameDev.ru** — `gameplay.gif` (feedback-тред).

### IndieDB / Newgrounds / Games Press
- `finisher.gif` + 4 карточки `spotlight_*.jpg` + 2 геймплейных скрина (как медиа новости).

## Правило
- На showcase-каналах первый визуал — всегда `finisher.gif`.
- Карточки бойцов — комплектом (все 4), чтобы читался ростер; не по одной вразнобой.
- На feedback-каналах достаточно `gameplay.gif`, без перегруза картинками.
