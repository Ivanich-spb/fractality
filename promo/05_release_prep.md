# Step 5 — Release Prep

## Когда делать

За 3-5 дней до Public release.

## Build checklist

- HTML5 build запускается в браузере.
- Есть `index.html` entrypoint.
- Проверены desktop browser и mobile/touch basics.
- Нет debug-only текста на экране.
- Есть restart/pause или понятный способ начать новую партию.

## itch.io page checklist

- Page visibility всё ещё Draft/Restricted.
- Cover image загружена.
- 3 screenshots/GIF загружены.
- First screenshot показывает реальный gameplay.
- Description не упоминает Mortal Kombat.
- Tags точные и не избыточные.
- Controls заполнены.
- AI Disclosure заполнен, если используются AI-generated ассеты.
- Download/play file загружен напрямую на itch.io.

## Готовые тексты

### Short post

```text
Fractality is a short browser tactics duel where cat fighters bend Ultimate Tic-Tac-Toe rules with once-per-match abilities.
```

### Technical angle

```text
I built the core as pure GDScript logic (`BoardLogic`) and kept Godot nodes only for state/signals/UI. That made the minimax AI testable with GUT before I had a playable board.
```

### Feedback ask

```text
I’m mainly looking for feedback on rule clarity, match length, and whether the active-board constraint is readable without a tutorial.
```

## Visual materials

Prepare:

- 1 square cover;
- 1 gameplay GIF under 15 seconds;
- 1 screenshot of active board state;
- 1 screenshot/GIF of ability use, if ability exists;
- 1 title/card image for social posts.

## Posting schedule draft

- T-2 days: teaser GIF without link.
- T-1 day: devlog or “release tomorrow” post only on owned channels.
- Release day: itch Public + selected Reddit posts.
- T+1 day: first update/thanks/patch notes.
