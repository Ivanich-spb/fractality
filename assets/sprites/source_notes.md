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

## Scorched Paw missing states and victim coverage — 2026-05-19

Status: fills the missing Scorched Paw production-readiness graphics groups:
player states, victim states, and finisher victim loop placeholder.

Runtime assets:
- `assets/sprites/characters/scorpion/thinking.png`
- `assets/sprites/characters/scorpion/place_mark.png`
- `assets/sprites/characters/scorpion/ability_success.png`
- `assets/sprites/characters/scorpion/draw.png`
- `assets/sprites/characters/scorpion/hurt.png`
- `assets/sprites/characters/scorpion/recovery.png`
- `assets/sprites/characters/scorpion/lose_fractality_victim.png`
- `assets/sprites/characters/scorpion/status_frozen.png`
- `assets/sprites/characters/scorpion/status_burned.png`
- `assets/sprites/characters/scorpion/status_pulled.png`
- `assets/sprites/characters/scorpion/status_shocked.png`
- `assets/sprites/characters/scorpion/status_soul_drained.png`
- `assets/sprites/finishers/scorpion/victim_loop.png`

Source sheets:
- `assets/sprites/source_sheets/scorpion/scorched_paw_missing_player_states_grid_source.png`
- `assets/sprites/source_sheets/scorpion/scorched_paw_victim_states_grid_source.png`

Source workflow:
- Tool: built-in `imagegen`.
- Source outputs kept outside repo:
  - `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0314ba080f57243d016a0c726fc98081918acbd73a735592f7.png`
  - `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0314ba080f57243d016a0c7307805081919c119e00b65b3696.png`

Production notes:
- Generated as grouped fixed-grid source sheets rather than one large mixed
  collage: one sheet for player states, one sheet for victim states.
- Runtime strips are `384x96` (`4×96x96`) and were sliced by grid coordinates.
- Victim states belong to Scorched Paw's own panel: frozen/slip, burned,
  pulled, shocked, and soul-drained. No caster/opponent is embedded in the
  victim-state frames.
- `victim_loop.png` currently mirrors the approved Scorched Paw impact strip as
  a finisher loop placeholder until the finisher scene consumes animated phase
  strips directly.

Public-use note:
- Assets are MVP production-fill candidates. Recheck in-game scale/readability
  before public release, especially draw/hurt/victim states.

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

## Sub-Furro v5 production pass — 2026-05-20

Status: replaces the rejected Sub-Furro v4 attempt and the old Cute Frost Ninja /
hooded-cyber placeholders with the approved Scorched Paw/Sub-Furro arcade cat
style.

Source workflow:
- Tool: built-in `imagegen`.
- Main style reference: `/Users/ivanich/Downloads/2с.png`.
- Generated as grouped fixed-grid source sheets, not one huge collage.
- Runtime files were sliced by grid coordinates only; no bbox crop.
- Cleanup removed only magenta/chroma-key background and grid separators.
  Neutral gray-blue fur pixels are preserved.

Generated source outputs kept outside repo:
- `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0314ba080f57243d016a0cd552d708819186e0af7e2a210ffb.png`
- `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0314ba080f57243d016a0cd59a72008191a48c80898e4fc77a.png`
- `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0314ba080f57243d016a0cd621498081918f8e6d8f29f54b01.png`
- `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0314ba080f57243d016a0cd66e6bd48191960dadbb31b58c35.png`
- `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0314ba080f57243d016a0cd6bcbee48191af3d1f077b33f57e.png`
- `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0314ba080f57243d016a0cd70c2a6c819188abf8ffc2359602.png`

Repo source sheets:
- `assets/sprites/source_sheets/sub_zero/sub_furro_identity_grid_v5_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_player_grid_v5_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_marks_grid_v5_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_ability_grid_v5_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_finisher_grid_v5_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_victim_grid_v5_source.png`

Runtime groups:
- Identity: `assets/sprites/portraits/sub_furro_portrait_v5.png`,
  `assets/sprites/characters/sub_zero/select_preview_v5.png`,
  `assets/sprites/characters/sub_zero/freeze_icon_v5.png`.
- Player states: `idle_v5`, `active_turn_v5`, `thinking_v5`,
  `place_mark_v5`, `ability_start_v5`, `ability_success_v5`,
  `win_plain_v5`, `win_fractality_v5`, `lose_plain_v5`, `draw_v5`,
  `hurt_v5`, `recovery_v5`.
