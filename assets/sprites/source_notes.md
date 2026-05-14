# Sprite Source Notes

## Phase 6E animated player panels and marks — 2026-05-14

Status: MVP runtime placeholders for internal testing and restricted itch.io drafts.

Source workflow:
- Tool: built-in `imagegen` reference generation, then deterministic local pixel-strip assembly.
- Reference output kept outside repo: `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0d52a5b524ec2fc5016a05a7fa63b88191a9af00af5efb4184.png`.
- Runtime strips were assembled locally as original pixel art with fixed frame sizes for Godot UI.

Reference prompt summary:
- Original feline arcade board-fighting game reference sheet.
- Ember-orange cat fighter with hook/flame vibe and frost-blue cat fighter with ice/mask vibe.
- Include ember `X` and frost `O` mark ideas.
- Avoid direct copies, logos, text, known fighter costumes, catchphrases, and copyrighted soundtrack/brand references.

Generated runtime assets:
- `assets/sprites/characters/scorpion/idle.png`
- `assets/sprites/characters/scorpion/active_turn.png`
- `assets/sprites/characters/scorpion/ability_start.png`
- `assets/sprites/characters/scorpion/win_plain.png`
- `assets/sprites/characters/scorpion/lose_plain.png`
- `assets/sprites/characters/sub_zero/idle.png`
- `assets/sprites/characters/sub_zero/active_turn.png`
- `assets/sprites/characters/sub_zero/ability_start.png`
- `assets/sprites/characters/sub_zero/win_plain.png`
- `assets/sprites/characters/sub_zero/lose_plain.png`
- `assets/sprites/marks/scorpion/mark_cell.png`
- `assets/sprites/marks/scorpion/mark_board_claim.png`
- `assets/sprites/marks/sub_zero/mark_cell.png`
- `assets/sprites/marks/sub_zero/mark_board_claim.png`

Public-use note:
- These are placeholder-quality original assets suitable for MVP testing.
- Before public release, review against the final visual identity pass and replace any asset that feels too close to a known fighting-game silhouette.
