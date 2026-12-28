# Art style guide (prototype)

All art in this game is AI-generated (see the plan's "All-AI art pipeline" and Steam's AI content
disclosure). This guide keeps generations consistent. Every prompt actually used is logged in
`PROMPTS.md`; the untouched generator outputs live in `source/` and are never shipped
(`art/` is excluded from the export and ignored by Godot via `.gdignore`).

## Two worlds, one layout

| | Karen View | Reality |
|---|---|---|
| Style | Flat "Corporate Memphis" vector, no outlines, geometric blobs, slightly stretched limbs | Same vector style and the *same layout*, redrawn as the aftermath |
| Palette | Lilac `#B79CE0` (Karen herself wears acid chartreuse `#B5E61D`-ish since round 5, recoloured after keying), dark lilac `#6D4FA8`, mint `#8FD6C1`, peach `#F7B89A`, cream `#FFF6E9`, ink `#2D2446` | Grey-brown, sickly green, parchment `#EFE3C6`, sepia `#4A3620`, blood `#9C2F2F` |
| Mood | Sunny, sparkly, onboarding-deck optimism | Grim, dusty, broken, cobwebs, police tape |
| Text | None baked in (all text is drawn by the engine so it can change and be localised) | None baked in |

The Reality background is generated *from* the Karen background as a reference image, so the
two can crossfade in place. Keep the same camera and the same positions for every landmark the
data places text or hotspots on (the café chalkboard, the town hall frieze and street sign...).
Ask for those surfaces to be **blank**; the engine draws their text from the chapter data.

## Characters

- Full body, 3/4 view, head to toe visible, isolated on a flat background with no shadow.
- Generate on **pure white**; switch to **chroma green `#00FF00`** when the character has big
  pure-white areas (Karen's sneakers), re-using the first render as a reference image so the
  design doesn't drift.
- Props with enclosed see-through gaps (fences, railings) also go on chroma green: the keyer
  clears every green pixel, not just the background connected to the border.
- Key and size with `tools/key_sprites.py` (heights in pixels at the 1280x720 base resolution):
  `python3 tools/key_sprites.py art/source assets/art karen:420 karen_smug:420 karen_outraged:420 karen_filming:420 karen_escorted:230:0.002 barista:400 manager:410 old_man:300 raccoon:220 glove:56`
  Chapter 1: `judge:420 chair:400 officer:400 responder:400 raccoon_boss:230 fence:130 wallet:34`
  Chapter 2: `dale:410 hr_vp:410 performer:400 stapley:150 coworker:300:0.1`
  Chapter 3: `socrates:390 student:380 diogenes:200 sisyphus:250 sisyphus_rest:210`
  Chapter 4: `vicar:410 churchwarden:400 parishioner:290`
  Chapter 5: `narrator:420`
- The generator sometimes scatters confetti shapes around a character. The keyer drops detached
  blobs below a size ratio of the main body; pass a third value (`name:height:ratio`) to raise it,
  but keep it below the size of detached body parts (Stapley's gloves are about 0.009).
- Backgrounds that come out at 3:2 are cropped to 16:9 (keep the window and signs, trim the floor)
  with the same crop for the Karen and Reality versions, so they stay aligned.
- Karen alone breaks the no-outline rule: since round 4 she has a thin plum outline and a hot-pink
  phone, so she is the one thing that pops in every frame (and stays saturated under the Reality Lens).
- Facing: Karen faces right; NPCs on the right face left. The engine flips sprites as needed.

## Content rules for prompts

- Satire targets ideas, institutions and Karen herself. Never generate a character whose joke is
  their race, sex, religion, disability or orientation, and no coded stand-ins for those groups.
- No real, living people and no real brands or logos. Ask for "no text, no letters, no logos".
- Crime in the game is committed by raccoons.
