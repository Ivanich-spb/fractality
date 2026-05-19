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
- `assets/sprites/characters/raiden/idle.png`
- `assets/sprites/characters/raiden/active_turn.png`
- `assets/sprites/characters/raiden/ability_start.png`
- `assets/sprites/characters/raiden/win_plain.png`
- `assets/sprites/characters/raiden/lose_plain.png`
- `assets/sprites/characters/shang_tsung/idle.png`
- `assets/sprites/characters/shang_tsung/active_turn.png`
- `assets/sprites/characters/shang_tsung/ability_start.png`
- `assets/sprites/characters/shang_tsung/win_plain.png`
- `assets/sprites/characters/shang_tsung/lose_plain.png`
- `assets/sprites/marks/raiden/mark_cell.png`
- `assets/sprites/marks/raiden/mark_board_claim.png`
- `assets/sprites/marks/shang_tsung/mark_cell.png`
- `assets/sprites/marks/shang_tsung/mark_board_claim.png`

2026-05-17 roster extension note:
- `raiden` / `shang_tsung` strips were assembled as deterministic local pixel placeholders without a new imagegen pass.
- Visual intent: cyan lightning X cat (`Raithunder`) and green/purple soul O cat (`Shawmancer`).
- These are implementation placeholders for character select and ability flow, not final production art.

Public-use note:
- These are placeholder-quality original assets suitable for MVP testing.
- Before public release, review against the final visual identity pass and replace any asset that feels too close to a known fighting-game silhouette.

## Sub-Furro Cute Frost Ninja production template — 2026-05-17

Status: first production-direction runtime pass for one character. This replaces
Sub-Furro's old MVP player/mark placeholders while keeping the old files in the
tree for comparison and rollback.

Source workflow:
- Tool: built-in `imagegen` concept/reference generation.
- User-approved direction: `Cute Frost Ninja`.
- User-approved marks: small `O` based on the third variant from the mark sheet;
  board-claim `O` based on the fourth large variant; Fractality trace uses the
  same visual language as the small `O`.
- Runtime PNG strips were sliced locally from chroma-key source sheets, with
  magenta background removed and frames normalized to current Godot dimensions.

Source sheets copied into repo:
- `assets/sprites/source_sheets/sub_zero/sub_furro_player_states_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_marks_frozen_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_layered_finisher_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_identity_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_player_states_grid_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_marks_grid_source.png`

Generated runtime assets:
- `assets/sprites/portraits/sub_furro_portrait_v2.png`
- `assets/sprites/characters/sub_zero/select_preview_v2.png`
- `assets/sprites/characters/sub_zero/freeze_icon_v2.png`
- `assets/sprites/characters/sub_zero/idle_v2.png`
- `assets/sprites/characters/sub_zero/active_turn_v2.png`
- `assets/sprites/characters/sub_zero/thinking_v2.png`
- `assets/sprites/characters/sub_zero/ability_start_v2.png`
- `assets/sprites/characters/sub_zero/ability_success_v2.png`
- `assets/sprites/characters/sub_zero/win_plain_v2.png`
- `assets/sprites/characters/sub_zero/lose_plain_v2.png`
- `assets/sprites/characters/sub_zero/draw_v2.png`
- `assets/sprites/marks/sub_zero/mark_cell_v2.png`
- `assets/sprites/marks/sub_zero/mark_cell_pop_v2.png`
- `assets/sprites/marks/sub_zero/mark_board_claim_v2.png`
- `assets/sprites/marks/sub_zero/mark_fractality_trace_v2.png`
- `assets/sprites/effects/sub_zero_frozen_board_v2.png`
- `assets/sprites/finishers/sub_zero/caster_v2.png`
- `assets/sprites/finishers/sub_zero/ice_floor_v2.png`
- `assets/sprites/finishers/sub_zero/victim_slip_placeholder_v2.png`
- `assets/sprites/finishers/sub_zero/aftermath_strip_v2.png`
- `assets/sprites/finishers/sub_zero/setup_v2.png`
- `assets/sprites/finishers/sub_zero/impact_v2.png`
- `assets/sprites/finishers/sub_zero/aftermath_v2.png`

