# ASSET_MAP.md — Fractality

## Цель

Этот файл фиксирует контракт ассетов для всех персонажей и общих сцен. Каждый новый персонаж должен иметь одинаковые ключи в `CharacterData.sprite_refs` и `CharacterData.audio_refs`; отсутствующие файлы временно указываются пустой строкой и должны иметь fallback в UI/audio layer.

## Структура

```text
assets/
  sprites/
    branding/
    characters/{character_id}/
    marks/{character_id}/
    finishers/{character_id}/
    draw_scene/
    effects/
    ui/
  audio/
    announcer/
    characters/{character_id}/
    finishers/{character_id}/
    draw_scene/
    ui/
    music/
```

Текущие `character_id`: `scorpion`, `sub_zero`, `raiden`, `shang_tsung`.
Публичные имена первого ростера: `Scorched Paw`, `Sub-Furro`, `Raithunder`, `Shawmancer`.
`character_id` остаются техническими archetype-id, чтобы не ломать пути ассетов.

## Character Sprite Keys

Эти ключи должны быть в `CharacterData.sprite_refs`.

| Key | Назначение | MVP fallback |
|---|---|---|
| `portrait` | боковая панель/меню | символ `X/O` |
| `idle` | обычное ожидание | portrait |
| `active_turn` | сейчас ходит этот персонаж | подсветка панели |
| `thinking` | AI думает | `active_turn` |
| `place_mark` | поставил знак | `Cell.play_mark_feedback()` |
| `ability_start` | начал суперсилу | board flash |
| `ability_success` | способность сработала | board flash |
| `win_plain` | выиграл без Fractality | result highlight |
| `win_fractality` | выиграл и запустил Fractality | result highlight + finisher state |
| `lose_plain` | проиграл без спец-финиша | sad wash state |
| `lose_fractality_victim` | получил Fractality от соперника | victim state |
| `draw` | ничья, 4-frame milk-break/lapping animation | draw text |
| `hurt` | короткая реакция на воздействие | panel shake |
| `status_frozen` | заморожен/скользит | blue victim state |
| `status_burned` | обожжён/огненный impact | warm victim state |
| `status_pulled` | притянут/сбит крюком | pulled victim state |
| `mark_cell` | маленький знак клетки | code-driven `MarkView` |
| `mark_cell_pop` | анимация постановки знака | `MarkView.play_pop()` |
| `mark_board_claim` | большой знак закрытой доски | code-driven overlay |
| `mark_fractality_trace` | подсветка Fractality-паттерна | targetable board state |
| `finisher_setup` | начало спец-сценки | panel pulse |
| `finisher_impact` | основной impact | panel shake/rotation |
| `finisher_victim_loop` | цикл жертвы | victim state |
| `finisher_aftermath` | aftermath после impact | result state |

## Character Production Readiness

Персонаж нельзя считать готовым для публичного visual pass, если заполнены только idle/marks. Готовность проверяется группами:

| Production group | Required keys / files |
|---|---|
| Identity | `portrait`, menu/select preview, palette/reference source |
| Player panel states | `idle`, `active_turn`, `thinking`, `place_mark`, `ability_start`, `ability_success`, `win_plain`, `win_fractality`, `lose_plain`, `draw`, `hurt` |
| Marks | `mark_cell`, `mark_cell_pop`, `mark_board_claim`, `mark_fractality_trace` |
| Ability visuals | overlay/effect суперспособности, related `status_*` if applicable |
| Finisher phases | `finisher_setup`, `finisher_impact`, `finisher_aftermath`, optional `finisher_victim_loop` |
| Victim states | реакция этого персонажа на Fractality/effects каждого другого героя |
| Runtime | refs in `CharacterData`, source notes, import files, in-game smoke |

Production generation must happen by group, not as one huge source file. Store each source sheet separately under `assets/sprites/source_sheets/{character_id}/`, for example `sub_furro_player_states_grid_source.png`, `sub_furro_marks_grid_source.png`, `sub_furro_finisher_phases_grid_source.png`, `sub_furro_victim_states_grid_source.png`.