- Victim/status states: `lose_fractality_victim_v5`, `status_frozen_v5`,
  `status_burned_v5`, `status_pulled_v5`, `status_shocked_v5`,
  `status_soul_drained_v5`.
- Marks/effects: `assets/sprites/marks/sub_zero/*_v5.png` and
  `assets/sprites/effects/sub_zero_frozen_board_v5.png`.
- Finisher phases: `assets/sprites/finishers/sub_zero/setup_v5.png`,
  `impact_v5.png`, `aftermath_v5.png`, `victim_slip_placeholder_v5.png`.

Production notes:
- Basic `mark_cell_v5` is intentionally a simple static O without snowflakes or
  fine detail. Detailed frost lives in pop/claim/freeze/finisher assets.
- Finisher source frames show Sub-Furro casting/ice effects only. Victim
  reactions are separate assets in each target character's own panel.
- Rejected untracked `*_v4.png` files from the previous style attempt must not
  be used as production refs.

Public-use note:
- MVP production candidate. Before public release, verify in-game scale,
  readability on `640×360`, and similarity risk against protected fighter
  costumes/poses.

## Raithunder v1 Thunder Monk runtime batch — 2026-05-20

Status: first runtime batch for Raithunder in the approved Thunder Monk
direction. This replaces the low-detail placeholder strips in runtime refs, but
victim/draw states still need a later dedicated art review.

Source workflow:
- Tool: built-in `imagegen`.
- Selected by user from the lower Thunder Monk concept variant.
- Direction: yellow-gray striped thunder monk cat, triangular Chinese conical
  hat, glowing white/blue eyes, cyan/yellow lightning paws, no sci-fi armor.
- Fractality/caster rule: no opponent or victim in the caster/effect sheet.
  Raithunder channels lightning upward; struck-victim states are separate
  assets owned by each receiving character.

Repo source sheets:
- `assets/sprites/source_sheets/raiden/raithunder_selected_direction_v1_source.png`
- `assets/sprites/source_sheets/raiden/raithunder_runtime_grid_v1_source.png`
- `assets/sprites/source_sheets/raiden/raithunder_marks_effects_grid_v1_source.png`

Runtime groups:
- Identity: `assets/sprites/portraits/raithunder_portrait_v1.png`,
  `assets/sprites/characters/raiden/select_preview_v1.png`.
- Player states: `assets/sprites/characters/raiden/*_v1.png`.
- Marks/effects: `assets/sprites/marks/raiden/*_v1.png`,
  `assets/sprites/effects/raiden_lightning_line_v1.png`.
- Finisher phases: `assets/sprites/finishers/raiden/setup_v1.png`,
  `impact_v1.png`, `aftermath_v1.png`.

Production notes:
- Basic `mark_cell_v1` and `mark_fractality_trace_v1` are intentionally simple
  static lightning X signs without extra particles.
- `mark_board_claim_v1` uses the approved large lightning X without a paw icon.
- `lose_fractality_victim_v1` and `status_*_v1` are functional first-pass
  strips assembled from the selected Raithunder pose and must be replaced by
  dedicated victim-state art before public release.

## Shawmancer v1 Emerald Soul Sorcerer runtime batch — 2026-05-20

Status: first production-oriented runtime batch for Shawmancer, replacing the
old MVP fallback strips with an Emerald Soul Sorcerer direction.

Source workflow:
- Tool: built-in `imagegen`.
- Main style reference: `/Users/ivanich/Downloads/2с.png`.
- Selected direction: dark feline soul sorcerer, green scarf/robe, glowing green
  eyes, emerald/violet soul wisps, no second character in caster/effect assets.
- Small `mark_cell_v1` and `mark_fractality_trace_v1` are deterministic simple
  static O signs without small particles.
- `mark_board_claim_v1`, `shang_tsung_soul_erase_v1`, and finisher effect
  assets were cleaned locally to avoid source-grid fragments in runtime.

Generated source output kept outside repo:
- `/Users/ivanich/.codex/generated_images/019dfa93-cd0d-7181-958f-7b600f3d56f5/ig_0c107ef407fd7a65016a0da05cde088191a72baa4a84f00e97.png`

Repo source sheets:
- `assets/sprites/source_sheets/shang_tsung/shawmancer_direction_variants_v1_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_identity_grid_v1_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_player_grid_v1_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_marks_grid_v1_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_ability_grid_v1_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_finisher_grid_v1_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_victim_grid_v1_source.png`

