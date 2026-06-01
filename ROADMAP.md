# ROADMAP.md — Fractality

## Цель

Собрать короткую, читаемую и сочную HTML5-игру для itch.io: Ultimate Tic-Tac-Toe как тактическая дуэль кото-бойцов с одной суперспособностью на персонажа и финальным Fractality-паттерном после победы.

## Phase 0 — Репозиторий и базовый стек

Статус: done.

- Godot-проект создан и настроен под 960×540, GL Compatibility, pixel art.
- `BoardLogic`, `GameState` и `AIPlayer` покрыты GUT-тестами.
- `addons/gut/` vendored в git.
- `Godot.app/`, `.godot/`, экспортные сборки и системные файлы исключены из git.
- `.uid`, `.editorconfig`, `.gitattributes` и icon-файлы приведены к осознанному состоянию.

## Phase 1 — Playable Board UI

Статус: done.

Цель: одна полностью играбельная партия Ultimate Tic-Tac-Toe без персонажей.

- Создать сцены `MetaBoard`, `Board`, `Cell` и базовый HUD.
- Подключить UI к `GameState` через сигналы, без прямой игровой логики в визуальных нодах.
- Отображать активную доску, занятые клетки, выигранные малые доски, победу и ничью.
- Поддержать мышь и базовое touch-взаимодействие для HTML5.
- Добавить smoke/scene tests там, где это оправдано, и сохранить зелёные core-тесты.

## Phase 2 — Character Data и Ability System

Статус: done.

Цель: вертикальный срез на 2 персонажа.

- Добавить `CharacterData` resource: internal id, display name, faction, color, symbol style, ability id, Fractality pattern, audio refs, sprite refs.
- Добавить `AbilitySystem` как тестируемое ядро поверх `BoardLogic`/`GameState`.
- Реализовать первые две способности: freeze board и redirect target board.
- Сохранить текущие имена ростера как reference-архетипы до отдельного решения о публичных именах.
- Проверить, что способности не ломают валидность ходов, смену активной доски и условия победы.

## Phase 3 — Feline Visual Identity и Audio Direction

Цель: заменить ощущение фан-гейма на оригинальную кото-аркаду, сохранив узнаваемость архетипов.

- Сформировать visual bible: кото-бойцы, 90s arcade vibe, pixel art, читаемые цвета, оригинальные силуэты.
- Сформировать и поддерживать `assets/ASSET_MAP.md`: общий UI/effects, per-character states, marks, finishers, draw scene, audio keys и fallback policy. Статус: current.
- Для каждого архетипа оставить способность/цвет/боевой вайб, но изменить силуэт, детали костюма, фразы и лор.
- Использовать `imagegen` для concept art, портретов, mood frames и pixel-art references.
- Заложить ElevenLabs SFX/Music pipeline для мяу-UI, шипения, ударов, loop-тем и character one-shots.
- Перед коммитом каждого ассета фиксировать источник, лицензию и статус использования.

## Phase 4 — Web Export и itch.io Draft

Цель: готовый тестовый HTML5-билд и закрытая itch.io-страница.

- Добавить базовую локализацию публичного UI: English/Russian, English по умолчанию. Статус: done.
- Добавить выбор языка в настройках или на первом экране; выбор сохраняется через `LocalizationManager`. Статус: done.
- Установить matching Godot 4.6.2 Standard Export Templates. Статус: done локально.
- Создать Web export preset с single-threaded/no-threads export и `index.html` entrypoint. Статус: done.
- Экспортировать Web build, проверить запуск локально и в браузере. Статус: done.
- Добавить first-run polish: короткие EN/RU hints, причины невалидных кликов, визуальные состояния доступности досок. Статус: done.
- Подготовить cover image, минимум 3 скриншота/GIF и краткое описание без прямого упоминания Mortal Kombat. Статус: done — cover в `promo/shipping/`, реальные геймплейные скриншоты и killer finisher-GIF в `promo/shipping/gameplay/`.
- Сначала использовать Draft/Restricted page, публично публиковать только после полировки первого впечатления.

## Phase 5 — Roster Expansion и Polish

Статус: done для текущего 2-character vertical slice.

Цель: довести игру до публичного itch.io-релиза.