If a group is missing or still placeholder, keep the status as `fallback/planned` in this file and do not call the character production-ready.

## Character Audio Keys

Эти ключи должны быть в `CharacterData.audio_refs`.

| Key | Назначение |
|---|---|
| `voice_win_plain` | фраза победы без Fractality |
| `voice_fractality` | фраза вида `{name} wins! Fractality!` |
| `voice_lose` | проигрыш/грустное мяу |
| `voice_hurt` | короткий hurt meow |
| `voice_draw` | реакция на ничью |
| `ability_start` | запуск суперсилы |
| `ability_hit` | попадание суперсилы |
| `mark_place` | постановка знака |
| `finisher_setup` | старт finisher-сценки |
| `finisher_impact` | удар/падение/заморозка |
| `finisher_victim_meow` | мяук проигравшего |
| `finisher_announcer` | announcer line |

## Common UI и Effects

```text
assets/sprites/ui/
  meta_board_frame.png
  meta_board_backdrop.png
  meta_board_overlay.png
  board_cell_idle.png
  board_cell_active.png
  board_cell_targetable.png
  board_cell_frozen.png
  board_cell_blocked.png
  button_normal.png
  button_hover.png
  button_pressed.png

assets/sprites/effects/
  ember_flash.png
  frost_flash.png
  impact_star.png
  smoke_puff.png
  timer_warning.png
  screen_flash.png

assets/audio/ui/
  click.ogg
  hover.ogg
  invalid.ogg
  timer_tick.ogg
  timer_last_second.ogg
  fractality_prompt.ogg
  fractality_success.ogg
  fractality_fail.ogg
  match_start.ogg
  match_win.ogg
```

## Startup Splash

```text
assets/sprites/branding/
  fractality_cat_emblem.png
  fractality_wordmark.png

assets/audio/music/
  splash_intro.ogg

assets/audio/announcer/
  fractality_title.ogg
  scorpion_wins_plain.ogg (planned)
  scorpion_wins_fractality.ogg (planned)
  sub_zero_wins_plain.ogg (planned)
  sub_zero_wins_fractality.ogg (planned)
```

Startup splash is an original feline arcade-fighter homage: circular cat emblem,
sliding `FRACTALITY` wordmark, short meow-techno intro, then a dark original
announcer line. Do not copy the Mortal Kombat dragon, logo type, melody, samples,
exact rhythm pattern, or a specific actor voice.

## Finishers

Finisher — это reward за успешный ввод Fractality-паттерна. Ошибка или таймаут не запускают спец-расправу: показывается plain win и грустная реакция проигравшего.

Production-правило: finisher assets не рисуют кастера и жертву рядом как единую сцену. Победитель запускает эффект со своей стороны, а проигравший получает воздействие в своём поле/панели.

- caster/effect: жест победителя, projectile, sigil, floor effect, impact overlay;
- victim-state: отдельный `lose_fractality_victim` или `status_*` для персонажа, который получает эффект;
- board/effect overlay: ледяной пол, огненная цепь, lightning sweep, soul-drain dissolve.

Пример: Sub-Furro кастует лёд, но поскальзывается противник в своём квадрате. Scorched Paw кастует огненную лапу-цепь, а жертва отдельно получает pulled/burned state.

Каждый персонаж должен иметь coverage как жертва чужих Fractality/effects, а не только свои caster/win ассеты. Минимальный набор victim-state для полного ростера:

| Incoming effect | Required victim-state key | Пример состояния |
|---|---|---|
| Scorched Paw / Spear Fractality | `status_pulled` + `status_burned` или `lose_fractality_victim` | персонажа дёргает огненная лапа-цепь, дым/обожжённая реакция |
| Sub-Furro / Freeze Fractality | `status_frozen` + `lose_fractality_victim` | ледяной пол под жертвой, скольжение/падение |
| Raithunder / Lightning Fractality | `status_shocked` или `lose_fractality_victim` | шерсть дыбом, lightning stun, маленький smoke puff |
| Shawmancer / Soul Fractality | `status_soul_drained` или `lose_fractality_victim` | призрачное вытягивание души, сонная/полупрозрачная реакция |

