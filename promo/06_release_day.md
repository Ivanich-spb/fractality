# Step 6 — Release Day

## Перед Public

- [x] Запустить финальный Web build (залит через butler на `kukuruzo/fractality:web`).
- [x] Проверить itch.io page на desktop и mobile.
- [x] Проверить cover, screenshots, tags, description, controls.
- [x] Убедиться, что нет прямых MK-имён в публичном copy.
- [x] Перевести страницу в Public — **сделано, игра опубликована.**

## Порядок публикаций

Не публиковать всё одновременно. Интервал между постами: 1-3 часа.
Игра уже Public — начинаем с devlog и постим волнами:

1. itch.io devlog/release announcement (см. dev_blog_release.md).
2. `r/playmygame` с прямой просьбой о фидбеке.
3. `r/godot` с technical angle.
4. `r/indiegames` или `r/gamedevscreens` с сильным GIF (finisher.gif).
5. Bluesky/X короткий GIF-пост.
6. На следующий день — RU: DTF + GameDev.ru.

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
https://kukuruzo.itch.io/fractality

[прикрепить gameplay.gif]
```

## r/godot draft

```text
Title:
Shipped my Godot HTML5 tactics duel — GUT-tested board logic, browser-playable

Body:
I just released Fractality, a browser tactics duel based on Ultimate Tic-Tac-Toe.

The useful Godot lesson: keeping the board rules in a pure RefCounted `BoardLogic` made it easy to test move validation, win detection, and minimax AI before the UI existed (the suite is at 277 GUT tests). `GameState` stays as the signal-emitting Node layer for scenes.

I’d appreciate feedback on browser feel and UI readability at small viewports.

[прикрепить gameplay.gif]
Playable: https://kukuruzo.itch.io/fractality  (если ссылки разрешены сабом)
```

## r/indiegames draft

```text
Title:
Fractality — cat fighters bending Ultimate Tic-Tac-Toe rules in a browser tactics duel

Body:
I released a small Godot HTML5 game where each match is a tactical duel across 9 tic-tac-toe boards. Four cat fighters add once-per-match abilities on top of the board-control rules — and a Fractality finisher after a win.

[прикрепить finisher.gif]
https://kukuruzo.itch.io/fractality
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
