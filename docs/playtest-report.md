# Playtest report: rounds 1–8

This report covers eight rounds of critical persona playtests on Karen Saves the World, the playtime measurements against the under-an-hour target, and what is still wrong with the game, ranked. The per-critic reports and per-round plans live in the agent store (`internal/playtests/`); this file is the summary that ships with the code.

## Headline

- **Score:** the critic panel went from an average of 4.25/10 in round 1 to 8.0/10 in round 8. Round 4 brought in harsher critics on purpose, so the scale reset there (5.25), and the four of them have climbed from 5.25 to 6.25, 7.0, 7.6 and 8.0 since.
- **Playtime:** the critical path is about 50 minutes at a bot's reading pace (+1:27 against the round 6 build when both run side by side), and a typical first run models at about 61 minutes, a minute and a half over round 6. Chapter 1's Doorbell Cam is most of it (+41 s after trims).
- **The content round** (this PR) turns every room into one puzzle with a goal, gives each boss its own knockout, adds the Doorbell Cam (chapter 1) and Excess Baggage (chapter 5) set pieces, and replaces the last v2 Karen faces. The new content is paid for inside its own chapters with script trims; see [Playtime](#playtime).
- **The biggest open problems** are that boss-fall captions still cross Karen's face, the title art still has a white band, and the two GRWM stills still use the prettier face. The full ranked list is at the end.

## Rounds and scores

| Round | Critics (persona) | Scores | Average | Build judged |
|---|---|---|---|---|
| 1 | Game designer turned marketer; anti-woke gaming streamer | 3.5, 5 | 4.25 | Original chapters 0–5 |
| 2 | Same two | 5.5, 7 | 6.25 | Round 1 fixes |
| 3 | Same two | 7, 8 | 7.5 | Round 2 fixes |
| 4 | New, harsher panel: clip-farm streamer, art director, comedy writer, hardcore gamer | 6, 4, 6.5, 4.5 | 5.25 | Round 3 fixes |
| 5 | Dex (shock YouTuber), Mags (Steam reviewer), Imogen (script editor), Rui (art director) | 6, 6.5, 6.5, 6 | 6.25 | Round 4 fixes |
| 6 | Same four | 7, 7, 7, 7 | 7.0 | Round 5 fixes (PR #8) |
| 7 | Same four | 8, 7.5, 7.5, 7.5 | 7.6 | Round 6 fixes (PR #9) |
| 8 | Same four | 8.5, 8.0, 8.0, 7.5 | 8.0 | Round 7 fixes and the content round (this PR) |

Round 8 judged the content-round build. Imogen scored `56372f3`, and her 22 edits landed afterwards in `9f1d544`.

The round 1–3 panel was too easy to please once the obvious problems were fixed, so round 4 swapped in critics whose job was to hate the game: a streamer who thought it was "a polite BBC sitcom in a Karen costume", an art director who said "Karen is camouflaged in her own game", and a hardcore gamer who called it "adult jokes at kids' difficulty". Rounds 5 to 8 kept a four-person panel covering edge and clips (Dex), Steam value (Mags), script (Imogen) and art (Rui).

### What each round changed

1. **Round 1:** scoring and grades for every chapter, shorter narration, debates rebuilt around readable tells, visible endings, the My Run share card.
2. **Round 2:** room puzzles with prerequisites, a second debate round, Chapter Select, Sensitivity Read rules, the Pile-On rhythm track, tuning.
3. **Round 3:** Settings (Relaxed Timers, streamer name), stuck hints, pre-empted debate moves, shorter outros, persistent debate damage, Karen Rank on the card.
4. **Round 4:** Karen v2 (ugly, smug, loud, a hot-pink HAZARD accent reserved for her), mood sprites, shout cut-ins, shrinking answer timers, escalating escorts, a punch-up pass that removed real brands and gave Karen the best lines, the museum "...Karens." reveal, CHAT DECIDES for streamers.
5. **Round 5:** chartreuse cardigan on every Karen, the purchased blue streak with its price tag, Get Ready With Karen, the outraged cut-in bust, per-boss hit captions, the K.O. beat, the raccoon plank escort, a 15% script cut, the Brayden museum case.
6. **Round 6 (PR #9):** the Escalation Ladder exploit closed, "IT WAS: …" on wrong answers, fair tells on three trick rounds, Grievances n/12, Pile-On on the audio clock with a rhythm offset, Imogen's 140-edit pass and Dex's 24 meaner lines, Karen v3's sour face and fake tan, the screaming title art.
7. **Round 7 fixes (this PR):**
   - **Guardrails:** the pink triangle on the judge's sash is painted out in robe navy, and the clown wig on the review card is a single orange. The logged Karen prompts in `art/PROMPTS.md` are unchanged historical records and still say "bags under the eyes", "frown lines" and "double chin"; later prompts were told to drop those phrases.
   - **Gameplay:** Pile-On is pause-safe (the song and the note clock both stop), the debate's "IT WAS" label clears when the buttons come back and the timer bar shows a full green bar during the reading grace, the review card counts Grievances out of 12, and chapter 2's soft third round now argues from company rules.
   - **Script:** Imogen's 44 round 7 edits, including the $199 streak line in the GRWM, and 14 of Dex's 18 meaner lines (two had already been rewritten by Imogen's pass, one hotspot became a red herring, and one would have undone a continuity fix).
   - **Debates:** the hit strip and the instant-take text sit clear of both faces.
8. **The content round (this PR):**
   - **Rooms as one puzzle.** Each room states one GOAL on the Impact Dashboard (prologue: make Jess crack; chapter 1: postpone the bake sale; chapter 2: get the whole floor into a training; chapter 3: make the quad a Safe Space; chapter 4: rebrand the parish and make its charity public; chapter 5: earn the keynote). The goal fix refuses, with a line that says what's missing, until the steps before it are done, and escalating needs the goal as well as 3 impact. The chapter's new verb opens exactly one fix instead of being a master key. Every room has one red herring. The raccoon receipts moved to an older verb, and their Looks hint without naming it. Stuck hints point at the next step towards the goal first.
   - **A knockout per boss.** Gary's MANAGER badge flips to FORMER and he scurries off; Judge Marsh drops through the floor and his wig hangs in the air for a beat; Dale greys out behind bouncing out-of-office replies; Socrates tips over, his chamomile goes flying and he is MUTED; the vicar picks up the kettle and pops off to make tea ("Back in a tick! Biscuit?"); the historian's quill snaps and his account's history is hidden.
   - **Doorbell Cam** (chapter 1, replacing its stinger): Karen films a complaint at her own front door through a fisheye doorbell camera. The player picks one of three escalations (lean into the lens, demand the doorbell's manager, film the doorbell filming her, which nests the feed in her phone) while two raccoons take the parcel behind her. Dennis posts it: 4.7M views, against Karen's best-ever 212.
   - **Excess Baggage** (chapter 5 opener): Karen's Virtue Signal reads 940 dB at summit security against a 100 dB limit. The player puts her lanyards, slogan pins, clip-on septum, $199 blue streak and café loyalty cards on the belt, then peels the spray tan, leaving her in beige with one follower (Greg). She runs to duty free and comes back at 1,280 dB with an Activist Starter Kit receipt. Todd waves her through: duty free is exempt.
   - **The last v2 faces** are gone: the outraged sprite, the raccoon plank escort and the museum specimens use the v3 face.
   - **Studio name:** the credits and README now say **Problematic Software**.

### Guardrails held in every round

The satire lands on Karen, institutions, ideas, memes and performative behaviour (blue hair as a purchased costume, pin and lanyard collecting), never on protected groups or coded stand-ins. There are no real people or brands. Crime stays with petty raccoons. The church and the vicar stay warm. Every image is AI-generated and its prompt is logged in `art/PROMPTS.md`, which bans rainbows, flag colour sequences, pink-and-blue gradients and, from this round, pink triangles and pink badges or patches. Karen's ugliness comes from her choices (the fake tan, the eyeshadow, the costume she bought), never her age, body or sex. The two set pieces keep to this: the Doorbell Cam's crime is two raccoons and a parcel, and Excess Baggage strips purchased accessories, not the person.

## Playtime

### Method

The same bot as round 6 plays the exported Linux build at first-time human pace (`KAREN_HUMAN=1`): it reads every line at about 250 words per minute, thinks before each decision, and walks the critical path (every fix, the receipts, one wrong debate answer per chapter, each mini-game and set piece played through, and an escort in chapter 1). It skips optional hotspots and Grievances. This round each chapter was run as a **pair**: this branch's export and `main`'s export (commit 92f4d58, the round 6 build) started at the same moment on two identical virtual displays, so both builds share the machine's load and the difference between them is the cost of this round. The bot's decision wait is now capped two seconds under the answer timer (4.0 s in chapters 3 and 4, 3.0 s in chapter 5) for both builds, because the old 4.5 s wait got it escorted out of chapter 5's finale under load. Chapters 1, 4 and 5 were re-run after their final trims.

Running two games at once slows the typewriter, which schedules one timer per character, so both columns are slower than round 6's single-game numbers. The comparison is the difference column, not the absolute times.

### Critical path per chapter

| Chapter | `main` (round 6 build) | This branch | Change | Where it comes from |
|---|---|---|---|---|
| Prologue: coffee shop, Escalation Ladder | 8:27 | 8:35 | +0:08 | Two longer room lines; noise-level |
| 1: Town Hall, Rename Everything | 8:25 | 9:06 | +0:41 | The Doorbell Cam (51 s) replaces a 6 s stinger; the room and debate now match `main` |
| 2: SynerGroup, Calendar Tetris | 9:21 | 9:24 | +0:03 | Even |
| 3: St Agora, GRWM, Sensitivity Read | 11:30 | 11:29 | −0:01 | Even |
| 4: The parish, Pile-On | 9:18 | 9:29 | +0:11 | Derek's new gate scene, mostly paid back by five trims |
| 5: The Summit, Acknowledgements, one ending | 10:49 | 11:14 | +0:25 | Excess Baggage (72 s) against a room that is now 48 s shorter |
| **Total** | **57:50** | **59:17** | **+1:27** | |

Scaled to round 6's single-game conditions (48:56 for the round 6 build), this branch's critical path is about **50:10**.

How the new pieces were paid for, inside their own chapters:

- **Chapter 1** first measured +59 s. Nine lines were cut (the fence's stage direction, the bongo narration, the bake sale's "Until when?" and its font narration, the Doorbell Cam's second intro line, and a line each from its escalations and payoff), and the Doorbell Cam was cut from two escalations to one; the player still chooses from three. That brought it to +41 s. Taking more out would mean cutting jokes from scenes that already run one line each.
- **Chapter 4** first measured +29 s, because the new gate (Derek has to unlock the sign before Karen can rename the church) added a full committee scene before the first fix. Derek's scene went from four lines to two, and the forgiveness committee's narrator line, the vicar's "rather the point of it", and two long Karen lines were trimmed: +11 s.
- **Chapter 5** moved the old room intro into Excess Baggage and lost five lines (the sweating stage direction, a merged globe line, Karen's "address everyone", Todd's "Summit rules" and "salaried"): +25 s.

Replaying each ending from the finale choice (ending, epilogue and share card), paired the same way:

| Ending | `main` | This branch |
|---|---|---|
| Utopia | 1:52 | 1:52 |
| Ratio'd | 2:24 | 2:20 |
| Touch Grass | 1:58 | 2:00 |
| Manager of Reality | 1:57 | 1:57 |

### Realistic first run

Round 6 modelled a typical first run at about 60 minutes on a 48:56 critical path: about 9 minutes of exploring rooms (Looks and Grievance gags) and about 1.5 minutes of extra debate misses and one escort. Those allowances still hold. The room goals give the player a direction, which should cut aimless clicking, but the gates add refusals for players who try fixes out of order; the bot can't measure either, so the model keeps the old allowance.

| Player | Round 6 build | This branch |
|---|---|---|
| Direct player, skips Grievances, few misses | about 54 minutes | about 55 minutes |
| Typical first-timer, explores, one escort | about 60 minutes | about 61 minutes |
| Streamer reading aloud | 75–85 minutes | 77–87 minutes |

So the content round costs a typical first run about a minute and a half, 41 seconds of it in chapter 1. Getting back to 60 minutes flat would take one of: cutting the Doorbell Cam's intro and heist lines (about 10 s), a fourth trim pass on chapter 1's room scenes (about 15–20 s, losing punchlines), or the structural options round 6 listed (one fewer fix per room, two debate rounds instead of three in the prologue and chapter 1), which the owner ruled out.

## Remaining issues, ranked

1. **Boss-fall captions sit at y 220, and the HUD comes back first.** In `scripts/screens/debate.gd` the caption is placed at `Vector2(0, 220)`, and `_knockout()` calls `_set_hud(true)` before that caption is shown. On `ko_gary_sheet.png` the caption sits across Karen and the VS badge is back on the caption. Move the caption off her face and keep the HUD off until the caption has faded.
2. **The title art still has a white band.** `assets/art/title_art.jpg` is 1280×720, and rows 0–136 sample as near-white except where the hair crosses. Sky colour starts at row 137. The menu in `scripts/screens/title.gd` is still at `(760, 350)`.
3. **The two GRWM stills still use the prettier face.** `assets/art/grwm_1_tan.jpg` and `assets/art/grwm_3_lanyards.jpg` have lashes, blue eyes and glossy lips. The tan, the ring light, the blue streak, the price tag and the pins are right. The face is not the v3 face.
4. **Playtime is about a minute and a half over round 6.** A typical first run models at about 61 minutes. Chapter 1's Doorbell Cam is most of it (+41 s after trims); chapter 5's Excess Baggage adds 25 s and chapter 4's new gate 11 s. The options to win it back are listed under [Playtime](#playtime); the cheap ones cost punchlines.
5. **The typewriter slows down on a busy machine.** It schedules one timer per character, so a loaded PC or a slow Steam Deck frame makes every line take longer than its nominal speed. Driving it from elapsed time would make lines take the same time everywhere. It was left alone this round so the timings stay comparable with round 6.
6. **Excess Baggage leaves the costume on until the tan.** In `scripts/screens/baggage.gd`, `_remove()` moves the chip to the belt and updates the readout and the quip. The sprite changes only in `_peel()`, when the tan comes off. Each click should take that item off her.
7. **The Impact Dashboard covers the speaker.** The card sits at `(978, 14)` and is 288 px wide (`scripts/ui/dashboard.gd`). On the town-hall stills it covers the top of Bev's head; on the prologue dashboard still it covers Jess's head. The GOAL line itself reads. Toasts now sit under the card.
8. **The flush shader has no blue/red gate.** In `scripts/screens/debate.gd` the skin test is still a green/red ratio, with no blue/red check, so cloth that matches that ratio can take the flush. A zero-credibility frame was not rechecked here.
9. **The logged Karen prompts still use the old face words.** `art/PROMPTS.md` still logs the historical prompts with "bags under the eyes", "frown lines" and "double chin". Those logged prompts are unchanged historical records; later prompts were told to drop the phrases. The next generation will reuse the logged wording unless those lines are edited.
10. **Round 7 asks not yet in.** The Escalation Ladder still uses seed 7 and Skip after one hold, and it still has no seventh rung. Sensitivity Read word buttons are still `FOCUS_NONE`. The Acknowledgements crowd can hit zero before the last item (`acknowledge.gd` stops the queue while `_crowd > 0`, and `_crowd` is not clamped above zero). Debate retries re-enable the same four buttons without shuffling them. Pile-On's hint is still "Hit each dunk on its pad. Let the <3 replies pass.", with the rhythm offset only in Settings. Each is a small, separate fix.
11. **Imogen's structural asks.** One of Karen's worst acts is still an optional click: filming Edith, and the school-play post that tags the school. The Apology Video is still only on the Ratio'd ending. Both add content, so each would need its own offset. Her round 8 edits are already in, including the doorbell nameplate and Gary's "GARY IS FORMER MANAGEMENT." caption.
12. **Dex's other 11 line rewrites, and no Steam capsule set or trailer.** The tan-quip guardrail line is now "the face the tan was hiding." The other eleven rewrites are still the current strings. The clips for a capsule and a trailer now exist: the title scream, six knockouts, the plank escort, the GRWM flip, the Doorbell Cam parcel heist and the spray-tan peel.
13. **Steam Deck gaps.** Sensitivity Read is mouse-only, the verb bar and the Reality Lens button are `FOCUS_NONE`, and Manager Mode (the post-credits mode) is not built.
14. **GRWM has no in-phone captions.** The phone stills carry a live label, likes and comments. Karen's lines play in the dialogue box under the phone.