Self-effect victim-state не является обязательным blocker для текущего ростера: персонаж не получает собственный Fractality. Например, Raithunder не обязан иметь production `status_shocked` для себя, а Shawmancer не обязан иметь production `status_soul_drained` для себя; эти refs могут оставаться fallback/future, пока нет другого героя с тем же incoming effect.

При production pass нового персонажа сначала делай его own-caster set, затем victim-state set против всех уже существующих Fractality effects.

```text
assets/sprites/finishers/{character_id}/
  setup.png
  impact.png
  victim_loop.png
  aftermath.png

assets/audio/finishers/{character_id}/
  setup.ogg
  impact.ogg
  victim_meow.ogg
  announcer.ogg
```

Первые planned finisher concepts:

| Character | Success payoff | Plain fallback |
|---|---|---|
| `sub_zero` | ледяной каток под проигравшим, ноги разъезжаются, падение, мяу | loser грустит и умывает лапку |
| `scorpion` | тёплый hook/ember pull, проигравшего резко дёргает и накрывает дымком | loser грустит и умывает лапку |
| `raiden` | lightning shock/arcade thunder payoff | fallback spear-like impact до production pass |
| `shang_tsung` | soul erase/green mist payoff | fallback spear-like impact до production pass |

## Draw Scene

Ничья — отдельная comic relief сценка, не Fractality.

```text
assets/sprites/draw_scene/
  disco_ball.png
  draw_title.png
  milk_bowl_left.png
  milk_bowl_right.png
  cats_drinking_loop.png

assets/audio/draw_scene/
  disco_jingle.ogg
  milk_sip_loop.ogg
  happy_meow_left.ogg
  happy_meow_right.ogg
```

## Единый Visual Style

Утверждённый стиль персонажей — detailed feline arcade pixel art из текущего Scorched Paw/Sub-Furro reference sheet: полосатые коты, крупные читаемые морды, выразительные лапы, шарф/простой костюм, насыщенные fire/ice/soul/lightning эффекты, `#ff00ff` source background для нарезки.

Не использовать больше старый Sub-Furro hooded/cyber/cute placeholder style как основу для production assets. Для всех новых героев сначала генерировать reference/source sheet в стиле утверждённой пары Scorched Paw/Sub-Furro, затем нарезать runtime strips по `assets/sprites/SPRITE_PIPELINE.md`.

Для `mark_cell` и `mark_fractality_trace` использовать простой статичный знак без мелких деталей. Детализированные snow/ember/soul/lightning эффекты живут в `mark_cell_pop`, `mark_board_claim`, ability overlays и finisher/effect assets, но не в базовом `32x32` знаке клетки.

## Текущий статус

