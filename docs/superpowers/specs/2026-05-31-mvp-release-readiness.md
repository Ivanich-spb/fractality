# MVP Release Readiness — Fractality

Дата аудита: 2026-05-31. Заменяет устаревшие части `IMPROVEMENT_PLAN.md` (от 05-19).

## Вердикт

Игра функционально готова к закрытому (draft) релизу. Один технический блокер
(размер web-билда) закрыт в этой сессии; остаются пробелы в материалах первого
впечатления и проверке onboarding в браузере перед публичным показом.

## Снимок готовности

**Готово:**
- Ядро BoardLogic/GameState/AbilitySystem; AI с тайм-бюджетом (не фризит браузер). 275 тестов зелёные.
- Полная партия UTTT; PVP и VS AI (4 сложности); Fractality visual timer; finisher/draw сцены; Tournament-режим.
- Ростер из 4 (Scorched Paw, Sub-Furro, Raithunder, Shawmancer): спрайты, по 3 ogg, finishers, marks, victim-states (MVP-качество). Бывший C3 фактически закрыт.
- Announcer-аудио: все 4 `*_wins` + `finish_him` + `choose_your_destiny` + `fractality_title`.
- Локализация EN/RU + переключение + сохранение; onboarding-хинты.
- Web export собирается чисто (exit 0); web_smoke зелёный; itch draft + butler-workflow.
- Promo cover'ы (imagegen) в `promo/shipping/`.

## Риски

| # | Приоритет | Проблема | Статус |
|---|---|---|---|
| R1 | P0 | Web-билд 56 МБ pck (51 МБ — `source_sheets/`, не нужные в runtime). | **РЕШЕНО** 2026-05-31: исключены из экспорта, pck 56→14 МБ, smoke зелёный (commit `04cd06b`). |
| R2 | P0 | Нет реальных геймплейных скриншотов/GIF (cover есть, геймплей `TBD`). | **ЧАСТИЧНО** 2026-05-31: 3 реальных скриншота + живой GIF из билда в `promo/shipping/gameplay/`. Killer finisher-GIF — отдельная задача (ручная запись/demo-режим). |
| R3 | P0 | Onboarding/понятность правил не проверены в реальном браузере на 960×540. | **РЕШЕНО** 2026-05-31: `play_smoke.mjs` прогоняет первую партию в браузере — ходы, ответы AI, onboarding-хинты ("You can play anywhere"→"Board N is active"), 0 ошибок. |
| R4 | P1 | Длина партии UTTT (~до 81 хода) спорит с «короткой сочной» подачей. | открыто |
| R5 | P1 | Весь арт — заявленный MVP-placeholder, не финальный pass. | открыто |
| R6 | P2 | Нет volume-слайдера/паузы; ElevenLabs голос/`--dry-run` (C7). | открыто |

## Минимальный план (ship-blockers)

1. ~~R1 — ужать web-билд (исключить `source_sheets`).~~ ✅ Сделано.
2. R3 — пройти первую партию в браузере (EN default, RU без рестарта, ход/ability/AI/победа/Fractality/возврат в меню).
3. R2 (минимум) — 3 реальных скриншота + 1 finisher-GIF из билда; на itch первым — finisher, не правила.
4. Финальный gate: GUT 275, web_smoke зелёный, ZIP из `export/web`, butler на draft, проверка в itch-iframe, затем public.

## Оптимальный план (минимальный + первое впечатление)

5. R4 — индикатор прогресса мета-доски и/или опциональный короткий матч (мета-победа по 2 линиям), TDD.
6. Killer-контент: отполированный finisher-GIF под TikTok/Shorts + пост в r/WebGames.
7. Полиш: тайминги finisher/AI-turn, SFX-микс; volume-слайдер и пауза.
8. R5 — выборочный art/audio pass на самые видимые места (cover-персонажи, marks).
9. Гигиена: обновить `ROADMAP.md`/`IMPROVEMENT_PLAN.md` под факт; отозвать засвеченный ElevenLabs-ключ; C7 `--dry-run`.
