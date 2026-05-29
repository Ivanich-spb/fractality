# Дизайн: визуальный таймер Fractality (вместо текстового обратного отсчёта)

Дата: 2026-05-29
Статус: design (brainstorming) — ожидает review-гейта пользователя перед разбивкой в план.

## Контекст и зачем

Сейчас post-win Fractality (`FractalityFlow`) даёт игроку `TIME_LIMIT = 10.0` секунд на ввод
паттерна подсвеченных клеток, а оставшееся время показывается **текстом** в HUD
(`UI_FRACTALITY_FINISH_TIMER` = "Finish the pattern: {time}s"). Промах списывает
`MISS_PENALTY = 2.0` секунды. Цели — 8 случайных клеток из всех 81.

Пользователь хочет, чтобы концовка ощущалась более «аркадно» и читалась без текста:
**9 секунд**, и вместо числового таймера каждую секунду снизу-вверх заполняется по одной
клетке в **крайнем левом** и **крайнем правом** глобальных столбцах поля 9×9. Эти два
столбца при этом **исключаются** из кликабельных Fractality-таргетов, чтобы «таймерные»
клетки и «клик-цели» не пересекались.

Это чисто визуальный/UX-слой поверх существующей логики. `BoardLogic` не затрагивается
(он и так не знает про Fractality, таймеры и анимации — см. CLAUDE.md).

## Решения (зафиксированы в Q&A брейншторма)

| Вопрос | Решение |
|---|---|
| Лимит времени | **9** (было 10) |
| Что заполняется | по **1 клетке в левом + 1 в правом** глобальном столбце за «секунду» (18 клеток за 9 шагов) |
| Направление | **снизу-вверх** (нижняя строка поля → верхняя) |
| Внешний вид таймерной клетки | **яркий цвет без символа** (не марк победителя, не цель) |
| Таргеты Fractality | **исключить оба крайних столбца**; все 9 board'ов остаются валидными |
| Пенальти за промах | **1 клетка** (промах мгновенно «съедает» один шаг заполнения) |
| Текстовый таймер в HUD | **убрать** — визуальных клеток достаточно |
| Старт Fractality | символы матча убираются (уже так), появляются только клетки-цели |
| Подход | спека → план → TDD-реализация (как Phase 0/1/2) |

## Выбранный подход (A): дискретная step-модель + тонкое расширение рендера клетки

Рассмотренные альтернативы:

- **A — дискретные шаги в `FractalityFlow` + рендер через существующий путь Cell/Board
  (выбрано).** `remaining: float` заменяется на `filled_steps: int` (0→9). Повторяющийся
  `Timer` 1.0s двигает шаг на +1; промах двигает шаг на +1 немедленно и перезапускает
  интервал (так «1 промах = 1 клетка», без двойного удара у границы секунды). Когда
  `filled_steps == 9` → timeout. Таймерные клетки рисуются через **уже существующий** путь
  `meta_board → board → cell` добавлением одного состояния клетки `timer_filled`. Логика
  порядка заполнения — чистая и полностью тестируемая.
- **B — оставить float-таймер, выводить клетки из elapsed.** `TIME_LIMIT` остаётся 9.0,
  `filled = 9 - ceil(remaining)`, пенальти = 1.0с. Меньше правок, но смешивает непрерывную и
  дискретную модели; «промах = ровно 1 клетка» становится приблизительным, а заполнение
  «снизу-вверх» дёргается относительно 0.1с тика. **Отклонено.**
- **C — отдельная нода `FractalityTimerView` владеет анимацией заполнения.** Максимально
  развязано, но таймерные клетки — это **уже** клетки на доске; новая нода дублирует рендер
  без выгоды. **Избыточно.**

Вывод: **A** точно ложится на ментальную модель «клетки и есть таймер», не трогает
`BoardLogic`, переиспользует существующий fractality-рендер.

## Математика поля 9×9

Цель `Vector2i(board_idx, cell_idx)`, оба в 0..8. Глобальные координаты:

- `global_col(board_idx, cell_idx) = (board_idx % 3) * 3 + (cell_idx % 3)`
- `global_row(board_idx, cell_idx) = (board_idx / 3) * 3 + (cell_idx / 3)` (целочисленное деление)

Левый столбец = `global_col == 0`: board ∈ {0,3,6}, cell ∈ {0,3,6}.
Правый столбец = `global_col == 8`: board ∈ {2,5,8}, cell ∈ {2,5,8}.