Corrective grid-sliced runtime assets:
- `assets/sprites/characters/sub_zero/idle_v3.png`
- `assets/sprites/characters/sub_zero/active_turn_v3.png`
- `assets/sprites/characters/sub_zero/thinking_v3.png`
- `assets/sprites/characters/sub_zero/ability_start_v3.png`
- `assets/sprites/characters/sub_zero/ability_success_v3.png`
- `assets/sprites/characters/sub_zero/win_plain_v3.png`
- `assets/sprites/characters/sub_zero/lose_plain_v3.png`
- `assets/sprites/characters/sub_zero/draw_v3.png`
- `assets/sprites/marks/sub_zero/mark_cell_v3.png`
- `assets/sprites/marks/sub_zero/mark_cell_pop_v3.png`
- `assets/sprites/marks/sub_zero/mark_board_claim_v3.png`
- `assets/sprites/marks/sub_zero/mark_fractality_trace_v3.png`
- `assets/sprites/effects/sub_zero_frozen_board_v3.png`

Correction note:
- The v3 pass uses explicit source grids and fixed cell slicing to avoid cut
  feet and off-center marks. The approved small `O` is reused as the base for
  `mark_cell`, `mark_cell_pop`, and `mark_fractality_trace`; the approved large
  `O` is centered into the board-claim strip. Old v2 files remain in the tree
  for comparison and rollback.

Reference prompt summary:
- Original cute ice ninja cat fighter, round expressive face, frost scarf/mask,
  icy cyan/navy/white palette, faction `O`, ability `Freeze`.
- No direct Mortal Kombat references, no copied costume silhouettes, no logos,
  no text in runtime sheets, no gore, no watermark.

Public-use note:
- This is the first approved visual template for one fighter. Use it as the
  production direction for the remaining roster, but keep per-character
  abilities, shapes, and silhouettes distinct.

## Meta-board frame and freeze overlay hookup — 2026-05-18

Status: runtime UI asset pass for the central game field.

Source workflow:
- `assets/sprites/ui/meta_board_frame.png` was generated with the built-in
  `imagegen` skill as a standalone square board-frame concept after selecting
  the obsidian/cat-paw direction from preview sheets.
- Prompt summary: premium pixel-art arcade-fighter meta-board frame, dark cracked
  obsidian/gunmetal, glowing cat paw medallions, central cat mask crest, ember
  claw scratches, integrated 3x3 meta-grid, no text/logos/characters.
- The asset includes the 3x3 meta-field rails as a visual backdrop; the existing
  Godot `Cell`/`Board` grid remains authoritative for clicks and inner cells.
- Runtime field art is split into exact `480x480` layers:
  `meta_board_backdrop.png` sits below the clickable `MetaBoard`, while
  `meta_board_overlay.png` sits above it with transparent `130x130` windows for
  the 9 small boards, `8px` separators, and `37px` outer margin. The playable
  geometry remains `406x406`; the larger outer margin keeps cat/paw decoration
  visible instead of hiding it under code-driven boards.
- Existing `assets/sprites/effects/sub_zero_frozen_board_v3.png` is now used by
  `Board` as a full-cover animated freeze overlay.

Runtime assets:
- `assets/sprites/ui/meta_board_frame.png` source/reference
- `assets/sprites/ui/meta_board_backdrop.png`
- `assets/sprites/ui/meta_board_overlay.png`
- `assets/sprites/effects/sub_zero_frozen_board_v3.png`

Public-use note:
- `meta_board_frame.png` is original generated UI art for the project. It uses
  broad arcade-fighter/feline arena motifs and intentionally avoids protected
  logos, dragons, text, fonts, or exact third-party symbols.
- The freeze overlay remains part of the approved Sub-Furro Cute Frost Ninja
  direction and should be replaced only through the fixed-grid workflow in
  `assets/sprites/SPRITE_PIPELINE.md`.

## Scorched Paw win_fractality strip — 2026-05-19

Status: approved runtime strip for the Scorched Paw Fractality caster state.

Source workflow:
- Tool: built-in `imagegen`, selected by user from the Scorched Paw
  Fractality caster exploration.
- Source sheet copied from `/Users/ivanich/Downloads/сае.png` to
  `assets/sprites/source_sheets/scorpion/scorched_paw_win_fractality_source.png`.
- Runtime strip assembled as `assets/sprites/characters/scorpion/win_fractality.png`
  with fixed four-frame output `384x96`, magenta/guide background removed, and
  common union crop/scale so the frames keep one baseline.

Reference prompt summary:
- Original chunky/cute feline arcade fighter, orange tabby fire dojo cat,
  flaming yarn-chain emerging from the casting paw, flaming paw-hook at the
  true end of the chain.
