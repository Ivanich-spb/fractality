# CLAUDE.md — Fractality

## Концепция игры

Fractality — 2D pixel art игра для itch.io (HTML5).
Симбиоз Ultimate Tic-Tac-Toe (9 досок × 9 клеток) с персонажами в стиле Mortal Kombat.
Каждый персонаж имеет уникальный визуал символов, звуки и одну суперспособность за партию.
После победы — 5-секундный таймер на "Fractality" (вводишь паттерн из клеток = буква персонажа).
Долгосрочная killer feature: всё ключевое действие должно ощущаться как анимированный пиксель-арт файтинг — персонажи, `X/O`, закрытие малых досок, победный Fractality-finisher и draw-сценка.

## Creative/IP Direction

Текущий публичный ростер уже отделён от archetype-id: `Scorched Paw`, `Sub-Furro`, `Raithunder`, `Shawmancer`. Технические `internal_id` остаются `scorpion`, `sub_zero`, `raiden`, `shang_tsung`.
Имена пока не менять без явного запроса.

Новая творческая траектория: кото-бойцы как аркадный fighting-game homage. Игра может сохранять узнаваемость через цвет, суперспособность, боевой архетип и отдельные костюмные мотивы, но публичная айдентика должна быть оригинальной: собственные кошачьи персонажи, собственные силуэты, звуки, фразы и лор.

Не копировать один-в-один костюмы, логотипы, позы, реплики, биографии или точные комбинации визуальных элементов известных бойцов. Внутренне можно мыслить слотами вроде "ice fighter" или "fire hook fighter", но наружу выпускать оригинальных кото-персонажей.

## Технический стек

- Движок: Godot 4.6
- Язык: GDScript
- Рендерер: GL Compatibility
- Разрешение: 960×540 (pixel art, 16:9 Web/itch target)
- Платформа: HTML5 (itch.io)
- Тестовый фреймворк: GUT (Godot Unit Test)
- VCS: git, атомарные коммиты
- Локализация: минимум English/Russian, английский язык по умолчанию

## Структура папок

```
res://
├── scenes/
│   ├── game/          # MetaBoard, Board, Cell
│   ├── ui/            # меню, выбор персонажа, HUD
│   └── effects/       # частицы, анимации
├── scripts/
│   ├── core/          # GameState, BoardLogic, AI, AbilitySystem
│   ├── characters/    # CharacterData
│   └── ui/            # UI контроллеры
├── assets/
│   ├── sprites/       # спрайты персонажей, символов, досок
│   ├── audio/         # звуки, музыка
│   ├── fonts/         # шрифты
│   └── shaders/       # шейдеры свечения, эффекты
├── resources/
│   └── characters/    # .tres файлы персонажей
├── addons/
│   └── gut/           # GUT тестовый фреймворк (vendored в git)
└── test/
    └── core/          # unit-тесты (зеркалят scripts/)
```

## Репозиторий

- `addons/gut/` хранится в git, чтобы тесты запускались после клона без ручной установки плагина.
- `Godot.app/`, `.godot/`, экспортные сборки и системные файлы не коммитятся.
- `.uid` файлы Godot коммитятся вместе с соответствующими ресурсами/скриптами для стабильных ссылок.

## Web export и itch.io

- Локальная версия Godot для текущего проекта: `4.6.2.stable`.
- Matching export templates ставятся в `~/Library/Application Support/Godot/export_templates/4.6.2.stable/`.
- Для браузерного MVP используется preset `Web MVP` в `export_presets.cfg`.
- Export output: `export/web/index.html`; весь каталог `export/` остаётся локальным и не коммитится.
- Команда release export:

```sh
./Godot.app/Contents/MacOS/Godot --headless --export-release "Web MVP" export/web/index.html
```

- Локальная проверка Web build:

```sh
python3 -m http.server 8060 --directory export/web
```

- Автоматический smoke:

```sh
node tools/web_smoke/web_smoke.mjs
```

- Smoke script должен экспортировать Web MVP, открыть локальный build через HTTP, проверить видимый `canvas`, собрать console/page errors и сохранить screenshots desktop `960x540` и mobile landscape в `tools/web_smoke/output/`.

- ZIP для itch.io готовится из содержимого `export/web`, не из родительской папки:

```sh
(cd export/web && zip -qr ../fractality-web-mvp.zip .)
```

- Для itch.io загружать ZIP с содержимым `export/web`, сначала только на Draft/Restricted page. Public включать отдельным решением после проверки первого впечатления.
- Текущий UI рассчитан на 960×540 landscape; на мобильных проверять минимум landscape viewport, portrait может letterbox-иться.

### itch.io API update

