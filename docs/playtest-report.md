# Playtest report: rounds 1–6

This report covers six rounds of critical persona playtests on Karen Saves the World, the playtime measurements against the under-an-hour target, and what is still wrong with the game, ranked. The per-critic reports and per-round plans live in the agent store (`internal/playtests/`); this file is the summary that ships with the code.

## Headline

- **Score:** the critic panel went from an average of 4.25/10 in round 1 to 7.0/10 in round 6. Round 4 brought in harsher critics on purpose, so the scale reset there (5.25), and the four of them have climbed from 5.25 to 6.25 to 7.0 since.
- **Playtime:** the critical path through the prologue, all five chapters and one ending takes **48:56** at a first-time reading pace on the round 6 build, down from 54:02 on the round 5 build. A realistic first run, with the exploring, misses and escort a new player does, models at **about 54–60 minutes**. A direct player lands inside the 45–55 minute aim; a typical first-timer who explores lands right at the hour, so there is no margin under the "under an hour" promise; see [Playtime](#playtime).
- **The biggest open problems** are the playtime margin, rooms that are still a hunt rather than a question, and the lack of a Steam capsule set and trailer. The full ranked list is at the end.

## Rounds and scores

| Round | Critics (persona) | Scores | Average | Build judged |
|---|---|---|---|---|
| 1 | Game designer turned marketer; anti-woke gaming streamer | 3.5, 5 | 4.25 | Original chapters 0–5 |
| 2 | Same two | 5.5, 7 | 6.25 | Round 1 fixes |
| 3 | Same two | 7, 8 | 7.5 | Round 2 fixes |
| 4 | New, harsher panel: clip-farm streamer, art director, comedy writer, hardcore gamer | 6, 4, 6.5, 4.5 | 5.25 | Round 3 fixes |
| 5 | Dex (shock YouTuber), Mags (Steam reviewer), Imogen (script editor), Rui (art director) | 6, 6.5, 6.5, 6 | 6.25 | Round 4 fixes |
| 6 | Same four | 7, 7, 7, 7 | 7.0 | Round 5 fixes (PR #8) |

The round 1–3 panel was too easy to please once the obvious problems were fixed, so round 4 swapped in critics whose job was to hate the game: a streamer who thought it was "a polite BBC sitcom in a Karen costume", an art director who said "Karen is camouflaged in her own game", and a hardcore gamer who called it "adult jokes at kids' difficulty". Rounds 5 and 6 kept a four-person panel covering edge and clips, Steam value, script and art.

Round 6 critics also scored what they expected after their own fixes: Imogen 8 for the script, Mags 7.5 at a $6.99 price, Rui and Dex about 8 if the payoff screens and Karen's default face were fixed. The round 6 work below targets those fixes, but **no critic has judged the round 6 build yet**.

### What each round changed

1. **Round 1:** scoring and grades for every chapter, shorter narration, debates rebuilt around readable tells, visible endings, the My Run share card.
2. **Round 2:** room puzzles with prerequisites, a second debate round, Chapter Select, Sensitivity Read rules, the Pile-On rhythm track, tuning.
3. **Round 3:** Settings (Relaxed Timers, streamer name), stuck hints, pre-empted debate moves, shorter outros, persistent debate damage, Karen Rank on the card.
4. **Round 4:** Karen v2 (ugly, smug, loud, a hot-pink HAZARD accent reserved for her), mood sprites, shout cut-ins, shrinking answer timers, escalating escorts, a punch-up pass that removed real brands and gave Karen the best lines, the museum "...Karens." reveal, CHAT DECIDES for streamers.
5. **Round 5:** chartreuse cardigan on every Karen, the purchased blue streak with its price tag, Get Ready With Karen, the outraged cut-in bust, per-boss hit captions, the K.O. beat, the raccoon plank escort, a 15% script cut, the Brayden museum case.
6. **Round 6 (this PR):**
   - **Gameplay:** the Escalation Ladder mouse exploit is closed. Wrong answers now flash "IT WAS: …". Three trick debate rounds are rewritten with fair tells, and the tests check every round's tell. Grievances are a visible n/12 collection. Pile-On runs on the audio clock with a rhythm offset slider. Rename on a pad is fairer.
   - **Script:** Imogen's 140-edit tightening pass and Dex's 24 meaner rewrites. Guardrail rewrites remove "Silence is violence" and turn the Diogenes training on Karen.
   - **Visuals:**
     - The payoff-screen collisions are fixed (placards, the Chronicle line, stingers, Rename, the cursor).
     - Debates get desaturated backgrounds, an Anton hit strip, a 280 px K.O. stamp with the HUD hidden, and the boss blasts off with a twinkle.
     - The escort freeze frame is clean, and the damage flush is skin-only.
     - Karen v3 has a sour face, a fake tan and a readable $199 price tag on the streak.
     - The title art has the screaming face, with a burning office tower instead of a church.
     - The share card leads with the outraged bust.
     - The GRWM journalling and Apology Video stills are regenerated within the guardrails.

### Guardrails held in every round

The satire lands on Karen, institutions, ideas, memes and performative behaviour (blue hair as a purchased costume, pin and lanyard collecting), never on protected groups or coded stand-ins. There are no real people or brands. Crime stays with petty raccoons. The church and the vicar stay warm. Every image is AI-generated and its prompt is logged in `art/PROMPTS.md`, which now also bans rainbows, flag colour sequences and pink-and-blue gradients.

## Playtime

### Method

A bot plays the exported Linux build fullscreen at first-time human pace (`KAREN_HUMAN=1`): it reads every line at 250 words per minute, waits 4–4.5 s before every decision, Looks at what it is about to use, and walks the critical path: every fix, every receipt it needs, one wrong debate answer per chapter, each mini-game played through. It does not explore optional hotspots, chase Grievances, lose debates or get escorted. Each chapter is launched directly at its start, so the numbers exclude the title screen, settings and Chapter Select. The round 5 build and the round 6 build ran on separate displays; the round 6 export predates the last Karen v3 art and a ten-line script fix, neither of which changes timing.

### Critical path per chapter

| Chapter | Round 5 build | Round 6 build | Change |
|---|---|---|---|
| Prologue: coffee shop, Escalation Ladder | 8:01 | 7:45 | −0:16 |
| 1: Town Hall, Rename Everything | 7:28 | 7:11 | −0:17 |
| 2: SynerGroup, Calendar Tetris | 8:35 | 8:19 | −0:16 |
| 3: St Agora, GRWM, Sensitivity Read | 10:14 | 9:33 | −0:41 |
| 4: The parish, Pile-On | 8:43 | 7:46 | −0:57 |
| 5: The Summit, Acknowledgements, one ending | 11:01 | 8:22 | −2:39 |
| **Total** | **54:02** | **48:56** | **−5:06** |

Chapter 5's time includes the ending, the epilogue and the share card. Its drop is the largest partly because Imogen's cuts hit the epilogue and endings hardest, and partly run-to-run noise: the Acknowledgements mini-game restarts its line on a miss. A first round 6 attempt was escorted out of the finale debate (the bot answers on the 5 s chapter 5 timer while two games were running) and had reached that point at about 8:25, which agrees with the clean rerun. Replaying each ending from the finale choice takes:

| Ending | Round 5 build | Round 6 build |
|---|---|---|
| Utopia | 2:08 | 1:46 |
| Ratio'd | 2:32 | 2:02 |
| Touch Grass | 2:08 | 1:34 |
| Manager of Reality | 2:01 | 1:26 |

### Realistic first run

The bot's critical path is a floor for a reader at 250 wpm. A real first-timer adds:

- **Exploring rooms:** six rooms with 9–12 Look hotspots and a Grievances counter that now asks for 12 gags. A player who Looks at most things and tries about eight extra gags spends about 1.5 minutes more per room (a Look costs about 6 s, a gag about 7 s), so **about 9 minutes** across the game. A player who ignores Grievances adds about half that.
- **Debate misses and one escort:** about 10 s per extra miss and about 40 s for an escort, **about 1.5 minutes**.
- **Reading speed:** a streamer reading aloud runs at about 150 wpm, not 250. That multiplies the reading share of the game (most of it) by about 1.6 and puts a streamed first run well past 75 minutes.

| Player | Estimate |
|---|---|
| Direct player, skips Grievances, few misses | about 54 minutes |
| Typical first-timer, explores, one escort | about 60 minutes |
| Streamer reading aloud | 75–85 minutes |

Mags reached the same answer by a different route on the round 5 build: "still around 55–58 minutes by my model… cut six more minutes."

### What would close the gap

Getting a typical first run to 55 minutes means cutting about 5 minutes. Reading is the main cost, so the lever is text, and the small trims are spent: after round 5's 15% cut and round 6's 140 edits, the remaining over-length exchanges (four-line debate wins, three- and four-line mini-game outros, six- and seven-line fix scenes) total about two minutes, and most of them end on a punchline that should stay. Real options are structural: one fewer fix per room (about 40 s each with its scene), shorter Chapter 3 (GRWM plus Sensitivity Read is the longest chapter), or two debate rounds instead of three in the prologue and chapter 1 (every debate has three today). These are scope calls for the owner, not polish.

## Remaining issues, ranked

1. **Playtime margin.** A typical first run models at about 60 minutes against a 45–55 aim and an under-an-hour promise. See above for the options.
2. **Rooms still ask "which verb on which hotspot", not a question.** Mags scores rooms 4.5/10. Each room should pose one problem the player reasons out, with the fixes as steps toward it. This is the biggest design gap left and the main refund risk for adventure players.
3. **No bespoke K.O. per boss.** Dex wants a wig flying off, an out-of-office autoreply, a kettle. The generic blast-off is better than the old blink but not clip-specific.
4. **Missing refund-bait set pieces.** Dex's Doorbell Cam and Excess Baggage pieces would give the game two more "you won't believe this game" clips. Not started.
5. **Old Karen art still in places.** The escort plank, the outraged mood sprite and the museum specimens still use the v2 face and bead lanyards. Rui will notice.
6. **No Steam capsule set.** The store page needs a header, capsules and a library hero built from the escort freeze frame and the screaming title art.
7. **Pile-On feed posts are the old, tamer text.** Dex's rewrites were longer than the rhythm lanes allow.
8. **GRWM has no in-phone captions.** The vertical-video gag would read faster with burned-in captions.
9. **Steam Deck gaps.** Sensitivity Read is still mouse-only, and Manager Mode (the post-credits mode) is not built.
10. **Credits placeholder (resolved).** The owner picked the studio name **Problematic Software**; the credits and README now use it.
11. **No trailer.** The clips exist (title scream, K.O. blast-off, plank escort, GRWM flip, the walk-out audience); nobody has cut them.
12. **The round 6 build is unjudged and unrecorded.** The fixes above have previews and one debate clip but no full re-recorded playthrough or critic round. A round 7 with the same panel would confirm whether 7.0 became 8.