### Порядок заполнения таймера (снизу-вверх)

Для шага `s` (1..9): `gr = 9 - s`. Для столбца со смещением `co` (0 = левый, 2 = правый):

- `board = (gr / 3) * 3 + co`
- `cell  = (gr % 3) * 3 + co`

Каждый шаг заполняет **две** клетки (левая + правая). `filled_timer_cells(filled_steps)`
возвращает `2 * filled_steps` клеток.

| step `s` | gr | левая `(board,cell)` | правая `(board,cell)` |
|---|---|---|---|
| 1 | 8 | (6,6) | (8,8) |
| 2 | 7 | (6,3) | (8,5) |
| 3 | 6 | (6,0) | (8,2) |
| 4 | 5 | (3,6) | (5,8) |
| 5 | 4 | (3,3) | (5,5) |
| 6 | 3 | (3,0) | (5,2) |
| 7 | 2 | (0,6) | (2,8) |
| 8 | 1 | (0,3) | (2,5) |
| 9 | 0 | (0,0) | (2,2) |

После 9 шагов оба столбца полностью заполнены = время вышло.

### Исключение крайних столбцов из таргетов

В `_generate_targets()` строим список flat-индексов 0..80, но **пропускаем** все, у которых
`global_col(board, cell) ∈ {0, 8}` (где `board = flat / 9`, `cell = flat % 9`). Остаётся 63
клетки; `TARGET_COUNT = 8` спокойно помещается. Все 9 board'ов остаются валидными (средние
board'ы 1,4,7 не имеют крайних клеток вообще; крайние board'ы теряют только свой столбец).

## Изменения по файлам

### `scripts/ui/fractality_flow.gd`
- `TIME_LIMIT` (float 10.0) → **`TIMER_STEPS := 9`** (int). `MISS_PENALTY` (2.0с) удаляется —
  пенальти теперь «+1 шаг».
- Состояние: `remaining: float` → `filled_steps: int` (0..9). `_penalty_seconds`,
  `_started_msec`, `_revealed_count`, `REVEAL_INTERVAL` удаляются (stagger по elapsed больше
  не нужен — все цели показываются сразу при старте).
- Таймер: `wait_time = 1.0`, повторяющийся; `_on_timer_tick()` → `_advance_fill()`.
- `_advance_fill()`: `filled_steps += 1`; если `filled_steps >= TIMER_STEPS` → `_finish(false,
  "UI_FRACTALITY_TIMEOUT")`; иначе emit `fill_advanced(filled_steps)`.
- Промах (`_register_miss`): `misses += 1`; вызвать `_advance_fill()` + перезапустить интервал
  (`_timer.start()`), чтобы не было двойного шага у границы секунды. Сигнал `target_missed`
  сохраняется (тряска поля + звук в `game_screen`).
- Новый публичный API: `filled_timer_cells() -> Array[Vector2i]` (по `filled_steps`),
  `get_filled_steps_for_test() -> int`.
- Сигнал `timer_changed(remaining: float)` → **`fill_advanced(filled: int)`**. На `start()`
  после `started` эмитим `fill_advanced(0)` для первичного рендера.
- `revealed_targets()` → возвращает все `targets` (без stagger), либо удаляется и
  потребители читают `targets` напрямую. (Решим в плане — минимально инвазивно: вернуть все.)
- AI-auto путь (`_run_ai_auto`, `handle_cell_selected` в режиме AI) работает как раньше; вместо
  `timer_changed` эмитит `fill_advanced(filled_steps)`.

### `scripts/ui/cell.gd`
- Новое состояние `_timer_filled: bool`. Метод-расширение `set_fractality_state(..., timer_filled :=
  false)` **или** отдельный `set_timer_fill(bool)` (выберем в плане).
- `_normal_bg_color()` / `_normal_border_color()`: при `_timer_filled` — **яркий** fill без
  символа (например bg `#ff6b3d`, border `#ffd08a`; финальные цвета подберём, чтобы отличались
  от целей `#ffe071`/`#2b2610` и от марков). `_mark_view.visible = false`.
- Таймерная клетка **не** кликается как цель: в fractality-режиме она не targeted и не marked,
  а board её столбца и так не selectable, если это не цель.

