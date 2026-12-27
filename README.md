# hr-karen

**Karen Saves the World**: a short satirical point-and-click adventure for Steam. Karen
believes she is saving the world; the player can see she is ending civilisation, one renamed
menu board at a time. The design and production plan lives outside this repo (see the PR
description for its location).

## Prologue prototype

The playable prototype covers the prologue, the Common Grounds café, end to end:

1. **Title** → **café**: point-and-click with four Karen verbs (*Look*, *Speak to the Manager*,
   *File a Complaint*, *Rename It*). Fix the café (rename the menu, furlough the espresso machine,
   abolish the tip jar...) to raise Karen's **Impact Dashboard**.
2. Toggle the **Reality Lens** at any time to see what is really happening: the café falls apart,
   the *Pillars of Civilisation* crack, productivity collapses and a raccoon in a trench coat
   takes the tip jar. A pompous historian narrates both worlds in the Chronicle.
3. A small moral choice (the dropped glove) feeds a hidden ending variable.
4. With 3 impact goals, *Speak to the Manager* starts the **Stakeholder Dialogue** debate against
   Gary, then the **Escalation Ladder** mash mini-game (Gary → ... → Head of Escalations, Heaven).
5. A two-sided **Performance Review** (Karen's five stars vs the Chronicle's verdict) and a
   *To Be Continued* card.

A full playthrough takes 5-6 minutes.

### Requirements

- [Godot 4.8](https://godotengine.org/download) (standard build, not .NET). The project uses the
  GL Compatibility renderer, so it runs on modest GPUs and in VMs.
- To export: the matching Godot 4.8 export templates (*Editor → Manage Export Templates*).
- Optional, only to regenerate assets: Python 3 with `numpy` and `Pillow`.

### Run it

```bash
# From the editor: open project.godot and press F5. Or from a terminal:
godot --path .

# Jump straight to a later screen (dev shortcut; fakes a plausible run state):
godot --path . -- --start=debate      # title | cafe | debate | ladder | review | end_card
```

### Controls

| Action | Mouse / keyboard | Gamepad |
|---|---|---|
| Use the selected verb on a hotspot / walk | Left click | — |
| Look at a hotspot | Right click | — |
| Select verb | Click the verb bar, `1`–`4`, or the mouse wheel | LB / RB |
| Reality Lens | `Tab` or `R`, or the lens button | Y |
| Advance dialogue / mash in the ladder | Click, `Space` or `Enter` | A |
| Pick a choice | Click, or arrow keys then `Space`/`Enter` | D-pad then A |
| Wellness Break (pause) | `Esc` | Start |

### Tests

```bash
godot --headless --path . --script res://tests/test_prologue.gd
```

This checks the content data's integrity (every hotspot, verb, speaker, pillar and flag
resolves), the impact gate on the manager, and the ending priority rules. It prints
`PASS: 0 failure(s)` and exits non-zero on failure.

### Export a Linux build

```bash
godot --headless --path . --export-release "Linux" build/linux/KarenSavesTheWorld.x86_64
./build/linux/KarenSavesTheWorld.x86_64            # add --fullscreen for fullscreen
```

The build is a single ~80 MB binary with the game data embedded. `build/` is git-ignored.

For scripted playthroughs, `-- --trace=/tmp/trace.log` makes the game log UI events (a line is
ready, buttons are armed, the café is idle, a screen changed) so a driver such as `xdotool` can
wait on the game instead of guessing timings.

### Project layout

| Path | What |
|---|---|
| `data/prologue.json` | All prologue content: dialogue, hotspots, verb responses, effects, debate, ladder, review text. Writers can edit this without touching code. |
| `scripts/game_state.gd` | Autoload: dashboard metrics, hidden reality metrics, story flags, ending preview. |
| `scripts/audio.gd` | Autoload: two music loops crossfaded by the lens, pooled SFX. |
| `scripts/screens/` | One script per screen: title, café, debate, ladder, review, end card. |
| `scripts/ui/` | Dialogue box and Chronicle, verb bar, Impact Dashboard, Reality HUD, shared style. |
| `shaders/reality_lens.gdshader` | Screen-space Reality Lens (desaturate, sepia, grain, vignette). |
| `assets/` | Shipped art, audio and fonts. |
| `art/` | AI source images, the generation log (`PROMPTS.md`) and style guide (`STYLE.md`). Not shipped. |
| `tools/key_sprites.py` | Removes white or chroma-green backgrounds from AI character renders. |
| `tools/gen_audio.py` | Synthesises the placeholder music loops and SFX. |

### Credits, licences and AI disclosure

- **All visual art is AI-generated** (prompts in `art/PROMPTS.md`). The Steam store page must
  carry the matching AI content disclosure; see the plan.
- Music and sound effects are synthesised by `tools/gen_audio.py` (placeholders).
- Fonts: [Nunito](https://fonts.google.com/specimen/Nunito) and
  [EB Garamond](https://fonts.google.com/specimen/EB+Garamond), SIL Open Font License 1.1
  (licence texts in `assets/fonts/`).
- Made with [Godot Engine](https://godotengine.org) (MIT).
- Satire targets ideas, institutions and Karen herself, never protected groups. Crime is committed
  exclusively by raccoons.
