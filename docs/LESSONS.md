# Rootbound Heroes: Lessons, Dos and Don'ts

Read this before planning or building. Add a line whenever a mistake costs a rerun, a review round or a rollback. Format: what happened → the rule that prevents it.

## Project dos

- Quote a number only if it is sourced (`docs/research/*.md`), produced by `tools/econ_sim.py`, or tagged **[TARGET]** / **[TUNE]**.
- Keep every economy number in `tools/economy.json` (it moves to `src/shared/Config/Economy.json` at M1). The game and the simulator read the same file.
- After changing `economy.json`, run `python tools/econ_sim.py --test` and then `python tools/econ_sim.py 30 10`, and paste the new table into the GDD.
- Design every feature against Roblox's June 2026 ranking signals: bounce under 60 s and 61–180 s, play days, playtime (capped at 60 min a day), co-play days, spend days.
- Keep 2 custom combat buttons plus Jump on mobile. A new action must reuse Jump or Skill, or replace something.
- Show offers at the moment of need (out of Spore with a full bag, just missed a pity milestone), not on a timer.
- Heroes are original archetypes: a trope, colours and an attack style. Search every hero name for collisions before shipping.

## Project don'ts

- Don't copy, rename or lightly redraw real anime characters or their named techniques. This is fixed; don't reopen it.
- Don't fake near-misses on paid summons. The reveal escalates only to the rarity actually rolled.
- Don't show odds that can exceed 100% or go negative: luck is normalised (`odds()` in the simulator, `SummonOdds.luau` in the game).
- Don't add a reset loop (Rebirth or similar) without a rising cost.
- Don't let offline income beat active play. The target is about 25% of a day's active income, measured by the simulator.
- Don't edit synced `.luau` through Studio MCP (Rojo overwrites it).
- Don't spawn Opus subagents for research or review. Use conductor `spawn.ps1` (free tiers; agy-medium for reviewers).

## Mistakes and fixes (newest first)

