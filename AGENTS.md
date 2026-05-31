# AGENTS.md — Fractality

## Рабочий контекст

- Проект находится в `/Users/ivanich/Documents/fractality`.
- Перед реализацией всегда прочитай `CLAUDE.md` и `ROADMAP.md`.
- Документация и комментарии в коде ведутся на русском языке.
- Текущий публичный фокус: 2D pixel art HTML5-игра для itch.io на Godot 4.6.
- Публичный игровой UI должен поддерживать минимум English/Russian; английский — язык по умолчанию.

## Процесс разработки

- Следуй TDD: сначала failing GUT-тесты, затем минимальная реализация, затем рефакторинг при необходимости.
- Не коммить код с падающими тестами.
- Коммиты атомарные, формат: `<type>(<scope>): <description>`.
- Для GDScript используй табы и локальный стиль проекта.
- Не добавляй фичи сверх запроса без явного согласования.
- Не переименовывай технические `internal_id` и папки ассетов персонажей без отдельного решения; публичные `display_name` уже отделены от archetype-id.

## Архитектурные правила

- `BoardLogic` остаётся чистой логикой без `Node` и прямых UI-зависимостей.
- `GameState` управляет партией и сообщает UI через сигналы.
- AI симулирует ходы через копии `BoardLogic`, не мутируя оригинальное состояние.
- Новые игровые системы сначала проектируются как тестируемое ядро, затем подключаются к сценам.
- Не выращивай 1000-строчные Godot-контроллеры. Цель для одного `.gd` файла — 300-500 строк; больше допустимо только при явной необходимости.
- `GameScreen` должен быть координатором `GameState`, `MetaBoard`, HUD, player panels и controller-компонентов. Таймеры Fractality, AI-turn, result overlay, banners и onboarding выноси в отдельные классы.
- Новые публичные UI-строки планируй через локализацию, а не как навсегда зашитый текст.
- Переводы текущего UI держи в `assets/i18n/ui.csv`; язык переключается через `LocalizationManager`.
- Для Web export не полагайся только на raw CSV: Godot импортирует переводы в `ui.<locale>.translation`, и runtime должен поддерживать этот fallback.
- First-run onboarding держи коротким и action-driven: hint/status в HUD, подсветка доступных досок, active-board pulse на ошибке, без tutorial wall и без перекрытия игрового поля.
- Игровой экран строится как versus layout: слева `PLAYER1/X`, справа `PLAYER2/O`, доска в центре, status/actions снизу.
- Целевой runtime viewport: `960×540`. Проверяй читаемость на desktop `960×540` и mobile landscape; старый `640×360` больше не является целевой плотностью UI.
- Текущий ход показывай подсветкой панели игрока, а не перегруженной строкой текста наверху.
- `Menu` и `Restart` — вторичные действия в нижней action bar; ability живёт только в активной `PlayerPanel` и не дублируется в HUD.
- `PlayerPanel` должен показывать крупный portrait/sprite, имя и одну кнопку способности. Не возвращай отдельные `X/O`, `Ready/Used` и `Use {ability}` в боковую панель без отдельного решения.
- Портреты игроков подключай через `CharacterData.sprite_refs["portrait"]`; если ассета нет, `PlayerPanel` обязан сохранять fallback внутри portrait area.
- Полный контракт графики и звука живёт в `assets/ASSET_MAP.md`; новые персонажи должны заполнять все обязательные ключи `CharacterData.sprite_refs` и `CharacterData.audio_refs`, даже если часть значений пока пустые строки.
- Отсутствующий asset ref не должен ломать игру: UI/audio слой использует fallback и продолжает матч.
- Interaction polish должен быть UI-only: pop/flash/подсветки живут в `Cell`/`Board`/`PlayerPanel`, не в `BoardLogic`.
- Текущий killer-juice milestone: `MarkView`, character-specific `X/O`, large board-closure marks, `FinisherScene`/`DrawScene` с pixel-art placeholders, `AudioManager` fallback foundation и ElevenLabs wrapper.
- Будущий killer-juice слой: animated pixel-art персонажи, sprite-sheet marks, production finisher sprite/audio assets и полноценная draw-сценка с дискошаром/молочком.
- Fractality и draw payoff проектируй как post-match UI/effects state поверх `GameState`, без встраивания таймеров и анимаций в `BoardLogic`.
- `CharacterData.fractality_pattern` сейчас трактуется как координаты мета-доски 3×3; UI принимает клик по подсвеченной малой доске и не меняет итог партии.
- Успешный Fractality обязан запускать `FinisherScene`: winner payoff + visible loser consequence. Ошибка или таймаут дают plain win и грустную loser reaction без спец-расправы.
- Аудио вызывай только через `/root/AudioManager`; пустые или отсутствующие refs не должны падать и не должны блокировать матч.
- ElevenLabs генерация живёт в `tools/elevenlabs_audio/`: сначала запускай `generate_audio.py --dry-run`, реальные calls только с локальным `ELEVENLABS_API_KEY`.
- Любой сгенерированный `.ogg` требует запись в `assets/audio/source_notes.md`; raw MP3 и `tools/elevenlabs_audio/out/` не коммитить.
- Невалидные клики должны давать UI-safe причину через `GameState`, не через `BoardLogic`.
- Match flow: игрок должен иметь путь `menu -> match -> result -> restart/menu`, без перезапуска приложения.
- Ability clarity: `Freeze` объясняется простым правилом “block one board for opponent's next move”; `Spear` объясняется как выбор доски, куда соперника отправит следующий ход.
- Первый PVE-срез: `PLAYER1/X` — человек, `PLAYER2/O` — AI, сложность выбирается в `MainMenu`, default `Medium`.
- AI может один раз использовать `Freeze` или `Soul Erase` простой эвристикой перед обычным ходом; сам ход всегда проходит через `GameState.make_move`.
- Character select уже живёт в `MainMenu`: слева X-фракция, справа O-фракция. Новых бойцов добавляй через `CharacterData` resource + полный asset contract, а не через хардкод в `GameState`.
- `addons/gut/` хранится в git; `Godot.app/`, `.godot/` и экспортные сборки не коммитятся.

