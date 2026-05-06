# Step 6 — Release Day

## Перед Public

1. Запустить финальный Web build.
2. Проверить itch.io page на desktop и mobile.
3. Проверить cover, screenshots, tags, description, controls.
4. Убедиться, что нет прямых MK-имён в публичном copy.
5. Перевести страницу в Public.

## Порядок публикаций

Не публиковать всё одновременно. Интервал между постами: 1-3 часа.

1. itch.io Public release.
2. itch.io devlog/release announcement.
3. `r/playmygame` с прямой просьбой о фидбеке.
4. `r/godot` с technical angle.
5. `r/indiegames` или `r/gamedevscreens` с сильным GIF.
6. Bluesky/X короткий GIF-пост.

## r/playmygame draft

```text
Title:
I made a short browser tactics duel: Ultimate Tic-Tac-Toe with cat fighters

Body:
Fractality is a small Godot HTML5 game where you fight over a 9-board Ultimate Tic-Tac-Toe grid. The hook is that each cat fighter can bend one rule once per match.

I’m looking for feedback on:
- whether the active-board rule is readable;
- whether matches feel too long;
- whether the fighter/ability layer makes you want a rematch.

Playable in browser:
[itch link]
```

## r/godot draft

```text
Title:
Built my first playable Godot HTML5 tactics prototype with GUT-tested board logic

Body:
I’m making Fractality, a browser tactics duel based on Ultimate Tic-Tac-Toe.

The useful Godot lesson so far: keeping the board rules in a pure RefCounted `BoardLogic` made it easy to test move validation, win detection, and minimax AI before the UI existed. `GameState` stays as the signal-emitting Node layer for scenes.

I’d appreciate feedback on browser feel and UI readability at 640x360.

[GIF]
[itch link if rules allow]
```

## r/indiegames draft

```text
Title:
Fractality — cat fighters bending Ultimate Tic-Tac-Toe rules in a browser tactics duel

Body:
I released a small Godot HTML5 prototype where each match is a tactical duel across 9 tic-tac-toe boards. The fighter layer adds once-per-match abilities on top of the board-control rules.

[GIF]
[itch link]
```

## Комментарии

Первые 4-6 часов:

- отвечать быстро;
- благодарить за конкретный фидбек;
- не спорить с игроками о том, что “они неправильно поняли”;
- записывать повторяющиеся проблемы;
- если есть критичный баг, признать и выпустить patch.

## Не делать

- Не постить один и тот же GIF с одним текстом в 10 сабреддитов.
- Не просить друзей апвоутить.
- Не спорить с модераторами.
- Не перепубликовывать страницу itch.io ради нового Most Recent.