| Date | What went wrong | Root cause | Rule now |
|---|---|---|---|
| 2026-12-20 | First Studio playtest: player fell into the void; Space did not jump | No M1 task owned the map; `Humanoid.Jump = true` is rewritten every frame by PlayerModule's ControlModule once our Sink context blocks its JumpAction | Every milestone lists its world geometry; jump with `Humanoid:ChangeState(Jumping)` when grounded. Test input in Studio with real key holds, not `Humanoid:Move` |
| 2026-12-20 | M1 review: Lane.getInitState sent Spore 25 instead of the real cap on join | `BindableEvent` handlers run deferred by default, so a module set up "on loaded" was not ready when Bootstrap queried it in the same frame | A getter that depends on per-player state set up by a signal initialises it on demand (idempotent init) |
| 2026-12-20 | M1 review: a `pcall` around RegisterCollisionGroup + SetCollidable skipped the second call when the group existed | One pcall wrapped two steps; the first throws if the group is already registered | Guard with `IsCollisionGroupRegistered`; never let one pcall hide a later required step |
| 2026-12-18 | Round 9 found specs for code that could never run in V1 (global announcements above any V1 rarity, rewarded video before the 2,000-visitor bar, an unused seed) | Features were kept after the numbers changed under them | When a number or limit changes, check which features it makes unreachable and cut them from V1 |
| 2026-12-18 | Round 9: hanging thorns could hit every heartbeat (instant loss) | Hit checks were written as conditions, not events | Every server hit check says how often it can fire (once per hazard per delve, or a cooldown) |
| 2026-12-18 | Round 10: the free FTUE Epic was skipped for fast players, and every boss swing was dropped | Grants keyed on a progress step that later steps jump past; a range check written for columns ran before the boss rule | A one-time grant gets its own saved flag; order validation rules by entry type and test negative indices |
| 2026-12-18 | Round 10: regrown columns reset to 0.25 HP on every hit | A lazy check (`now − cutAt ≥ 20`) stayed true after it fired | A lazy state change must clear its own trigger the first time it runs |
| 2026-12-18 | Round 10: modules early in the load order were asked to call later ones (InitState, first-bank Gems, offers) | Ownership was assigned by topic, not by the require order | Early modules fire signals; Bootstrap wires later modules to them |
| 2026-12-18 | Round 11: a teleport into the Mega-Pod lane at x = 1 m would exit at once, and the zone lookup was off by one at 100 m | Grace rules were written only for the hub teleport; a formula on depth d was mixed with 1-based indices | Every teleport gets the same grace; a formula states which unit it takes, and Parity checks boundary values |
| 2026-12-18 | Round 11: a self-test was specified that the config would fail on day 1 | The check was written without opening the JSON it checks | Before specifying a key-parity check, diff the actual keys |
| 2026-12-18 | Round 12: the simulator gave 300 Gems and 2 summons at second 0, so every milestone was 10–30% early (sim v7 → v8) | The sim's day-1 loop was never checked against the FTUE rules written later | When a design rule changes what a player gets, grep the simulator for the same grant |
| 2026-12-18 | Round 12: a patch to the sim reused the name `first`, which already held the first-upgrade time, and the first upgrade jumped to 9 hours | Added a local without reading the function's other variables | Read the whole function before adding a name; sanity-check the first line of sim output |
| 2026-12-18 | Round 12: Auto-Delve's 'only the server moves retreat to off on bank' contradicted 'banks and repeats' | A state machine written as prose in two places | Write state machines as from → to with the event, in one place |
| 2026-12-18 | Round 13: a fix in round 12 (`LastKeepLootBag`) left a hole (Rebirth did not clear it), and a rejection note cited a rule that round 12 removed | New saved fields were added without listing every reset; the 11 log was not updated with the rule | When adding a saved field, list every event that resets it; when removing a rule, grep the rejection tables too |
| 2026-12-18 | Round 13: a single `offer` key could hold only one card when two fired together | One-shot keys were used for things that can queue | Anything that can happen twice at once is a list, not a key |
| 2026-12-18 | Round 14: a round-13 fix (save after the Dojo payout) was not needed and doubled join writes | Accepted a reviewer's crash story without checking that both values live in one saved table | Before adding a save for crash safety, check whether the values already roll back together |
| 2026-12-18 | Round 14: one DataStore key read by every server needed a throughput check | Scale was checked per server (request budget), not per key | For any key every server reads, multiply servers × size × rate and compare with the per-key limit |
| 2026-12-18 | Round 15: five reviewers flagged the same stale poll numbers left in 11 and a CUJ | Round 14 changed a number in 08 and economy.json but grepped only for the old wording, not the old values | After changing a number, grep its old value and its derived values (10 min lead, 5-min poll) across all docs |
| 2026-12-18 | Round 16: the Mega-Pod grief rules added in round 14 (backward drop, 5 s cooldown) were cut again for one progress rule | Each reviewer's edge case got its own rule and key | Before adding a rule for an edge case, check whether an existing rule already covers it with a wider threshold |
| 2026-12-18 | A fresh Opus review found a policy hole (Robux Gems feed the gacha for restricted players) and a sim blind spot (casual players) that 16 edge-case rounds missed | Gemini rounds were told to find build gaps, so nobody re-checked policy or ran the sim at other play times | Every few rounds, run one review at a higher altitude (policy, fun, scope, sim assumptions), and run the sim at 10/20/60 min a day |
| 2026-12-18 | Adding heroes doubled offline income (0.21× → 0.44×) | More distinct heroes fill the Dojo slots, and the Dojo rate was tuned for the old roster | Any roster or Dojo change: rerun the sim and check offline ÷ active before quoting numbers |
| 2026-12-18 | Deferring M5 broke the M1–M4 build: earlier modules require `LiveOps` and `MegaPod` | The scope cut moved milestones without checking the require chain | When a module moves to a later milestone, check who requires it and leave a stub in the earlier one |
| 2026-12-18 | A reviewer's "fairer" Dojo pool broke the offline-income rule for casual players | The fix was checked only at 60 min a day | Run every economy fix at 10, 20 and 60 min a day before adopting it |
| 2026-12-18 | The author worried the game could drift into a generic Roblox grass sim | The edge (risk, depth, retreat, boss) was never written down as a rule | Keep the 8 guardrails in 00; every review round checks them |
| 2026-12-18 | The simulator gave different results from run to run with fixed seeds, so sim v6 numbers could not be reproduced | `add_hero` fell back to the global `random` when no rng was passed (FTUE Epic, day-7 hero) | Never use the module-level `random` in the simulator; run it twice and `cmp` the output before saving results (sim v7) |
| 2026-12-18 | Round 8: a formula line was duplicated by an edit, so Auto-Delve would pay 0.25× | A replace added the new factors to line 1 while line 2 already held them | After editing a formula block, re-read the whole block, not only the replaced line |
| 2026-12-18 | Round 7: every teleport (bank, Recall, Mega-Pod) could be undone by the client's old position, and the Keep Loot Robux choice was a remote | Movement rules were written for walking only; purchases were listed with gameplay remotes | For each server-side position rule, also write what happens on teleport; every Robux grant goes only through `ProcessReceipt` |
| 2026-12-18 | Round 6 found that bosses could be hit from anywhere and players could walk past uncut vines | The position model checked only an upper bound and never tied movement to vine HP | For every server check, write both bounds and what blocks movement; ask "what can a client at x = 0 do?" |
| 2026-12-18 | Round 6: the build plan said weeks 1–6 code was in M5 while the GDD had narrowed it to weeks 1–2 | Edited the GDD without re-reading the design draft | After a scope change, grep every doc for the old scope |
| 2026-12-18 | Round 5: 6 of 7 reviewers found no unit for distance (metres vs studs) and that the server tracked only the deepest x | Mechanics were written per feature without a shared coordinate model | Define units and the server position model once (02 Units, Server checks) before writing features that use them |
| 2026-12-18 | Telemetry design broke AnalyticsService limits (3 fields, 8,000 combinations) | Designed events without reading the service limits already in the research | Check platform limits in the research before designing against a service |
| 2026-12-18 | 6 of 7 round-4 reviewers found pass numbers in 04 that no saved sim file contained | Ran variants in the terminal and typed results into the doc | Every number quoted from the sim must be in the saved results file; run variants with `> results.txt` |
| 2026-12-18 | Round 4 found ~20 gameplay numbers only in prose (hazards, Ultimates, Mega-Pod) | Wrote mechanics as text first and never moved values to economy.json | Write the number into economy.json first, then quote it |
| 2026-12-18 | Adding duplicate merging cut offline income from 0.28 to 0.04 of active income | The sim used rarity as hero identity, so all Rares merged into one hero and the Dojo had almost no heroes left | Model real identities (roster per rarity) before tuning anything that counts heroes; rerun the offline share after any hero change |
| 2026-12-18 | 4 of 7 round-3 reviewers found the hero formula multiplied the whole damage by hero mods, and 01 said heroes attack on their own | The doc formula was written by hand, not copied from the sim; the "visual only" decision was never written down | Write each formula once in 02 in the sim's exact shape; state what is visual |
| 2026-12-18 | The receipt flow would time out most purchases | Waited for ProfileStore's periodic auto-save without calling `Profile:Save()` | After granting, call `Profile:Save()` and then wait for `LastSavedData` |
| 2026-12-18 | Research workers sat stalled for many minutes | OpenCode free quota ran out; agy waits on a folder-trust prompt at start | Run a watchdog every 2 min: press Enter on trust prompts, respawn on another model on quota errors |
| 2026-12-18 | The tuner reported good pacing, but the real config gave a 12-min zone 2 boss | `econ_sim.py` copied cost constants into a dict when the script loaded; tuning changed `E` but costs never changed | Read config values live inside functions; never cache config at import |
| 2026-12-18 | 7 of 7 round-2 reviewers found the brief's formulas did not match the simulator | Values were tuned in a scratch script and typed into the brief without saving them to the sim | One shared `economy.json`; the brief quotes only numbers produced from it |
| 2026-12-18 | Luck ×20 made odds total 131% (a policy violation) | Luck multiplied Legendary+ chances with no normalisation; Sol's RNG formula was misquoted (its potions add, they don't multiply) | Normalise weights; luck = (1 + rebirth + potion + server) × pass × VIP; cap 10; self-test checks the sum |
| 2026-12-18 | The revenue model was wrong by 2–4× | Multiplied a **daily** payer rate by a **12-month** revenue-per-payer figure | Check the time base of every rate before multiplying |
| 2026-12-18 | The bot rebirthed every 2 minutes | Rebirth had no cost and gave a ×3 multiplier | Additive +0.5 per Rebirth, cost ×7 each (current economy.json; earlier note said 7.5–9.5) |
| 2026-12-18 | Offline Dojo income was 2.4× a day of active play | Unlimited idle heroes × a coin rate tied to depth | Dojo capped at 6 slots; rate tuned to a ~25% offline share |
| 2026-12-18 | The first concept pitched grass cutting as the hook | Assumed GrassChopper's appeal transfers; research showed Roblox grass games peak at 182–7K concurrent | Research demand on Roblox itself before choosing a hook |