- Добавить первый PVE-срез: отдельный стартовый экран, выбор `PVP`/`VS AI`, человек играет `PLAYER1/X`, AI играет `PLAYER2/O`. Статус: done.
- Добавить выбор сложности AI: `Easy`, `Medium`, `Hard`, `Extra Hard`, default `Medium`. Статус: done.
- Включить простое одноразовое использование `Freeze` для AI перед обычным ходом; полный поиск с учётом способностей остаётся на потом. Статус: done.
- Добавить gameplay polish: возврат `match -> menu`, result hints, понятные ability result hints и объяснение `Freeze -> choose any`. Статус: done.
- Пересобрать матчевый UI в versus layout: кото-панели игроков по бокам, доска в центре, подсказки и действия снизу. Статус: done.
- Добавить первые MVP-портреты кото-бойцов, UI-only feedback на ход/ability/AI-turn/result и source notes для generated assets. Статус: done.
- Расширить ростер после вертикального среза, не раньше. Статус: done — подключены все 4 бойца (Scorched Paw, Sub-Furro, Raithunder, Shawmancer) со спрайтами, аудио, finisher/marks/victim-states (MVP-качество).
- Добавить новые способности по одной, через tests-first цикл. Статус: done для 4 способностей (Freeze, Spear, Lightning Line, Soul Erase).
- Отполировать AI difficulty, animation timing, SFX mix и feedback на ходах. Статус: частично (AI difficulty + feedback done; SFX mix/тайминги дорабатываются).
- Добавить настройки громкости, выбор языка, перезапуск партии, паузу и минимальный onboarding. Статус: язык/restart/onboarding done; volume-слайдер и пауза остаются.
- Подготовить публичные имена, финальный roster copy и страницу itch.io.

## Phase 6 — Killer Juice: Animated Identity и Fractality

Статус: current — production pixel/audio asset pass.

Цель: превратить понятный MVP в запоминающуюся аркадную игру с анимированным пиксель-артом и фирменными payoff-моментами.

- Перевести персонажей из статичных портретов в анимированный pixel art: idle, active turn, ability use, win, draw reaction.
- Сделать `X/O` не абстрактными буквами, а character-specific animated marks: у огненного кота ember/hook `X`, у ледяного кота frost/ice `O`. Статус: done для code-driven MVP.
- Держать одинаковый asset contract для всех персонажей через `CharacterData.REQUIRED_*_REF_KEYS`; отсутствующие файлы используют fallback. Статус: done.
- При закрытии малой доски показывать большой красивый animated mark победителя поверх доски: огненный `X`, ледяной `O` и будущие варианты под каждого бойца. Статус: done для code-driven MVP.
- После победы запускать Fractality/Fatality-like finisher: за 10 секунд игрок должен нажать подсвеченную комбинацию клеток; успех запускает `FinisherScene` с character-specific воздействием на проигравшего, провал оставляет обычный win и грустную реакцию loser. Статус: current с pixel-art placeholders.
- При ничьей показывать comic relief `DrawScene`: сверху появляется дискошар/placeholder, локализованная надпись `Draw`, оба котика пьют молочко из мисочек. Статус: current с pixel-art placeholders.
- Добавить `AudioManager` foundation: UI/character/finisher/draw audio keys безопасно вызываются даже при пустых refs. Статус: done.
- Добавить локальную ElevenLabs API-обвязку: manifest, dry-run, безопасный env key flow, `.ogg` targets и source notes. Статус: done для wrapper/manifest.
- Добавить первый runtime SFX pack: UI click/invalid, отдельные character mark sounds, Fractality prompt/success/fail, finisher impacts/meows и draw jingle/milk loop. Статус: done для MVP candidate.
- Упростить `Freeze` до понятного правила: одна доска заблокирована только для следующего хода соперника. Статус: done.
- Разделить `GameScreen` на контроллеры и helpers, удерживая экран как coordinator-layer до 300-500 строк. Статус: done.
- Добавить first-match onboarding через действие: доступные доски, forced board, active-board attention flash и ghost ability targeting. Статус: done.
- Добавить автоматический Web smoke script на Node/Playwright с export, локальным HTTP server, canvas check и desktop/mobile screenshots. Статус: done.
- Закрыть MVP stabilization gate: GUT, Web export и Web smoke проходят; `tools/` исключён из Godot resource scan через `.gdignore`. Статус: done.
- Начать production pixel/audio asset pass: заменить code-driven placeholders на первые настоящие sprite/audio loops по `assets/ASSET_MAP.md`. Статус: current.
- Подключить первые animated player panel strips и sprite marks для обычных клеток/закрытых досок. Статус: done для MVP placeholders.
- Провести readability pass: viewport 960×540, более крупные доски/персонажи, ability только в `PlayerPanel`, без дублирующих `Use Spear`, `Ready` и `X/O` в боковых рамках. Статус: done.
- Добавить startup splash перед меню: cat-in-circle emblem, sliding `FRACTALITY` wordmark, short meow-techno intro и original arcade announcer line. Статус: current.
- Перейти от 2-character vertical slice к 4-fighter roster: публичные имена `Scorched Paw`, `Sub-Furro`, `Raithunder`, `Shawmancer`, выбор X/O персонажей в меню, новые способности `Lightning Line` и `Soul Erase`. Статус: current.
- Все эффекты должны быть оригинальными, кошачьими и аркадными; без копирования фраз, поз, логотипов и сцен известных файтингов.

## Текущий следующий шаг

Проверить 4-fighter select в браузере, оценить читаемость новых placeholder sprites, затем продолжить production art/audio pass для Raithunder/Shawmancer finishers и announcer lines. Текущие branding/player/mark sprites и SFX остаются MVP placeholders, не финальным маркетинговым материалом.