Runtime groups:
- Identity: `assets/sprites/portraits/shawmancer_portrait_v1.png`.
- Player states: `assets/sprites/characters/shang_tsung/*_v1.png`.
- Marks/effects: `assets/sprites/marks/shang_tsung/*_v1.png` and
  `assets/sprites/effects/shang_tsung_soul_erase_v1.png`.
- Finisher phases: `assets/sprites/finishers/shang_tsung/setup_v1.png`,
  `impact_v1.png`, `aftermath_v1.png`, `victim_loop_v1.png`.

Production notes:
- Fractality/effect composition follows the separated runtime model: Shawmancer
  casts soul magic from his own side; victim reactions remain separate assets in
  each target character's own panel/field.

## Shawmancer v2 Nine-Lives Mystic selection update — 2026-05-20

- Tooling: selected from the existing built-in `imagegen` direction sheet, then
  locally cleaned and reassembled into fixed runtime grids.
- Main style reference: `/Users/ivanich/Downloads/2с.png`.
- Selected direction: the middle/Nine-Lives Mystic row from
  `shawmancer_direction_variants_v1_source.png`, with purple scarf/robe and
  emerald soul effects.
- User correction applied: `mark_board_claim_v2` removes the paw icon and
  removes the square/background plate; it is a transparent large emerald/violet
  `O` only.
- Small `mark_cell_v2` and `mark_fractality_trace_v2` remain deterministic,
  simple/static `O` signs without small particles.
- Panel-state correction: initial `v2` panel strips accidentally used a
  preview-collage crop, which pulled adjacent tail/effect fragments into frame
  0 and shrank the character. Runtime `*_v2` panel strips were rebuilt with
  connected-component cleanup so only the main cat silhouette stays in panel
  states; caster effects stay in dedicated ability/finisher assets.
- Menu preview correction: `assets/sprites/characters/shang_tsung/menu_preview_v2.png`
  is a safe-area rebuild of `select_preview_v2`, padded inside each `96x96`
  frame so the selector does not crop the right side of the character.
- Fractality winner correction: `assets/sprites/characters/shang_tsung/win_fractality_v3.png`
  rebuilds the caster strip from the full-body `win_plain_v2` pose plus the
  green soul-wisp layer from the rejected cropped `win_fractality_v2`, keeping
  all four `96x96` frames transparent and inside safe area.

Repo source sheets:
- `assets/sprites/source_sheets/shang_tsung/shawmancer_identity_grid_v2_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_player_grid_v2_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_marks_grid_v2_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_ability_grid_v2_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_finisher_grid_v2_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_victim_grid_v2_source.png`

Runtime groups:
- Identity: `assets/sprites/portraits/shawmancer_portrait_v2.png`.
- Player states: `assets/sprites/characters/shang_tsung/*_v2.png`; menu-only
  selector strip: `assets/sprites/characters/shang_tsung/menu_preview_v2.png`;
  corrected Fractality caster strip:
  `assets/sprites/characters/shang_tsung/win_fractality_v3.png`.
- Marks/effects: `assets/sprites/marks/shang_tsung/*_v2.png` and
  `assets/sprites/effects/shang_tsung_soul_erase_v2.png`.
- Finisher phases: `assets/sprites/finishers/shang_tsung/setup_v2.png`,
  `impact_v2.png`, `aftermath_v2.png`, `victim_loop_v2.png`.
- `status_*_v1` victim states are functional first-pass strips assembled from
  the selected Shawmancer pose and need dedicated art review before public
  release.

## Milk-break draw strips for 4 fighters — 2026-05-21

Status: dedicated draw/milk-break runtime strips for all current fighters.
These replace the earlier incorrect use of idle/lose/plain draw placeholders.

Source workflow:
- Tool: built-in `imagegen`.
- Output style: detailed feline arcade pixel art on a flat `#ff00ff`
  chroma-key background.
- Contract: each fighter has a 4-frame `384x96` runtime strip with visible
  milk bowl and lapping/swallowing/pause phases. A draw asset is not considered
  ready if it is an idle, lose, or static duplicated-frame placeholder.

Repo source sheets:
- `assets/sprites/source_sheets/scorpion/scorched_paw_draw_milk_anim_v1_source.png`
- `assets/sprites/source_sheets/sub_zero/sub_furro_draw_milk_anim_v1_source.png`
- `assets/sprites/source_sheets/raiden/raithunder_draw_milk_anim_v1_source.png`
- `assets/sprites/source_sheets/shang_tsung/shawmancer_draw_milk_anim_v1_source.png`

