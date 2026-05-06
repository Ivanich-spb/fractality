# CLAUDE.md — Fractality

## Концепция игры

Fractality — 2D pixel art игра для itch.io (HTML5).
Симбиоз Ultimate Tic-Tac-Toe (9 досок × 9 клеток) с персонажами в стиле Mortal Kombat.
Каждый персонаж имеет уникальный визуал символов, звуки и одну суперспособность за партию.
После победы — 5-секундный таймер на "Fractality" (вводишь паттерн из клеток = буква персонажа).

## Технический стек

- Движок: Godot 4.6
- Язык: GDScript
- Рендерер: GL Compatibility
- Разрешение: 640×360 (pixel art, масштабируется целочисленно)
- Платформа: HTML5 (itch.io)
- Тестовый фреймворк: GUT (Godot Unit Test)
- VCS: git, атомарные коммиты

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

### Сигналы
- Общение через сигналы, не прямые ссылки
- GameState эмитит сигналы → UI/визуал подписывается

### AI
- `BoardLogic` — чистая логика без Node, переиспользуется в AI для симуляции
- Minimax с alpha-beta pruning, ограничение 500ms для Web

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
feat(characters): add Sub-Zero character resource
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
| Sub-Zero | #00BFFF | Freeze: заморозить доску на 1 ход |
| Reptile | #39FF14 | Poison: блокировать клетку на 2 хода |
| Kitana | #DA70D6 | Fan: переставить 2 свои фигуры в доске |
| Ermac | #8B00FF | Telekinesis: сыграть 2 хода подряд |

**Фракция X (Крестики):**
| Персонаж | Цвет | Способность |
|---|---|---|
| Scorpion | #FF4500 | Spear: перенаправить врага на другую доску |
| Raiden | #00FFFF | Lightning: сыграть на любой доске |
| Liu Kang | #FF6600 | Dragon: продублировать фигуру в симметричную клетку |
| Shang Tsung | #00FF80 | Soul Steal: скопировать способность врага |