- Для повторяемого обновления build использовать официальный `butler` CLI через локальный wrapper:

```sh
python3 tools/itch_upload/itch_upload.py
```

- Требования:
  - `butler` установлен и доступен в `PATH`;
  - itch.io API key лежит только в локальном `.env` как `BUTLER_API_KEY` или `ITCH_API_KEY`;
  - deploy target по умолчанию `kukuruzo/fractality:web`.
- Wrapper запускает GUT, Web export, web smoke и затем `butler push export/web ...`.
- Для проверки команд без upload:

```sh
python3 tools/itch_upload/itch_upload.py --dry-run
```

## Соглашения по именованию

- Файлы и папки: `snake_case` (board_logic.gd, game_screen.tscn)
- Классы: `PascalCase` (class_name BoardLogic)
- Переменные и методы: `snake_case`
- Константы: `UPPER_SNAKE_CASE`
- Сигналы: `snake_case` прошедшее время (move_made, board_won)
- Тест-файлы: `test_` префикс (test_board_logic.gd)

## Архитектурные решения

### Autoloads (синглтоны)
- `GameState` — состояние партии, сигналы, ходы
- `AudioManager` — каналы звука (music, sfx, voice)
- `SceneManager` — переходы между сценами с fade

### Данные персонажей
- `CharacterData` extends Resource — .tres файл на персонажа
- Все параметры (спрайты, звуки, способность, Fractality-паттерн) в одном ресурсе
- Обязательный контракт ключей для `sprite_refs` и `audio_refs` описан в `assets/ASSET_MAP.md`.
- Новый персонаж должен иметь все ключи из `CharacterData.REQUIRED_SPRITE_REF_KEYS` и `CharacterData.REQUIRED_AUDIO_REF_KEYS`; отсутствующие ассеты временно пишутся пустой строкой и используют fallback.

### Сигналы
- Общение через сигналы, не прямые ссылки
- GameState эмитит сигналы → UI/визуал подписывается
- Причины невалидных действий формируются в `GameState` и отдаются UI короткими сигналами/hints; `BoardLogic` остаётся чистой boolean-валидацией.

### Модульность UI-кода
- Не делать Godot-контроллеры по 1000 строк. Целевой размер одного `.gd` файла: 300-500 строк; превышение допускается только как осознанное исключение.
- `GameScreen` должен связывать компоненты, а не содержать всю игру. Вынесенные зоны ответственности: `FractalityFlow`, `AITurnController`, `ResultOverlay`, `CenterBanner`, `FirstMatchOnboarding`, layout/presenter/feedback helpers.
- Новые таймеры, delayed calls, overlay creation и browser-smoke helpers не добавлять прямо в `GameScreen`, если их можно оформить отдельным классом с тестируемым контрактом.

### First-run UX
- Первый запуск должен объясняться через компактные HUD hints и визуальные состояния досок.
- Не использовать tutorial wall, модальные обучения или длинные тексты поверх поля.
- Все hints локализовать через `assets/i18n/ui.csv`; RU-строки держать короткими для 960×540.
- Onboarding через действие: первый ход подсвечивает доступные доски, следующий hint объясняет forced board, неправильный клик пульсирует активную доску, первый ability targeting показывает ghost target state.
- Match flow должен быть понятным без отдельного tutorial: из партии можно вернуться в меню, после win/draw HUD показывает короткий итог и следующий шаг.
- Ability clarity важнее длинного текста: `Freeze` = “block one board for opponent's next move”, `Spear` = “choose board; after your move opponent goes there”.
- Игровой UI — versus layout: `PLAYER1/X` слева, `PLAYER2/O` справа, доска в центре, подсказки и actions снизу.
- Текущий ход показывается подсветкой боковой player panel; верхнюю техническую строку с turn/board/fighter не возвращать.
- `PlayerPanel` показывает крупный portrait/sprite, имя и одну кнопку способности. Не дублировать ability в нижнем HUD, не возвращать отдельные строки `Ready/Used`, `Use {ability}` и `X/O` внутри боковой панели.
- `PlayerPanel` должен оставаться готовым к замене placeholder-портрета на будущий `TextureRect`/bitmap-арт котика.
- Портреты персонажей подключаются через `CharacterData.sprite_refs["portrait"]`; при отсутствии ресурса UI показывает fallback внутри portrait area.
- Короткие реакции на ход/ability/AI-turn/result должны оставаться UI-only и не попадать в `BoardLogic`.
- `Menu` и `Restart` — вторичные нижние действия; ability control должен оставаться главным действием игрока в активной панели персонажа.

