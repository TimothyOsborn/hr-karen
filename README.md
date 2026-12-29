# hr-karen

**Karen Saves the World**: a short satirical point-and-click adventure for Steam. Karen
believes she is saving the world; the player can see she is ending civilisation, one renamed
menu board at a time. The design and production plan lives outside this repo (see the PR
description for its location).

## What's playable

The game is built chapter by chapter, one stacked PR per chapter. Every chapter follows the same
loop: an explorable room with Karen's verbs, the **Impact Dashboard** versus the **Reality Lens**,
a mini-game, a boss **debate**, and a two-sided **Performance Review**. The game autosaves at the
start of each chapter; the title screen offers *Continue* once a chapter after the prologue has
started.

### How a chapter plays (and scores)

- **Room.** Each room is one problem, shown as the **GOAL** on the Impact Dashboard (postpone the
  bake sale, get the whole floor into a training, earn the keynote). The goal fix refuses, with a
  joke that says what's missing, until the steps before it are done: the bake sale committee
  isn't quorate until Herb has been renamed a *Community Stakeholder*. Escalating needs the goal
  plus 3 impact. Every fix is a verb on a hotspot; the chapter's new verb opens exactly one of
  them, and each room has one **red herring** that looks important and isn't. Each room also
  hides a **raccoon receipt** that only exists in the Reality Lens (`Tab`) once its heist has
  started. Collect it with one of the older verbs; looking at the raccoon hints which, without
  naming it. The room score rewards fixes found, few wasted actions and the receipt. After 75
  seconds without a new fix, Karen points at the next step towards the goal (once per fix).