### `scripts/ui/board.gd` / `scripts/ui/meta_board.gd`
- `refresh_fractality_challenge(target_cells, clicked_cells, player, character, timer_cells :=
  [])` — пробросить `timer_cells` в каждый `board.set_fractality_mode(..., timer_cells)` →
  `cell.set_fractality_state(..., timer_filled)`.

### `scripts/ui/game_screen.gd`
- Переименовать обработчик `_on_fractality_timer_changed(remaining)` →
  `_on_fractality_fill_advanced(filled: int)`; перецепить на сигнал `fill_advanced`.
- В обработчике: вызвать `meta_board.refresh_fractality_challenge(... ,
  fractality_flow.filled_timer_cells())`; звук «последних секунд» — играть при `filled >=
  TIMER_STEPS - 3` (последние 3 шага) вместо `remaining <= 3.0`.
- `connect`/wiring строки (`fractality_flow.timer_changed.connect(...)`) обновить.

### `scripts/ui/game_screen_presenter.gd`
- `show_fractality_hint`: убрать ветки с `{time}` (`UI_FRACTALITY_FINISH_TIMER` /
  `_URGENT`). Для human — статичный инструкционный hint без времени; для AI-auto — оставить
  короткий статичный hint без `{time}`.

### `assets/i18n/ui.csv`
- `UI_FRACTALITY_FINISH_TIMER`, `UI_FRACTALITY_FINISH_TIMER_URGENT`, `UI_FRACTALITY_AI_TIMER`
  больше не нуждаются в `{time}`. Заменить на статичные строки (или переиспользовать
  существующий `UI_FRACTALITY_FINISH = "Finish the pattern" / "Заверши паттерн"`). Строки с
  `-2s` (`UI_FRACTALITY_MISS = "Wrong cell! -2s"`) → «Wrong cell» без `-2s` (пенальти теперь не
  в секундах). Точную судьбу каждого ключа зафиксируем в плане.

## Влияние на тесты (что переписать в TDD)

Существующие fractality-тесты в `test/ui/test_playable_board_ui.gd` завязаны на старую модель —
их нужно адаптировать как часть RED-фазы:

- `test_game_screen_fractality_wrong_cell_is_a_miss_not_instant_loss` — `assert_lt(remaining,
  10.0)` → проверка `filled_steps` выросло на 1 после промаха.
- `test_game_screen_fractality_timer_plays_last_second_sound` — вызовы
  `_on_fractality_timer_changed(5.0/2.5/...)` → `_on_fractality_fill_advanced(filled)` с
  шагами; проверять звук на последних 3 шагах.
- `test_game_screen_fractality_timeout_finishes_match`, success-тесты, AI-auto тесты —
  проверить, что таргеты не содержат клеток крайних столбцов; finish_timeout по-прежнему
  работает.

Новые тесты:

- `FractalityFlow`: таргеты **не** содержат `global_col ∈ {0,8}`.
- `FractalityFlow`: `TIMER_STEPS == 9`; `filled_timer_cells(s)` отдаёт точный bottom-up порядок
  (по таблице выше) и `2*s` клеток.
- `FractalityFlow`: тик двигает `filled_steps` +1; на 9-м шаге — timeout-finish.
- `FractalityFlow`: промах двигает `filled_steps` +1 (пенальти = 1 клетка) и эмитит
  `target_missed`.
- `Cell`: `timer_filled` → яркий bg/border, `_mark_view` скрыт, не selectable.
- `MetaBoard`: `refresh_fractality_challenge` с `timer_cells` помечает крайние клетки как
  filled.
- Presenter/HUD: hint при Fractality не содержит числового времени.

## Не входит в объём

- Не меняем правила/исход партии (`BoardLogic`, `GameState`): успех/провал Fractality не влияет
  на победителя (CLAUDE.md).
- Не меняем `FinisherScene`/`DrawScene` (Issue #1 уже выполнен и смержен).
- Не меняем AI-логику поиска хода.
- Не трогаем количество целей (`TARGET_COUNT` остаётся 8) и арт ассеты.

## Открытые мелочи для плана (не блокируют дизайн)

- Финальные hex-цвета яркой таймерной клетки (подберём для читаемости в 960×540).
- Отдельный метод `set_timer_fill` vs расширение `set_fractality_state` — выберем по минимальной
  инвазивности к существующим вызовам/тестам.
- Точные новые строки i18n для hint без `{time}`.