## Tooling notes

- Conductor workers exit with code 1 after closing their own pane (`hc kill`); this is normal. Check that the report file exists.
- "blocked (permission/auth)" alerts at worker start usually clear on their own; read the pane (`hc read <id>`) before acting.
- Worker shells run bash, while task `# Check` lines are PowerShell; write checks that run in both or call `powershell -Command` explicitly.
- Python search-and-replace edits must `assert old in text` so a missed match fails loudly.
| 2026-12-18 | conductor/product.md and workflow.md were 13 h stale; no final design copy existed | Each round touched only the GDD | After each round, update conductor/*.md and copy design_draft.md to docs/designs/ in the same commit |
| 2026-12-18 | 20 Gemini rounds missed that the Recall hold was a near-free ride home | Same-model reviewers checked text consistency, never played the loop with a bot | Before locking, have a different model run the sim with each player shortcut (Recall, Auto, Dojo joins) |
| 2026-12-18 | A worker spawn opened in the main pane | The spawn was interrupted mid-run by an incoming message | Spawn workers one per call or check `hc ls` placement right after spawning |
| 2026-12-18 | A reviewer's "60 s purchase rule" fix nearly blocked Keep Loot and offers for every new player's first minute | An old forum quote was applied to developer products; the rule is for Limiteds only | Before adopting any platform-rule fix, open the official page and check the rule's scope |
| 2026-12-18 | An outside model found 8 real bugs after 21 rounds, several already flagged inside our own build-refs | The references were collected but never cross-checked against the GDD | After collecting references, grep the GDD for every API they correct and fix it in the same commit |
| 2026-12-18 | Names were picked one at a time over 21 rounds (Coins next to Spore and Heartroot) | No naming rule existed | New names follow GDD 14's two registers and 5 rules; code keys never change, display strings live in Strings.luau |
| 2026-12-18 | The optimization worker stated 4 limits as documented (Highlight cap 255, unreliable payload 1,000 B, park-not-reparent, and Selene flagging `wait()`) | Worker reports mix docs with forum lore | Before a limit goes into the GDD, open the cited page or run the tool; 3 of the 4 were not on the page and Selene did not flag `wait()` |
| 2026-12-18 | Fixes logged as adopted in 11 (vine clusters, retreat swing) were never applied to the design, 09 or the M1 track | A fix was edited into one file and logged, without a search for every other place that states the old rule | After any rule change, grep the old wording across `docs/`, `design_draft.md` and `conductor/`, and fix every hit before logging it as adopted |
| 2026-12-18 | M1 Bootstrap listed modules that only exist in M2–M4, and several features had no milestone | The design was written as a finished system, and the tracks were never checked line by line against it | For every module and feature in the design, name the milestone that builds it; a module only loads from that milestone |
| 2026-12-20 | Side-view camera sits at +z: never place dressing between the lane and the camera (z > ~2). Arches/gates go in the back plane only. | Hub arch and boss gate front pillars filled the screen on the A06. |
| 2026-12-20 | Never let two parts share a visible face: skirts topped at y = 0 z-fought the floor top; overlapping zone backdrops at one z flickered. Keep a gap (skirt top y = -2, backdrop stagger 0.35 studs). | Owner saw glitching textures. |
| 2026-12-20 | Side camera: smooth X (rate 8) and keep the lead on the last walking side (slow 1.2/s turn); a lead that drops to 0 on every stop slides the view 6 studs at each vine = motion sickness. | Owner reported motion sickness. |