Runtime strips:
- `assets/sprites/characters/scorpion/draw_milk_anim_v1.png`
- `assets/sprites/characters/sub_zero/draw_milk_anim_v1.png`
- `assets/sprites/characters/raiden/draw_milk_anim_v1.png`
- `assets/sprites/characters/shang_tsung/draw_milk_anim_v1.png`

## Sub-Furro victim/status corrective slice — 2026-05-23

Status: corrective runtime slice for Sub-Furro victim-state strips.

Issue:
- `status_frozen_v5`, `status_burned_v5`, `status_pulled_v5`,
  `status_shocked_v5`, `status_soul_drained_v5`, and
  `lose_fractality_victim_v5` had been exported as the same duplicated
  standing strip. This made Sub-Furro look idle when receiving Raithunder's
  Fractality and masked the same problem for other incoming effects.

Source workflow:
- Source sheet:
  `assets/sprites/source_sheets/sub_zero/sub_furro_victim_grid_v5_source.png`.
- Runtime strips were re-sliced by fixed grid coordinates, with chroma-key
  and source-grid lines removed. Each strip remains `384x96` (`4x96x96`).
- Frame sequence uses the two approved source-row variants repeated as
  `A/B/A/B`, so the victim state reads as an animated reaction rather than a
  static placeholder.

Runtime strips:
- `assets/sprites/characters/sub_zero/lose_fractality_victim_v5.png`
- `assets/sprites/characters/sub_zero/status_frozen_v5.png`
- `assets/sprites/characters/sub_zero/status_burned_v5.png`
- `assets/sprites/characters/sub_zero/status_pulled_v5.png`
- `assets/sprites/characters/sub_zero/status_shocked_v5.png`
- `assets/sprites/characters/sub_zero/status_soul_drained_v5.png`

Regression check:
- `test_fractality_victim_status_assets_are_not_duplicate_placeholders`
  verifies that each fighter's victim/status set is not one duplicated PNG
  stored under different keys.

## Final-scene victim corrective pass — 2026-05-23

Status: targeted final-scene cleanup for current non-self Fractality victim
matrix. This pass does not change gameplay, audio, ability rules, or character
selection.

Scope:
- Scorched Paw: replaced old blocky `win_plain`, `lose_plain`, and duplicated
  `win_fractality` runtime strips with corrected 4-frame strips derived from
  existing approved Scorched Paw poses and procedural fire/sad-wash overlays.
- Raithunder: corrected non-self incoming victim states for Freeze, Spear/Pull,
  Burn, and Soul Drain. `status_shocked` remains a self-effect/future fallback,
  not a blocker for the current roster.
- Shawmancer: corrected non-self incoming victim states for Freeze, Spear/Pull,
  Burn, and Lightning. `status_soul_drained` remains a self-effect/future
  fallback, not a blocker for the current roster.

Source workflow:
- No new one-piece imagegen collage was used for runtime assets in this pass.
  Corrective strips were rebuilt deterministically from already approved
  character strips, using fixed `96x96` frames, no bbox crop, and procedural
  overlay layers for ice, chain pull, smoke/burn, lightning, and soul drain.
- Runtime strips remain `384x96` (`4x96x96`) and preserve transparent alpha.
- Source/contact sheets are saved for audit:
  - `assets/sprites/source_sheets/scorpion/scorched_paw_final_states_corrective_source.png`
  - `assets/sprites/source_sheets/raiden/raithunder_victim_corrective_grid_v2_source.png`
  - `assets/sprites/source_sheets/shang_tsung/shawmancer_victim_corrective_grid_v3_source.png`

Runtime strips:
- `assets/sprites/characters/scorpion/win_plain.png`
- `assets/sprites/characters/scorpion/win_fractality.png`
- `assets/sprites/characters/scorpion/lose_plain.png`
- `assets/sprites/characters/raiden/status_frozen_v1.png`
- `assets/sprites/characters/raiden/status_pulled_v1.png`
- `assets/sprites/characters/raiden/status_burned_v1.png`
- `assets/sprites/characters/raiden/status_soul_drained_v1.png`
- `assets/sprites/characters/shang_tsung/status_frozen_v2.png`
- `assets/sprites/characters/shang_tsung/status_pulled_v2.png`
- `assets/sprites/characters/shang_tsung/status_burned_v2.png`
- `assets/sprites/characters/shang_tsung/status_shocked_v2.png`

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
