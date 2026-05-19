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

- Генерируй или собирай source sheet с видимой сеткой: каждая ячейка ровно соответствует будущему кадру.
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

## Fractality/finisher composition

- Не генерируй asset, где кастер и жертва стоят рядом как одна сцена.
- Победитель/кастер получает отдельные `ability_start`, `win_fractality`, `finisher_setup`/effect assets.
- Проигравший получает отдельные `lose_fractality_victim` или `status_*` assets, которые отображаются в его поле/панели.
- Board/effect overlays (`ice floor`, `fire chain`, `soul mist`, `lightning rail`) должны быть самостоятельными слоями без второго полноценного персонажа.
- Для каждого персонажа генерируй victim-state реакции на чужие Fractality/effects: pulled/burned, frozen/slip, shocked, soul-drained. Эти assets принадлежат жертве, а не кастеру.
- Для preview sheet можно показать effect thumbnail, но не полноценную сцену "кастер рядом с жертвой"; это ломает runtime model игры.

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