- **Debate.** Each boss argument has a *tell*: a word or phrase that the right move answers, shown
  as a small tag under each move button (*since / tradition* → *That's Problematic*). You have 8
  seconds per argument and 3 **Credibility**. A wrong move or a timeout costs one; losing all three
  gets Karen **escorted out** by raccoon security (a freeze frame, a running tally, more raccoons
  each time) and the debate starts again. A right answer within 3 seconds on the first try is an
  **INSTANT TAKE** bonus and builds a streak; the boss gets knocked back, and each one goes down
  with its own **K.O.**: Gary's MANAGER badge flips to FORMER MANAGER and he scurries off, the judge drops through the floor
  and leaves his wig in the air, Dale greys out behind bouncing out-of-office replies, Socrates
  tips over and spills his chamomile, the vicar pops off to put the kettle on, and the
  historian's quill snaps.
  From chapter 2 one argument per debate also *pre-empts* a move ("and don't cry about it,
  Karen"): that button is shut down for the round, so read for the point, not the keyword. In
  the finale every move can only be used once. Lost composure and strikes stay visible: the boss
  leans further back, Karen gets redder.
- **Damage Grade.** Room 30 %, mini-game 35 %, debate 35 %, graded S / A / B / C / D at the
  Performance Review. The end screen shows an overall *My Run* card (grade, Karen Rank, ending,
  endings found, times escorted out, best streak, receipts) with **Save card** (a PNG in the
  user folder) and **Copy** (a one-line summary) buttons.
- **Chapter Select** appears on the title once any chapter has a best grade. A practice run keeps
  new bests but doesn't overwrite the save or unlock endings. The title's gallery lists endings
  found and raccoon receipts collected.
- **Settings** (title screen and the `Esc` Wellness Break): music and sound volume, fullscreen,
  text speed, **Relaxed Timers** (every timer 1.5x longer and a wider Pile-On window; grades are
  marked RELAXED and don't count as personal bests) and a **streamer name** that Karen uses in a
  few barks and her Steam review. Settings are saved to `user://settings.cfg`.
- Hold `Ctrl` to fast-forward dialogue.

### Prologue: The Café

1. **Title** → **café**: point-and-click with four Karen verbs (*Look*, *Speak to the Manager*,
   *File a Complaint*, *Rename It*). Fix the café (rename the menu, furlough the espresso machine,
   abolish the tip jar, but only after the espresso machine is gone...) to raise Karen's
   **Impact Dashboard**. It opens on a freeze-frame cold open (*yep, that's me*).
2. Toggle the **Reality Lens** at any time to see what is really happening: the café falls apart,
   the *Pillars of Civilisation* crack, productivity collapses and a raccoon in a trench coat
   takes the tip jar. A pompous historian narrates both worlds in the Chronicle.
3. A small moral choice (the dropped glove) feeds a hidden ending variable.
4. With 3 impact goals, *Speak to the Manager* starts the **Stakeholder Dialogue** debate against
   Gary, then the **Escalation Ladder**: hit each arrow prompt before the current manager hangs
   up, climbing from Gary to the Head of Escalations in Heaven, who issues a certificate.
5. The Performance Review (Karen's five stars vs the Chronicle's verdict).

### Chapter 1: Town Hall (the fall of Roman Law)

1. A chapter card, then the civic square. New verb: **Form a Committee** (key `5`).
2. Goal: postpone the bake sale. It has had ZERO oversight. The committee isn't quorate without
   a stakeholder, so first rename Herb a *Community Stakeholder* (it pays in exposure). On the
   way: complain a fence nobody remembers the purpose of out of existence (Chesterton's fence;
   the raccoons remember) and rename the police *Community Vibes Responders*.
3. Moral choice: Herb's lost wallet. Post about it, or quietly give it back.
4. With 3 impact goals, ask Councillor Pruitt for her manager (the voters) to start **Rename
   Everything**, a typing mini-game: type Karen's new name for every street before the sign
   resets. The names get longer. The last one cannot be typed in time, which is the joke.
5. The **Court of Public Opinion** debate against Judge Ulpian Marsh, with the new move *Do Your
   Own Research*. Roman Law falls.
6. The Performance Review, then the **Doorbell Cam**: Karen films a complaint at her own front
   door through a fisheye lens. Pick one of three escalations (lean into the lens, demand the
   doorbell's manager, film the doorbell filming her) while two raccoons take her parcel behind her. Dennis
   posts the clip; it outruns everything Karen has ever posted.

### Chapter 2: SynerGroup Ltd (the death of work)

1. Karen is the new Chief Belonging Officer. New verb: **Mandate a Training** (key `6`).
2. Fix the company: a committee stops measuring output (*Belonging: STONKS*), the whole staff
   goes into the four-hour module *Unpacking Your Lunch*, the top performer is told her results
   are exclusionary (*"Ight. Imma head out."*), and the stapler becomes **Stapley**, an AI
   Belonging Assistant who turns every task into a meeting.
3. Moral choice: Marcus wants to see his daughter's school play. Post about it, or quietly cover
   his shift.
4. With 3 impact goals, ask Brayden for his manager to bring in Dale, the founder, and start
   **Block Booking**: drop meetings into Dale's week until he has no time left to work.
5. The **All-Hands** debate against Dale, with the new move *Weaponised Tears*.

### Chapter 3: St. Agora University (the fall of Greek reason)

1. Socrates is still asking questions on the quad. New verb: **Add a Content Warning** (key `6`).
2. Fix the university: evict Diogenes from his barrel for gatekeeping the sun, turn the debate
   club into an *Affirmation Circle*, put a content warning on the library (*this building
   contains ideas*), pause the trolley problem pending consultation, and give Sisyphus a
   wellness day (the boulder takes the rest of the week off).
3. Moral choice: Sam, a philosophy student, has an argument. Call it problematic, or listen to
   the whole thing.
4. With 3 impact goals, ask Socrates for his manager. He has none, so he gets a trial, which starts
   the **Sensitivity Read**: red-pen Homer, Plato, Shakespeare and Newton before the clock runs
   out, following a different Guideline each page (capitalised words, long words, negative words,
   words of more than one syllable, then everything except *the*). Words outside the Guideline
   cost you; Karen finishes whatever you miss, so the canon always ends as one word: *the*.
5. **The Trial of Socrates (Again)** debate; reason falls.

### Chapter 4: The Parish (the fall of Christian grace)

1. Karen chairs the parish council of St. Barnabas. New verb: **Post About It** (key `6`).
2. Fix the parish: rebrand the church as **The Space**, refer forgiveness to a committee (it becomes
   an *Accountability Journey (Non-Terminating)*), give *Love thy neighbour* an asterisk (*pending
   background check and vibes audit*), and post one tin for the food bank (then take it back).
3. Moral choice: Edith, alone in pew four. Film it for the feed, or sit down next to her and keep
   the phone in the tote.
4. With 3 impact goals, ask the Vicar for his manager. He points upward; Karen escalates to the
   timeline instead, which starts **Pile-On**, a three-lane rhythm game: quote-post every dunk on
   the Prodigal Son's two-thousand-year-old apology on the beat of a synthesised backing track,
   and let the heart replies pass. Halfway through, his father forgives him. Publicly. With a
   party (and an organ).
5. **After-Service Tea (and Tribunal)** against the Vicar, who stays kind the whole time; grace
   falls anyway.

### Chapter 5: The Summit of Concern (the end of the matter)

1. **Excess Baggage** at summit security: Karen's Virtue Signal reads 940 dB against a limit of
   100. Put her lanyards, pins, clip-on septum, $199 blue streak and loyalty cards on the belt,
   then peel the spray tan, until a woman in beige with one follower (Greg) is left. She runs to
   duty free and comes back louder. Then four hundred private jets land for a global summit on
   everyone else's carbon footprint. New verb: **Issue a Statement** (key `6`).
2. Fix the world: give the summit the motto *All Your Base Are Belong to Inclusion*, press both
   buttons on the two-button console (*ban private jets*, effective after the delegates fly home),
   put the world under review by committee, and offset Karen's jet with a tree she planted in her
   heart.
3. Moral choice: Jess from the café, now in catering since the boulder flattened it. Send back
   the oat milk, or take the tray and let her sit down.
4. With 3 impact goals, ask Bev for the manager of the world. There isn't one, so Karen gives
   the keynote, which starts **The Acknowledgements**: hold Space (or the mouse button) to
   acknowledge each thing before the keynote can begin. The list only grows, the audience
   leaves for its jets, and the summit ends without starting.
5. **Karen vs. the Chronicle**: Karen finally hears the narrator, and debates history itself.
6. The final Performance Review, one of **four endings**, the **epilogue** (archaeologists in
   3026), and the credits.

### Endings

The ending is chosen from hidden variables the whole game has been tracking:

| Ending | How to get it |
|---|---|
| **Speak to the Manager of Reality** | Use *Speak to the Manager* in the pause menu (`Esc`) at least 3 times. Karen files a refund request against the game. |
| **Ratio'd** | Take the performative option in moral choices and complaints until Purity reaches 4. The movement cancels its founder. |
| **Touch Grass** (secret) | Take the genuine option in at least 5 of the 6 moral choices. Karen logs off and sits in a field. |
| **Utopia Achieved** | Anything else. A committee of Karens awards Karen a medal in a burning office. |

The priority is top to bottom. Every ending is followed by the same epilogue and credits; after
the Manager of Reality ending the credits come back as a formal grievance.

A first playthrough takes about an hour: the prologue and each chapter run 7-10 minutes at a
steady reading pace (chapter 3 is the longest), and the ending, epilogue and credits about two
more. Measurements are in [`docs/playtest-report.md`](docs/playtest-report.md#playtime).

### Requirements

- [Godot 4.8](https://godotengine.org/download) (standard build, not .NET). The project uses the
  GL Compatibility renderer, so it runs on modest GPUs and in VMs.
- To export: the matching Godot 4.8 export templates (*Editor → Manage Export Templates*).
- Optional, only to regenerate assets: Python 3 with `numpy` and `Pillow`.

### Run it

```bash
# From the editor: open project.godot and press F5. Or from a terminal:
godot --path .

# Dev shortcut: jump to a chapter, or a screen within it. Earlier chapters are fast-forwarded
# (all their fixes applied) so the run state is plausible.
godot --path . -- --start=debate               # prologue: room | debate | ladder | review
godot --path . -- --start=town_hall            # chapter 1 from its card
godot --path . -- --start=town_hall:rename_game  # card | room | rename_game | debate | review
godot --path . -- --start=synergroup:calendar    # chapter 2: card | room | calendar | debate | review
godot --path . -- --start=st_agora:redact        # chapter 3: card | room | redact | debate | review
godot --path . -- --start=parish:pileon          # chapter 4: card | room | pileon | debate | review
godot --path . -- --start=summit:acknowledge     # chapter 5: card | room | acknowledge | debate | review | ending | epilogue
godot --path . -- --start=summit:ending --ending=touch_grass  # force an ending: utopia | ratiod | touch_grass | manager_of_reality
godot --path . -- --start=end_card             # or title
```

### Controls

| Action | Mouse / keyboard | Gamepad |
|---|---|---|
| Use the selected verb on a hotspot / walk | Left click | — |
| Look at a hotspot | Right click | — |
| Select verb | Click the verb bar, number keys, or the mouse wheel | LB / RB |
| Reality Lens | `Tab` or `R`, or the lens button | Y |
| Advance dialogue / mash in the ladder | Click, `Space` or `Enter` | A |
| Rename Everything | Type the name shown (capitals don't matter) | — |
| Block Booking (a ghost shows where the block lands; red means it double-books) | Click a day, or arrow keys then `Space` | D-pad then A |
| Sensitivity Read | Click words to redact them | — |
| Pile-On | `Left`/`Down`/`Right` or `A`/`S`/`D` on the beat, or click a lane; let hearts pass | D-pad left / down / right |
| The Acknowledgements | Hold `Space` (or the left mouse button) and let go in the green zone | Hold A |
| Debate | Click a move (or arrow keys then `Space`) before the timer runs out | D-pad then A |
| Fast-forward dialogue | Hold `Ctrl` | — |
| Pick a choice | Click, or arrow keys then `Space`/`Enter` | D-pad then A |
| Wellness Break (pause) | `Esc` | Start |

### Tests

```bash
godot --headless --path . --script res://tests/test_game.gd
```

For every chapter this checks the content data's integrity (every hotspot, verb, speaker,
texture, event and debate move resolves; the sequence only names known screens), that the
chapter's fixes meet its impact goal and crack pillars, and that exactly one impact-gated
hotspot ends the room. It checks each room's two-step fix (the flag it needs is set by another
fix, and it has a refusal line) and its single raccoon receipt; that every debate argument
contains its answer's tell and no other move's tell (except the one it pre-empts); that every Sensitivity Read Guideline
catches enough words; the Pile-On backing track; the Damage Grade weighting; and that Relaxed
Timers stretch timers and skip personal bests, and the streamer name falls back to "you". For the finale it checks that all four endings and the epilogue exist and
that their slides only use known speakers and existing art. It also checks the ending priority
rules and the save round trip. It
prints `PASS: 0 failure(s) across N chapter(s)` and exits non-zero on failure.

### Export a Linux build

```bash
godot --headless --path . --export-release "Linux" build/linux/KarenSavesTheWorld.x86_64
./build/linux/KarenSavesTheWorld.x86_64            # add --fullscreen for fullscreen
```

The build is a single ~80 MB binary with the game data embedded. `build/` is git-ignored.

For scripted playthroughs, `-- --trace=/tmp/trace.log` makes the game log UI events (a line is
ready, buttons are armed, the room is idle, a screen changed, a hotspot refused, a receipt was
collected, Karen gave a stuck hint, a debate move was pre-empted, a ladder prompt appeared or
Heaven answered, the My Run card's Save button is ready or the card was saved, a Rename Everything sign is ready or done,
a calendar block or a word on the Sensitivity Read page is ready, Pile-On started (with its
wall-clock start time) or a note was hit or missed, an acknowledgement started (with how long to
hold) or finished, the debate boss fell or Karen was escorted out, an ending was chosen or a
slide shown) so a driver such as `xdotool` can wait on the game instead of guessing timings.

### Project layout

| Path | What |
|---|---|
| `data/common.json` | Shared content: Karen's verbs and their default replies, debate moves, common speakers, pause-menu lines. |
| `data/prologue.json`, `data/ch1_town_hall.json`, `data/ch2_synergroup.json`, `data/ch3_st_agora.json`, `data/ch4_parish.json`, `data/ch5_summit.json` | One file per chapter: sequence of screens, room layout (actors, boards, signs), hotspots, dialogue, effects, mini-game, debate, review text. The last chapter also holds the four endings, the epilogue and the credits as slides. Writers can edit these without touching code. |
| `scripts/content.gd` | Loads the chapter files (listed in `CHAPTER_PATHS`) and merges in the shared data. |
| `scripts/game_state.gd` | Autoload: dashboard metrics, hidden reality metrics, story flags, ending preview. |
| `scripts/audio.gd` | Autoload: two music loops crossfaded by the lens, a one-off track player (the Pile-On beat), pooled SFX. |
| `scripts/main.gd` | Screen flow: walks each chapter's `sequence`, autosaves at chapter starts, handles `--start`. |
| `scripts/screens/` | One script per screen: title, chapter card, room, debate, review, end card, one per mini-game (ladder, rename game, calendar, redact, pile-on, acknowledge), and the slide player (`slides.gd`) behind the ending and epilogue. |
| `scripts/ui/` | Dialogue box and Chronicle, verb bar, Impact Dashboard, Reality HUD, settings panel, shared style. |
| `shaders/reality_lens.gdshader` | Screen-space Reality Lens (desaturate, sepia, grain, vignette). |
| `assets/` | Shipped art, audio and fonts. |
| `art/` | AI source images, the generation log (`PROMPTS.md`) and style guide (`STYLE.md`). Not shipped. |
| `tools/key_sprites.py` | Removes white or chroma-green backgrounds from AI character renders. |
| `tools/gen_audio.py` | Synthesises the placeholder music loops and SFX. |

### Credits, licences and AI disclosure

- Developed and published by **Problematic Software**.
- **All visual art is AI-generated** (prompts in `art/PROMPTS.md`). The Steam store page must
  carry the matching AI content disclosure; see the plan.
- Music and sound effects are synthesised by `tools/gen_audio.py` (placeholders).
- Fonts: [Nunito](https://fonts.google.com/specimen/Nunito),
  [EB Garamond](https://fonts.google.com/specimen/EB+Garamond) and
  [Anton](https://fonts.google.com/specimen/Anton), SIL Open Font License 1.1
  (licence texts in `assets/fonts/`).
- Made with [Godot Engine](https://godotengine.org) (MIT).
- Satire targets ideas, institutions and Karen herself, never protected groups. Crime is committed
  exclusively by raccoons.
