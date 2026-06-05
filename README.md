<p align="center">
  <img src="promo/shipping/banner_finisher_1280x720.png" alt="Fractality" width="820">
</p>

<h1 align="center">Fractality</h1>

<p align="center">
  <b>A browser tactics duel where pixel-art cat fighters bend the rules of Ultimate Tic-Tac-Toe.</b><br>
  Every move sends your opponent to a different board — then each fighter breaks one rule per match.
</p>

<p align="center">
  <a href="https://kukuruzo.itch.io/fractality"><img src="https://img.shields.io/badge/▶_Play_in_browser-itch.io-fa5c5c?style=for-the-badge" alt="Play on itch.io"></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Godot-4.6-478cbf?logo=godotengine&logoColor=white" alt="Godot 4.6">
  <img src="https://img.shields.io/badge/platform-HTML5-orange" alt="HTML5">
  <img src="https://img.shields.io/badge/tests-277_passing-success" alt="277 tests">
  <img src="https://img.shields.io/badge/i18n-EN_·_RU-blue" alt="EN / RU">
</p>

---

## ▶ Play

**[kukuruzo.itch.io/fractality](https://kukuruzo.itch.io/fractality)** — runs right in your browser, no install.

<p align="center">
  <img src="promo/shipping/gameplay/finisher.gif" alt="Fractality finisher" width="640">
</p>

## What is it?

Fractality is a short tactics duel built on **Ultimate Tic-Tac-Toe** (tic-tac-toe nested inside tic-tac-toe): the cell you play in decides which of the nine small boards your opponent must play next. So every move is also a threat about where the fight goes.

On top of that sits an arcade **cat-fighter** layer — four fighters, each with one rule-breaking **superpower per match**. Win the meta board and you get a 9-second **Fractality** window to trace your fighter's pattern and trigger a character-specific **finisher**.

## Screenshots

<p align="center">
  <img src="promo/shipping/gameplay/gameplay-menu.png" alt="Versus menu" width="420">
  <img src="promo/shipping/gameplay/gameplay-match-played.png" alt="Match in progress" width="420">
</p>

## The fighters

| Fighter | Element | Superpower (once per match) |
|---|---|---|
| **Scorched Paw** | 🔥 fire | **Spear** — drag your opponent to a board you pick |
| **Sub-Furro** | ❄️ ice | **Freeze** — lock a board for their next turn |
| **Raithunder** | ⚡ lightning | **Lightning Line** — wipe a full horizontal row |
| **Shawmancer** | 💚 soul | **Soul Erase** — delete one enemy symbol |

<p align="center">
  <img src="promo/shipping/spotlight_scorched_paw.jpg" width="200">
  <img src="promo/shipping/spotlight_sub_furro.jpg" width="200">
  <img src="promo/shipping/spotlight_raithunder.jpg" width="200">
  <img src="promo/shipping/spotlight_shawmancer.jpg" width="200">
</p>

## Features

- Ultimate Tic-Tac-Toe with an arcade-fighter twist
- 4 cat fighters, each with a unique once-per-match ability
- Local **PvP** and **VS AI** (4 difficulty levels; time-budgeted minimax — won't freeze your tab)
- **Tournament** gauntlet + character-specific **Fractality** finishers
- Pixel-art presentation, animated marks, ability VFX, draw scene
- **English & Russian**, switchable mid-game

## Tech

- **Engine:** Godot 4.6 (GL Compatibility), GDScript, 960×540 pixel-art, HTML5 target
- **Architecture:** pure `BoardLogic` (no `Node`) holds the rules and is reused by the AI; `GameState` is the signal layer; UI subscribes to signals and never touches game logic
- **Tested:** 277 GUT tests (`test/` mirrors `scripts/`), TDD per feature

### Run from source

```sh
# Open the project in Godot 4.6, or headless:
./Godot.app/Contents/MacOS/Godot --path .
```

### Run tests

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path .
```

### Web export

```sh
./Godot.app/Contents/MacOS/Godot --headless --export-release "Web MVP" export/web/index.html
```

## Roadmap

- **Quest** — single-player campaign (working title *Rescue Princess Catana*)
- More fighters & superpowers — **the roster grows with the community**
- Short-match option + board-progress indicator
- Volume/pause controls, final art/audio pass (current visuals are MVP placeholders)

> 💬 **Which cat fighter should join next, and what superpower should they have?** Open an issue or comment on the [itch page](https://kukuruzo.itch.io/fractality) — the best ideas make it into the game.

## Notes

Some promotional images and placeholder audio are AI-assisted; final assets are being reworked. No franchise names, logos, or characters are used — Fractality's cats, silhouettes, and lore are original.

## License

- **Source code** — [MIT](LICENSE).
- **Art, audio, character designs and the *Fractality* brand** — © 2026 Ivanich-spb, all rights reserved (not covered by MIT).
- The vendored [GUT](addons/gut/) test framework uses its own license.