### Animated Juice и Fractality
- Character-specific marks: `X/O` рисуются через UI-only `MarkView` как символы персонажей, а не универсальные текстовые буквы.
- Закрытие малой доски даёт крупный overlay победителя: огненный/крюковой `X`, ледяной `O` и будущие варианты под ростер.
- Fractality после победы — отдельное post-win состояние: 5 секунд на ввод подсвеченной комбинации малых досок, затем `FinisherScene` запускает character-specific payoff над проигравшим.
- Успех Fractality должен ощущаться как аркадный finisher: например, Sub-Furro замораживает каток под проигравшим котиком, тот поскальзывается/падает/мяукает, HUD говорит `Sub-Furro wins. Fractality! Meow`. Текущий MVP использует pixel-art placeholder sprites, затем их можно заменить production sprite/audio ассетами по `assets/ASSET_MAP.md`.
- Ошибка или таймаут не запускают спец-расправу: только plain win вроде `Sub-Furro wins`, а проигравший котик грустит/умывает лапку.
- `CharacterData.fractality_pattern` трактуется как координаты мета-доски 3×3; успех/провал Fractality не меняет победителя партии.
- Ничья — отдельный comic relief payoff через `DrawScene`: дискошар/placeholder, локализованная надпись draw/ничья и оба котика пьют молочко.
- Эти эффекты должны быть визуальным слоем поверх существующей логики; `BoardLogic` не знает про анимации, таймеры, дискошар или финальные сценки.
- Все звуковые события идут через `/root/AudioManager`; пустые `audio_refs` являются валидным fallback-состоянием до появления реальных `.ogg`.
- ElevenLabs API wrapper находится в `tools/elevenlabs_audio/`: manifest-first workflow, `--dry-run` перед расходом credits, ключ только через `ELEVENLABS_API_KEY`.
- Коммитить можно только runtime `.ogg` и source notes; raw MP3, `.env` и `tools/elevenlabs_audio/out/` остаются локальными.

### Локализация
- Публичный UI, меню, onboarding, ability text и itch-facing игровые тексты должны быть готовы к локализации.
- Минимальный набор языков: English (`en`) и Russian (`ru`).
- Английский — язык по умолчанию для первого запуска и Web/itch.io билда.
- В игре нужна явная возможность выбрать язык; выбор должен сохраняться между сессиями, когда будет добавлен persistence/settings слой.
- Не зашивать публичные строки прямо в игровые контроллеры, если строка должна попасть в релизный UI; использовать ключи/таблицу локализации.
- Текущий источник переводов: `assets/i18n/ui.csv`; runtime-регистрация и сохранение locale идут через `LocalizationManager`.
- В Web export raw CSV может быть недоступен как обычный файл, поэтому `LocalizationManager` должен уметь загружать импортированные `ui.en.translation`/`ui.ru.translation`.

### AI
- `BoardLogic` — чистая логика без Node, переиспользуется в AI для симуляции
- Minimax с alpha-beta pruning, ограничение 500ms для Web
- Первый PVE-срез: отдельный стартовый экран с `PVP`/`VS AI`, человек играет `PLAYER1/X`, AI играет `PLAYER2/O`.
- Сложность AI выбирается в `MainMenu`: `Easy`, `Medium`, `Hard`, `Extra Hard`, default `Medium`.
- В первом PVE-срезе AI может один раз использовать `Freeze` простой эвристикой перед обычным ходом; затем ход всё равно проходит через `GameState.make_move`.
- Если способность освобождает active board из-за блокировки, `GameState` отдаёт UI-safe сигнал причины; `BoardLogic` остаётся без знания о способностях.
- Character select уже подключён в `MainMenu`; полноценный AI-поиск с учётом всех способностей не подключать без отдельного запроса.

## Asset Pipeline