- Avoid direct Mortal Kombat references, copied costumes, logos, text,
  watermarks, gore, and metal hook/blade shapes.

Public-use note:
- This strip is an MVP runtime asset. If it is regenerated, keep the same
  four-frame contract and do not crop per-frame bounding boxes.

## Scorched Paw production asset pass — 2026-05-19

Status: first approved runtime batch for Scorched Paw in the chunky/cute
arcade-cat direction.

Runtime assets:
- `assets/sprites/characters/scorpion/idle.png`
- `assets/sprites/characters/scorpion/active_turn.png`
- `assets/sprites/characters/scorpion/ability_start.png`
- `assets/sprites/characters/scorpion/win_fractality.png`
- `assets/sprites/marks/scorpion/mark_cell.png`
- `assets/sprites/marks/scorpion/mark_cell_pop.png`
- `assets/sprites/marks/scorpion/mark_board_claim.png`
- `assets/sprites/marks/scorpion/mark_fractality_trace.png`
- `assets/sprites/effects/scorpion_spear_target_board.png`
- `assets/sprites/effects/scorpion_spear_after_trace.png`
- `assets/sprites/finishers/scorpion/setup.png`
- `assets/sprites/finishers/scorpion/impact.png`
- `assets/sprites/finishers/scorpion/aftermath.png`
- `assets/sprites/finishers/scorpion/setup_strip.png`
- `assets/sprites/finishers/scorpion/impact_strip.png`
- `assets/sprites/finishers/scorpion/aftermath_strip.png`

Source sheets:
- `assets/sprites/source_sheets/scorpion/scorched_paw_idle_source.png`
- `assets/sprites/source_sheets/scorpion/scorched_paw_active_turn_source.png`
- `assets/sprites/source_sheets/scorpion/scorched_paw_ability_start_source.png`
- `assets/sprites/source_sheets/scorpion/scorched_paw_mark_cell_source.png`
- `assets/sprites/source_sheets/scorpion/scorched_paw_mark_board_claim_source.png`
- `assets/sprites/source_sheets/scorpion/scorched_paw_spear_effects_source.png`
- `assets/sprites/source_sheets/scorpion/scorched_paw_finisher_effects_source.png`

Production notes:
- Player strips were assembled to `384x96`; marks to `128x32` and `512x128`;
  board/finisher effects to four-frame `512x128` strips.
- Static `finisher_setup/impact/aftermath` images are derived from the same
  effect source sheet because the current `FinisherScene` stage uses one
  texture; the strips are kept for the future animated finisher pass.
- The approved Spear field visual is a rounded-square ember yarn-chain reticle
  with no paw icons, no center emblem, and no metal hook/blade language.

Public-use note:
- Assets are original generated MVP runtime art for Scorched Paw. They preserve
  ability/color/vibe homage only and avoid copied fighter costumes, slogans,
  logos, gore, or exact third-party silhouettes.

## Sub-Furro burned victim state — 2026-05-19

Status: first victim-state strip for receiving Scorched Paw's Hook Yarn Inferno.

Runtime asset:
- `assets/sprites/characters/sub_zero/status_burned.png`

Source sheet:
- `assets/sprites/source_sheets/sub_zero/sub_furro_status_burned_source.png`

Production notes:
- This is a victim reaction in Sub-Furro's own panel, not a two-character
  interaction scene. The caster is not shown.
- Runtime code now falls back from finisher-specific victim states to
  `lose_plain` when a target character does not yet have a matching status
  asset.

## Startup splash branding — 2026-05-16

Status: MVP runtime branding placeholders for internal testing and restricted itch.io drafts.

Source workflow:
- Tool: built-in `imagegen`.
- Source outputs kept outside repo:
  - `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_016f0c5a7884c8ea016a0795d4e80c8191a32812cc3d367de3.png`
  - `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_016f0c5a7884c8ea016a079622331c81919fc054532dca24bf.png`

Reference prompt summary:
- Original circular feline arcade-fighter emblem with a cat silhouette in a ring.
- Original `FRACTALITY` wordmark with 1990s arcade-fighter energy.
- Avoid direct copies of the Mortal Kombat dragon, official logos, type treatment, known silhouettes, and watermarks.

Runtime assets:
- `assets/sprites/branding/fractality_cat_emblem.png`
- `assets/sprites/branding/fractality_wordmark.png`

Public-use note:
- These are MVP branding placeholders. Before public release, run a tighter logo pass and review similarity risk against known fighting-game marks.