| Asset | Status |
|---|---|
| `scorpion.sprite_refs["portrait"]` | готов MVP placeholder; Scorched Paw graphics readiness закрыт по группам player states / marks / ability visuals / finisher phases / victim states |
| `sub_zero.sprite_refs["portrait"]` | подключён Sub-Furro v5 production pass в новом Scorched Paw/Sub-Furro style |
| `raiden.sprite_refs["portrait"]` | подключён Raithunder v1 Thunder Monk runtime batch; non-self victim states для Freeze / Spear / Soul исправлены corrective pass 2026-05-23 |
| `shang_tsung` | подключён Shawmancer v2 Nine-Lives Mystic pass из среднего варианта; большой `O` без лапы и фоновой плашки; non-self victim states для Freeze / Spear / Lightning исправлены corrective pass 2026-05-23 |
| `idle` / `active_turn` / `ability_start` / `win_plain` / `lose_plain` | Sub-Furro v5, Raithunder v1 и Shawmancer v2 production-oriented strips подключены; Scorched Paw `win_plain` / `lose_plain` обновлены из нового стиля вместо старого blocky placeholder |
| `menu_preview` | optional strip для selector-экрана; Shawmancer использует padded `menu_preview_v2`, чтобы не обрезаться в меню |
| `win_fractality` | caster strip во время успешного Fractality; Shawmancer использует transparent safe-area `win_fractality_v3` вместо обрезанного `v2`; Scorched Paw strip отличим от `ability_start` за счёт отдельного Fractality aura |
| `thinking` / `place_mark` / `ability_success` / `draw` / `hurt` | `draw` для всех 4 бойцов подключён как отдельный 4-frame milk-break strip; остальные state strips подключены по персонажам |
| `mark_cell` / `mark_board_claim` | Sub-Furro v5 simple static O, Scorched Paw ember X, Raithunder v1 lightning X и Shawmancer v2 clean soul O подключены |
| `mark_cell_pop` / `mark_fractality_trace` | Sub-Furro v5 O variants, Scorched Paw static ember X variants, Raithunder v1 simple lightning X variants и Shawmancer v2 soul O variants подключены |
| `finisher_*` | Sub-Furro v5, Scorched Paw Hook Yarn Inferno, Raithunder v1 и Shawmancer v2 soul setup/impact/aftermath подключены; Scorched Paw `victim_loop` пока mirrors impact strip |
| `assets/sprites/effects/scorpion_spear_target_board.png` | Scorched Paw Spear target-board rounded-chain overlay подключён как board feedback |
| `assets/sprites/effects/raiden_lightning_line_v1.png` | Raithunder Lightning Line effect strip подготовлен как ability visual asset |
| `assets/sprites/effects/shang_tsung_soul_erase_v2.png` | Shawmancer Soul Erase effect strip подготовлен как ability visual asset |
| `assets/sprites/characters/sub_zero/status_burned_v5.png` | Sub-Furro victim-state для Scorched Paw Fractality подключён в новом стиле |
| startup branding | cat emblem and wordmark подключены к `StartupSplash` |
| startup/announcer audio | `splash_intro` and Fractality announcer refs подключены |
| audio | `AudioManager` foundation и ElevenLabs wrapper готовы, runtime `.ogg` подключаются постепенно |
| draw scene | MVP pixel-art placeholders подключены к `DrawScene` |
| `assets/sprites/ui/meta_board_frame.png` | source/reference imagegen frame для текущего поля |
| `assets/sprites/ui/meta_board_backdrop.png` | runtime нижний декоративный слой мета-доски `480×480` |
| `assets/sprites/ui/meta_board_overlay.png` | runtime верхний слой `480×480` с точными прозрачными окнами под 9 code-driven досок |
| `assets/sprites/effects/sub_zero_frozen_board_v5.png` | full-cover freeze strip подключён к `Board` как frozen overlay |

## Правила добавления

- Не коммитить generated/public asset без source/license note.
- Sprite source notes ведутся в `assets/sprites/source_notes.md`.
- Sprite production workflow ведётся по `assets/sprites/SPRITE_PIPELINE.md`: fixed-grid source sheets, safe area, coordinate slicing, no hand-crop, обязательная проверка alpha/centering/import.
- Текущие player/mark strips — runtime MVP placeholders для проверки flow и масштаба UI; не считать их финальным публичным art pass.
- Audio source notes ведутся в `assets/audio/source_notes.md`; ElevenLabs manifest живёт в `tools/elevenlabs_audio/fractality_audio_manifest.json`.
- API keys, `.env`, raw MP3 и `tools/elevenlabs_audio/out/` не коммитить.
- Для нового персонажа сначала заполнить все обязательные ключи пустыми строками, затем заменять placeholders реальными файлами.
- Если ключ указывает на пустую строку или отсутствующий файл, UI/audio layer обязан использовать fallback и не падать.
- Публичные ассеты должны уходить от прямого копирования известных файтингов: цвет/способность/вайб можно сохранить, силуэт, фраза, лор и конкретная постановка должны быть оригинальными.
