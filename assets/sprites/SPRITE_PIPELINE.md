# SPRITE_PIPELINE.md — генерация и нарезка без артефактов

## Цель

Этот файл фиксирует рабочий пайплайн для production sprite assets. Главный принцип: финальные runtime PNG нельзя получать ручным crop "по глазу". Все sheets должны иметь фиксированную сетку, safe area и нарезаться только по координатам.

## Размеры runtime strips

| Тип | Размер strip | Кадры | Размер кадра |
|---|---:|---:|---:|
| Player panel state | `384x96` | 4 | `96x96` |
| Small cell mark | `128x32` | 4 | `32x32` |
| Board claim mark | `512x128` | 4 | `128x128` |
| Status/effect strip | `384x96` | 4 | `96x96` |

Если нужен другой размер для finisher/draw-сцены, сначала записать его в `assets/ASSET_MAP.md`, затем генерировать source sheet под этот размер.

## Source sheet требования

- Генерируй или собирай source sheet с видимой сеткой: каждая ячейка ровно соответствует будущему кадру. Для production source запрещены свободные "коллажи" без grid lines и cell coordinates.
- Используй однотонный chroma-key фон, предпочтительно `#ff00ff`, или сразу прозрачный фон.
- Стиль персонажей держи единым: detailed feline arcade pixel art из утверждённого Scorched Paw/Sub-Furro reference sheet. Не смешивать production pass со старым hooded/cyber/cute placeholder стилем Sub-Furro.
- Оставляй safe area внутри каждой ячейки:
  - player frame `96x96`: минимум `8px` сверху/снизу и `6px` по бокам;
  - small mark `32x32`: минимум `3px`;
  - board claim `128x128`: минимум `10px`.
- Ноги, хвост, уши, оружие, магические эффекты и shadow должны целиком помещаться внутри safe area.
- Масштаб и baseline персонажа должны быть одинаковыми во всех 4 кадрах одного strip.
- Не добавляй текст, логотипы, водяные знаки и baked background shadows в runtime sheets.
- Source sheets храни в `assets/sprites/source_sheets/{character_id}/`; они нужны для проверки и повторной нарезки.
- Маленькие `32x32` символы клетки (`mark_cell`, `mark_fractality_trace`) должны быть статичными или почти статичными: один простой знак, без снежинок/искр/цепей/мелкой декоративной крошки вокруг. Анимация допускается только для `mark_cell_pop`, и только как scale/alpha на том же чистом силуэте.

## Генерация по группам

Не генерируй полный персонажный контракт одним огромным файлом. Большие коллажи хуже контролируются, дают разный масштаб, грязные края и ломают нарезку. Production pass делится на отдельные source sheets:

1. `identity_sheet`: portrait, select preview, palette/reference pose.
2. `player_states_sheet`: `idle`, `active_turn`, `thinking`, `place_mark`, `ability_start`, `ability_success`, `win_plain`, `win_fractality`, `lose_plain`, `draw`, `hurt`.
3. `marks_sheet`: `mark_cell` как простой статичный знак, `mark_cell_pop`, `mark_board_claim`, `mark_fractality_trace`.
4. `ability_effect_sheet`: board/cell/line overlay суперспособности, status/effect strip.
5. `finisher_phases_sheet`: `finisher_setup`, `finisher_impact`, `finisher_aftermath` и effect-only layers без жертвы рядом с кастером.
6. `victim_states_sheet`: реакции этого персонажа на чужие Fractality/effects: frozen/slip, pulled/burned, shocked, soul-drained.
7. `draw_sheet`: ничейная реакция персонажа. Для текущего roster contract это
   не idle/lose placeholder: нужен отдельный 4-frame milk-break/lapping strip,
   где персонаж явно пьёт/лакает молоко.

Каждую группу показывай/проверяй отдельно. Если одна группа плохая, перегенерировать только её, не весь набор.

## Fractality/finisher composition

