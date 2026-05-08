# ROADMAP.md — Fractality

## Цель

Собрать короткую, читаемую и сочную HTML5-игру для itch.io: Ultimate Tic-Tac-Toe как тактическая дуэль кото-бойцов с одной суперспособностью на персонажа и финальным Fractality-паттерном после победы.

## Phase 0 — Репозиторий и базовый стек

Статус: done.

- Godot-проект создан и настроен под 640×360, GL Compatibility, pixel art.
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
- Подготовить cover image, минимум 3 скриншота/GIF и краткое описание без прямого упоминания Mortal Kombat.
- Сначала использовать Draft/Restricted page, публично публиковать только после полировки первого впечатления.

## Phase 5 — Roster Expansion и Polish

Статус: current — UI redesign / versus layout.

Цель: довести игру до публичного itch.io-релиза.

- Добавить первый PVE-срез: отдельный стартовый экран, выбор `PVP`/`VS AI`, человек играет `PLAYER1/X`, AI играет `PLAYER2/O`. Статус: done.
- Добавить выбор сложности AI: `Easy`, `Medium`, `Hard`, `Extra Hard`, default `Medium`. Статус: done.
- Включить простое одноразовое использование `Freeze` для AI перед обычным ходом; полный поиск с учётом способностей остаётся на потом. Статус: done.
- Добавить gameplay polish: возврат `match -> menu`, result hints, понятные ability result hints и объяснение `Freeze -> choose any`. Статус: done.
- Пересобрать матчевый UI в versus layout: кото-панели игроков по бокам, доска в центре, подсказки и действия снизу. Статус: current.
- Расширить ростер после вертикального среза, не раньше.
- Добавить новые способности по одной, через tests-first цикл.
- Отполировать AI difficulty, animation timing, SFX mix и feedback на ходах.
- Добавить настройки громкости, выбор языка, перезапуск партии, паузу и минимальный onboarding.
- Подготовить публичные имена, финальный roster copy и страницу itch.io.

## Текущий следующий шаг

Проверить UI redesign / versus layout в Web: боковые панели игроков, подсветка активного хода, нижняя action bar, `PVP`/`VS AI`, RU/EN и отсутствие переполнений в 640×360.