## Web export

- Для itch.io используется preset `Web MVP` из `export_presets.cfg`.
- Export templates должны соответствовать локальному Godot: `4.6.2.stable`.
- Локальный output: `export/web/index.html`; каталог `export/` не коммитить.
- Базовая команда export:

```sh
./Godot.app/Contents/MacOS/Godot --headless --export-release "Web MVP" export/web/index.html
```

- Локальный smoke лучше делать через HTTP server, а не открывать `index.html` напрямую:

```sh
python3 -m http.server 8060 --directory export/web
```

- Автоматический smoke script:

```sh
node tools/web_smoke/web_smoke.mjs
```

- Скрипт экспортирует Web MVP, поднимает локальный server, проверяет canvas/console errors и сохраняет screenshots в `tools/web_smoke/output/`; этот output не коммитить.

- ZIP для itch.io собирай из содержимого `export/web`:

```sh
(cd export/web && zip -qr ../fractality-web-mvp.zip .)
```

- Для повторяемых обновлений itch.io через API используй официальный `butler` wrapper:

```sh
python3 tools/itch_upload/itch_upload.py
```

- Требования: `butler` в `PATH`, `BUTLER_API_KEY` или `ITCH_API_KEY` в локальном `.env`, канал по умолчанию `kukuruzo/fractality:web`.
- API key, `.env` и любые deploy-секреты не коммитить. Для проверки без upload:

```sh
python3 tools/itch_upload/itch_upload.py --dry-run
```

- Проверяй desktop 960×540 и mobile landscape. Portrait сейчас допустимо letterbox-ится, потому что игра проектируется как 16:9 board-first UI.

## Творческое направление

- Текущий публичный ростер: `Scorched Paw`, `Sub-Furro`, `Raithunder`, `Shawmancer`; технические id пока `scorpion`, `sub_zero`, `raiden`, `shang_tsung`.
- Направление: кото-бойцы как аркадный fighting-game homage.
- Разрешено сохранять узнаваемые архетипы через цвет, суперспособность, боевой вайб и отдельные костюмные мотивы.
- Нельзя копировать точные силуэты, логотипы, фразы, лор, позы и костюмы один-в-один.
- Публичная айдентика должна быть оригинальной: кошачьи персонажи, собственные имена, собственные звуки и визуальные детали.

## Ассеты и инструменты

- Для концептов, портретов, мокапов и pixel-art reference можно использовать доступный `imagegen` skill.
- Production sprite workflow описан в `assets/sprites/SPRITE_PIPELINE.md`: генерируй source sheets с фиксированной сеткой, safe area и chroma-key/transparent background; runtime PNG нарезай только по координатам, без ручного crop по видимым пикселям.
- Утверждённый стиль персонажей — detailed feline arcade pixel art из Scorched Paw/Sub-Furro reference sheet: полосатые коты, крупные читаемые морды и лапы, шарфы/простые костюмы, насыщенные fire/ice эффекты. Не возвращайся к старому hooded/cyber/cute placeholder стилю Sub-Furro.
- Генерируй персонажа по группам, а не одним огромным imagegen-файлом: identity, player states, marks, ability effects, finisher phases, victim states, draw. Каждую группу проверяй отдельно.
- Персонаж production-ready только после полного readiness check из `assets/ASSET_MAP.md`: panel states, marks, ability visuals, `finisher_setup`/`finisher_impact`/`finisher_aftermath`, victim-state coverage, source notes и runtime smoke.
- Fractality/finisher assets не должны помещать кастера и жертву рядом в одном кадре. Победитель кастует эффект со своей стороны, а проигравший получает воздействие в своём поле/панели. Генерируй отдельно caster/effect, board overlay и victim-state.
- Для каждого персонажа обязательно планируй victim-state ассеты на чужие Fractality/effects: например Sub-Furro должен иметь состояния, когда его тянут/обжигают Scorched Paw, бьёт молния Raithunder или высасывает душу Shawmancer. Не ограничивайся только ассетами, где персонаж сам кастует свою способность.
- Player strips должны оставаться `384x96` (`4×96x96`), small marks `128x32` (`4×32x32`), board claims `512x128` (`4×128x128`), если иной размер заранее не записан в `assets/ASSET_MAP.md`.
- Перед коммитом sprite asset проверяй размеры, alpha, центрирование, отсутствие обрезанных ног/ушей/хвоста и Godot import nearest/no mipmaps.
- Для SFX и музыки планируется внешний пайплайн ElevenLabs Sound Effects/Music.
- ElevenLabs API keys, `.env` и любые секреты не добавлять в репозиторий.
- Сгенерированные ассеты коммитить только вместе с заметкой об источнике/лицензии.
- Целевые аудио-направления: мяу-UI, шипение, удары, мурчащий ambience, короткие loop-темы боя, character one-shots.

## Проверки

- Основная команда тестов:

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit
```

- Перед завершением работы проверь `git status --short --branch`.
- Если staged-изменения есть, убедись, что `Godot.app/` не попал в индекс.