- Не генерируй asset, где кастер и жертва стоят рядом как одна сцена.
- Победитель/кастер получает отдельные `ability_start`, `win_fractality`, `finisher_setup`/effect assets.
- Проигравший получает отдельные `lose_fractality_victim` или `status_*` assets, которые отображаются в его поле/панели.
- Board/effect overlays (`ice floor`, `fire chain`, `soul mist`, `lightning rail`) должны быть самостоятельными слоями без второго полноценного персонажа.
- Для каждого персонажа генерируй victim-state реакции на чужие Fractality/effects: pulled/burned, frozen/slip, shocked, soul-drained. Эти assets принадлежат жертве, а не кастеру. Self-effect victim-state для текущего roster не является блокером: Raithunder не обязан иметь production `status_shocked` для самого себя, Shawmancer не обязан иметь production `status_soul_drained` для самого себя, но такие файлы могут оставаться fallback/future.
- Для preview sheet можно показать effect thumbnail, но не полноценную сцену "кастер рядом с жертвой"; это ломает runtime model игры.

## Definition of Done для персонажа

Персонаж считается production-ready только если закрыты все группы ниже, source sheets сохранены, runtime PNG нарезаны по координатам, refs прописаны в `CharacterData`, и есть запись в `assets/sprites/source_notes.md`.

| Группа | Обязательные assets |
|---|---|
| Identity | `portrait`, menu/select preview, palette/reference source |
| Player panel states | `idle`, `active_turn`, `thinking`, `place_mark`, `ability_start`, `ability_success`, `win_plain`, `win_fractality`, `lose_plain`, `draw`, `hurt` |
| Marks | `mark_cell`, `mark_cell_pop`, `mark_board_claim`, `mark_fractality_trace` |
| Ability visuals | board/cell/line overlay суперспособности, `status_*` при необходимости |
| Finisher phases | `finisher_setup`, `finisher_impact`, `finisher_aftermath`, optional `finisher_victim_loop` |
| Victim states | реакции этого персонажа на Fractality/effects остальных героев |
| Runtime integration | `CharacterData.sprite_refs`, Godot import, game smoke |

Если какая-то группа временно отсутствует, это не production-ready, а MVP fallback. В `ASSET_MAP.md` нужно явно оставить статус `fallback/planned`.

## Нарезка

1. Не crop-ить по bounding box содержимого.
2. Нарезать только фиксированными координатами сетки: `frame_idx * frame_width`.
3. После удаления chroma-key не менять размер кадра.
4. Собрать strip обратно в точный runtime размер из таблицы выше.
5. Центрировать mark/персонажа внутри кадра, а не внутри видимых пикселей после trim.
6. Если imagegen дал грязные края или разный масштаб, использовать его как reference и собрать чистый strip вручную поверх fixed grid.

## Проверка перед коммитом

- Проверить размеры каждого PNG: runtime strip обязан совпадать с контрактом.
- Проверить alpha: прозрачные углы, нет magenta fringe и случайных пикселей вокруг символа.
- Проверить центрирование:
  - small `O/X` не касается границ `32x32`;
  - big board claim строго центрируется в `128x128`;
  - персонаж не обрезан по ногам/ушам и не "прыгает" между кадрами.
- Проверить Godot import: nearest/no filter, no mipmaps.
- Проверить в игре на `960x540`: player panel, mark cell, closed board claim, ability visual.
- Записать source/license note в `assets/sprites/source_notes.md`.

## Godot import

Для pixel art runtime PNG:

- texture filter: nearest;
- mipmaps: off;
- не полагаться на автоматический upscale с blur;
- `.import` файл коммитить вместе с PNG.

## Когда перегенерировать

Перегенерировать source sheet, если:

- персонаж обрезан;
- mark не центрируется без ручного offset;
- в alpha остался chroma-key fringe;
- кадры имеют разный масштаб;
- игровой viewport показывает asset слишком мелким после корректного UI sizing.

Нельзя лечить такие проблемы случайным runtime scaling или ручными offsets в UI: сначала исправить asset sheet.