### Графика
- Использовать доступный `imagegen` skill для концептов, портретов, мокапов и pixel-art references.
- Планировать графику по `assets/ASSET_MAP.md`: common UI/effects, per-character states, marks, finishers и draw scene.
- Утверждённый art direction — единый detailed feline arcade pixel-art стиль из текущего Scorched Paw/Sub-Furro reference sheet: полосатые коты, крупные читаемые морды и лапы, шарф/простой костюм, насыщенные fire/ice/soul/lightning эффекты. Старый Sub-Furro hooded/cyber/cute placeholder style больше не использовать как production target.
- Runtime pixel sprites делать по `assets/sprites/SPRITE_PIPELINE.md`: сначала source sheet с фиксированной сеткой и safe area, затем координатная нарезка без trim/crop по содержимому.
- Не коммитить sprite strip с обрезанными ногами/ушами, плавающим масштабом кадров, грязным alpha fringe или нецентрированными `X/O`; такие проблемы чинятся в source sheet, а не offset-ами в UI.
- Контракт размеров: player strips `384x96`, small marks `128x32`, board claims `512x128`, если другой размер заранее не внесён в `assets/ASSET_MAP.md`.
- Production assets генерировать группами, а не одним огромным imagegen-листом: identity, player states, marks, ability effects, finisher phases, victim states, draw. Каждую группу утверждать и перегенерировать отдельно.
- Персонаж считается production-ready только после readiness check из `assets/ASSET_MAP.md`: заполнены panel states, marks, ability visuals, `finisher_setup`/`finisher_impact`/`finisher_aftermath`, victim-state coverage, source notes, import и in-game smoke.
- Finisher/Fractality generation rule: не рисовать второго полноценного персонажа рядом с кастером. Кастер и его эффект идут в caster/effect sheet, а проигравший получает отдельный `lose_fractality_victim`/`status_*` asset в своём поле или панели.
- Каждый персонаж должен иметь victim-state coverage для чужих Fractality/effects. При генерации нового героя делай не только его собственные caster/win assets, но и реакции на эффекты остальных героев: pulled/burned для Scorched Paw, frozen/slip для Sub-Furro, shocked для Raithunder, soul-drained для Shawmancer.
- Сгенерированные изображения не считать финальными автоматически: перед коммитом проверить читаемость в 960×540, стилистическую цельность и лицензионный статус.
- Для публичных ассетов хранить заметку об источнике/лицензии рядом с ассетом или в отдельном manifest-файле, когда появится первый набор ассетов.
- MVP-портреты можно хранить в `assets/sprites/portraits/` как imported PNG вместе с `.import` и записью в `promo/assets/source_notes.md`.

### Аудио
- Планировать звук по `assets/ASSET_MAP.md`: per-character voice/ability/finisher keys, common UI sounds и draw scene.
- Планируемый внешний пайплайн: ElevenLabs Sound Effects/Music для мяу-UI, шипения, ударов, мурчащего ambience, коротких loop-тем боя и character one-shots.
- ElevenLabs skill/plugin сейчас не является частью репозитория; настройку выполнять отдельно, если потребуется генерация звука.
- API keys, `.env` и любые секреты не коммитить.
- Аудио должно усиливать кошачью аркадную айдентику, а не копировать узнаваемые фразы или музыкальные темы существующих франшиз.

## Методология: TDD/BDD

**Цикл разработки для каждого модуля:**
1. Написать failing тесты (RED) → коммит `test(scope): ...`
2. Реализовать минимальный код для прохождения тестов (GREEN) → коммит `feat(scope): ...`
3. Рефакторинг если нужен → коммит `refactor(scope): ...`

Тесты в `test/` зеркалят структуру `scripts/`.
Никогда не коммитить код с упавшими тестами.

## Git workflow — атомарные коммиты

**Формат:** `<type>(<scope>): <description>`

**Типы:**
- `feat` — новая функциональность
- `fix` — исправление бага
- `test` — добавление/изменение тестов
- `refactor` — рефакторинг без изменения поведения
- `docs` — документация
- `chore` — настройка, зависимости
- `style` — форматирование

**Scope:** core, ai, characters, ui, audio, effects, meta

**Примеры:**
```
test(core): add failing tests for board win detection
feat(core): implement board win detection
refactor(core): extract win lines into constant
feat(ai): implement minimax with alpha-beta pruning
feat(characters): add Sub-Furro character resource
```

## Правила для Claude

- Комментарии в коде: на русском языке
- Стиль: следовать GDScript style guide (отступы табами)
- Не добавлять фичи сверх запрошенного
- Не смешивать тесты и реализацию в одном коммите
- Перед реализацией модуля — всегда сначала тесты

## Ростер персонажей

**Фракция O (Нолики):**
| Персонаж | Цвет | Способность |
|---|---|---|
| Sub-Furro (`sub_zero`) | #00BFFF | Freeze: заблокировать одну доску для следующего хода соперника |
| Shawmancer (`shang_tsung`) | #00FF80 | Soul Erase: удалить один любой символ на открытой доске |
| Reptile | #39FF14 | Poison: блокировать клетку на 2 хода |
| Kitana | #DA70D6 | Fan: переставить 2 свои фигуры в доске |

**Фракция X (Крестики):**
| Персонаж | Цвет | Способность |
|---|---|---|
| Scorched Paw (`scorpion`) | #FF4500 | Spear: перенаправить врага на другую доску |
| Raithunder (`raiden`) | #00FFFF | Lightning Line: очистить один глобальный горизонтальный ряд |
| Liu Kang | #FF6600 | Dragon: продублировать фигуру в симметричную клетку |
| Night Paw | #8B00FF | Shadow Step: будущий мобильный/теневой архетип |
