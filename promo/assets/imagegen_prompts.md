# Imagegen Prompts

Use the built-in `imagegen` skill for bitmap concepts, cover candidates, portraits, mockups and pixel-art references. Do not commit generated assets until `source_notes.md` has a row for the asset.

## Avatar Concept

```text
Use case: logo-brand
Asset type: profile avatar for itch.io and Reddit
Primary request: a compact emblem of an original cat fighter for a browser tactics game called Fractality
Subject: stylized feline head with arcade-fighter attitude, angular ears, simple mask-like face markings, small fractal tic-tac-toe grid motif behind or below the head
Style/medium: clean high-contrast game avatar, vector-friendly, readable at small size, no text
Composition/framing: centered square icon, generous padding, strong silhouette
Color palette: dark charcoal background, icy cyan accents, small warm amber contrast
Constraints: original character, no franchise logos, no direct costume copy, no text, no watermark
Avoid: Mortal Kombat references, exact ninja silhouettes, blood, gore, photoreal fur
```

## Cover Image

```text
Use case: ads-marketing
Asset type: itch.io cover candidate
Primary request: key art for Fractality, a browser tactics duel with cat fighters and a fractal Ultimate Tic-Tac-Toe board
Scene/backdrop: stylized arcade arena with a glowing 3x3 meta-board as the battleground
Subject: two original cat fighters facing off across the board, one cool-toned and one warm-toned, both clearly feline and not human
Style/medium: polished pixel-art inspired illustration, readable thumbnail, energetic but not crowded
Composition/framing: square or horizontal cover, board visible in the center, characters on opposite sides
Lighting/mood: crisp arcade lighting, playful competitive tension
Constraints: no direct franchise names, no logos, no gore, no text unless added later by layout
Avoid: exact costumes, catchphrases, skull logos, photorealism, dark unreadable image
```

## Screenshot Mockup

```text
Use case: ui-mockup
Asset type: promotional mockup for gameplay screenshot direction
Primary request: clean one-screen mockup of an Ultimate Tic-Tac-Toe browser tactics duel with cat-fighter portraits
Subject: 9 small tic-tac-toe boards in a 3x3 meta-board, two compact character portraits, turn indicator, ability button
Style/medium: Godot-style 2D game UI, pixel-art inspired, crisp readable layout
Composition/framing: gameplay-first, no marketing hero text, active board clearly highlighted
Color palette: dark neutral UI, cyan active board, amber opponent accents, red danger markers
Constraints: interface must be readable, no tiny unreadable labels, no protected names or logos
Avoid: crowded HUD, text-heavy tutorial overlays, realistic screenshots of existing games
```

## GIF Shot List

Do not generate fake gameplay GIFs for release. Record real gameplay after MVP.

Needed clips:

- first move shows active board change;
- one small board win marks a meta-cell;
- ability use changes board state;
- final win and short Fractality pattern moment.
