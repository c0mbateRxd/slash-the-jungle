# 11 · Risks and Rejected Alternatives

> **Author override 2026-12-23:** heroes are full-size anime-parody units (recognizable archetypes, spinoff names, config-driven). See [docs/designs/anime-roster.md](../designs/anime-roster.md). Any original-character, no-anime or chibi rule below is superseded.


Part of the [GDD master](00-master.md). Mistakes made while designing are logged in [docs/LESSONS.md](../LESSONS.md).

## Top risks (ranked by the chance × damage of each)

| # | Risk | Evidence | Mitigation | Signal to watch |
|---|---|---|---|---|
| 1 | The side view reads as cheap; players leave in the first minute | Roblox players expect 3D; APL proves a 2D side view can work (1.53M peak) but in pixel art | First cut in under 3 s; big slashes and numbers; thumbnail tests | `ftue_step` 1 → 2 drop-off; bounce < 60 s |
| 2 | Content runs out | Rebirth 5 at about day 6–7 (sim); droughts killed interest in PS99 and GAG | Weekly Saturday content as config rows | D8–28 play days |
| 3 | The hero layer is "another gacha game" | Anime gacha is crowded (AV, ALS, Defenders, APL) | Active control is the difference; slam and boss weak points reward skill | `is_auto` share; session length |
| 4 | Saved-economy imbalance | DevForum "Liftoff" case: D1 10% and an unfixable economy once data was saved | Values in `economy.json`, the simulator, `SchemaVersion` with additive keys only | Rebirth timing against the simulator |
| 5 | Paid random items violation | Roblox's 26 May 2026 rules | Single `SummonOdds` module; live odds; restricted-market check; self-test | moderator notes |
| 6 | Copyright claim | Anime Adventures, AFS X, Anime Rangers X removals | Archetype heroes, name search before shipping | none should arrive |
| 7 | Purchase loss or data loss | Grow a Garden buyer complaints | ProfileStore with a PurchaseId cache (50), an immediate save and a 15 s wait for it | `receipt` telemetry |
| 8 | Mobile frame drops in crowded events | 12 players × 4 heroes in the hub | Level-of-detail limits above 16.6 ms frames (09 Performance); pooling | frame-time telemetry |
| 9 | Exploits on cuts | GrassChopper attack-rate exploit | Server-side vine HP, batch checks, rejection counters | `cut_reject` |
| 10 | Solo-dev burnout on a weekly cadence | GAG has 12 devs; SAB has about 12 | Config-only content; conductor workers build | missed Saturdays |

## Rejected alternatives

| Alternative | Rejected because |
|---|---|
| Renamed real anime characters (the AV / APL / Jujutsu Shenanigans approach) | Copying specific characters is a line this project will not cross; documented removals; repeat-infringer bans risk the whole account. Archetype heroes keep the trope appeal |
| Grass cutting as the hook (GAME_BRIEF) | Roblox grass games peak at 182–7,013 concurrent players |
| Concept B, the reef dive | low-gravity mobile controls are the riskiest feel; fish collections earn less than heroes |
| Concept C, theft and PvP | 2–3× the code, exploit surface, reads as a Steal a Brainrot copy |
| Sprouts as the collection | heroes lead the 2026 charts; one collection system means fewer menus |
| A pure AFK auto-battler like APL | APL's top complaint is "AFK slop"; ranking caps playtime at 60 min. Auto-Delve at 50% instead |
| Multiplicative ×3 Rebirth | the simulator showed a rebirth every 2 minutes |
| Unlimited Dojo | offline income was 2.4× active income in the simulator |
| A free Recall teleport | it cancels the regrowth tension |
| Slam by thumbstick-down | misfires on phones; slam = jump in the air |
| Trading at launch | duplication and scam risk (SAB needed a Trade Machine); APL's P2W backlash came from trading |
| Old `PlayerModule:GetMoveVector()` | removed in mid-2027 when the Input Action System becomes mandatory |
| Near-miss reveal sounds on paid summons | misleads minors about odds; this project will not use it |
| Timed purchase pop-ups | players ask Roblox for a mute after prompts every 30 s; offers appear at decision points instead |

## Rejected in round 3 (reviewer proposals not taken)

| Proposal | Rejected because |
|---|---|
| Cut Awakening stars from V1 (zoom-out) | duplicate merging is the standard in the hero games we copy (AV, APL) and it removes duplicate menus; the simulator now models it |
| Defer traits and Trait Scrolls (zoom-out) | traits are a proven repeat purchase (AV's reroll model); V1 traits were simplified to one number each instead |
| Cut the `LiveOps/Schedule` poller (zoom-out) | Admin Abuse events without republishing are part of the weekly cadence; it is one `pcall`ed read every 10 min |
| Starter Pack at the first bank instead of the zone 1 boss (inventive) | a reward moment converts better than an interruption at minute 2, and the boss at ~17 min (sim v8) still lands inside the first session |
| Auto-Delve fuelled by active play (inventive) | adds a timer and HUD state; the flat 50% rate is simpler and measured by `is_auto` |

## Rejected in round 4

| Proposal | Rejected because |
|---|---|
| Turn luck above the cap into extra pity ticks (inventive) | adds hidden odds logic that must also be disclosed; greying out potions at the cap is simpler and honest |
| Floor Dojo depth at 10 m after Rebirth (design) | `ColumnCoins(10)` is tiny either way; the confirm screen already warns |
| Server-run Auto-Delve in `Lane.luau` (round 3 readiness) | the client autopilot reuses all `CutBatch` checks; the server only switches the coin rate |
| Quests in V1 | no design existed and 4 reviewers flagged the gap; cut until a Saturday update designs them |

## Rejected in round 5

| Proposal | Rejected because |
|---|---|
| Queue lost global announcements in a MemoryStoreQueue (inventive) | the in-server message always shows; a skipped global message costs nothing |
| Replace the MemoryStore lock with a local debounce (zoom-out) | a local debounce does not limit publishes across thousands of servers |
| Dash without moving the player (zoom-out) | the dash is the fun of 2 heroes; one allowed jump of `serverX` is a single rule |
| Keep only 2 offer triggers (zoom-out) | the other 2 are inline cards in screens that already exist, limited to once per session or day |
| Defer the Mega-Pod (zoom-out) | co-play days are a ranking signal; the friend bonus alone does not create shared play |

## Rejected in round 6

| Proposal | Rejected because |
|---|---|
| Share the crit random seed so the client predicts server damage (inventive) | `LaneDelta` already returns damage and crit per column; a shared seed tells the client future crits |

## Rejected in round 7

| Proposal | Rejected because |
|---|---|
| `PendingTrait = {uid = 0, trait = ""}` instead of `false` (structural) | `false` is a valid non-nil default for `Reconcile`, and `if PendingTrait then` reads more plainly than checking `uid ~= 0` |
| Replace every `tools/economy.json` mention in the GDD with the M1 path (structural) | before M1 the file really is in `tools/`; 09 already notes the move |
| Lengthen the Mega-Pod to 120 s (design) | scaling hits per column with player count fixes small servers without making full servers wait longer |
| Client predicts thorn waves from the delve seed (round 6) | server-sent `Hazard` warnings cannot drift; the seed is kept only for static pod and hanging-thorn positions |

## Rejected in round 8

| Proposal | Rejected because |
|---|---|
| Disable ProfileStore's own `BindToClose` and wait for receipts on shutdown (design) | the grant and its PurchaseId are saved together, so ending the session mid-receipt is safe either way; the wait rule is removed instead |
| Clamp hidden-player check by `z < 20` (zoomout) | the rule is stated as "outside the Mega-Pod lane", which needs no new number |
| Separate `LogOfferView` and `FtueStep` remotes (details, zoomout) | one rate-limited `ClientEvent {kind, value}` covers both |

## Rejected or narrowed in round 9

| Proposal | Decision |
|---|---|
| Delete `OfferRules.luau` and inline the checks in `Hud` (zoomout) | kept: a pure shared module lets the server self-test cover the offer rules without a client |
| Global announcements with a MemoryStore lock (from round 3) | moved out of V1: no V1 summon reaches 1 in 100M, so the code would never run |
| Rewarded-video Keep Loot (from round 2) | moved out of V1: Roblox ads need 2,000 monthly visitors, which a new game does not have at launch |
| Delve seed for pods and hanging thorns (round 7) | removed: both sit at fixed positions, so nothing used the seed |

## Rejected or narrowed in round 10

| Proposal | Decision |
|---|---|
| Move boss HP and the weak-point clock from `Lane` into `Combat` (structural) | kept in `Lane`: one writer for lane state (round 8); the offer triggers moved to `Economy` instead, through `Lane` signals |
| Slam take-off delay in `Input` (design) | not needed: Slam is a new Jump press while in Freefall, and the first press happens on the ground |
| Separate `regrown` skip for the client only (comprehension) | the server also skips regrown columns while Auto is on, so a modified client gains nothing |

## Rejected or narrowed in round 11

| Proposal | Decision |
|---|---|
| Delete `OfferRules.luau` (zoomout, again) | kept (round 9 reason); its rules now name `ctx` (round 12 removed the 5-min gap) |
| A separate `ClientNotice` remote for one-shot messages (structural) | `State` marks `recall` and `offer` as one-shot keys instead; no new remote |
| Per-hero palette hexes and hair shapes in the GDD (readiness) | left to the M3 art pass inside the 12 budget (≤ 20 parts, rarity colour as accent); they change no rule or number |

## Rejected or narrowed in round 12

| Proposal | Decision |
|---|---|
| Split `Lane` into `MovementClamp`/`LaneMovement` and `LaneCombat` (inventive, structural) | kept as one module: one writer for `serverX` (rounds 8, 10); `Lane` now fires signals and other modules call its setters |
| `MessagingService` push when the schedule changes (inventive) | not needed: events are written ≥ 15 min ahead, and the 10-min poll with jitter is enough |
| One active event only, no `minPlaceVersion` (zoomout) | kept: the overlap math is three lines, and `minPlaceVersion` stops old servers from running new event code |
| Reject hazard immunity after 1.2 s airborne (inventive) | not added: the stakes (4 s Spore, ≤ 15 Gems a pod) are an accepted risk (02) |
| Set `StarterPack.shownUtc` when the server sends the offer (design) | kept on `offer_view`: a player who disconnects before seeing it should still get the full 24 h |
| Hold the player in the hub while a Keep Loot bag is pending (round 11) | replaced: `LastKeepLootBag` lets a late receipt pay after a decline, so nothing blocks movement or Rebirth |

## Rejected or narrowed in round 13

| Proposal | Decision |
|---|---|
| A `ClientEvent` kind for "join card closed" (comprehension) | not needed: the server sends the pending reveal right after `InitState` and the client holds it until the card closes |
| `MegaPodAction {action = "carry"}` with a button (from round 10) | replaced: the server assigns the carrier by distance, so the HUD keeps 3 buttons |
| Fixed `StarterCharacter` rig (comprehension) | players keep their avatars; R15 with default scales plus a computed `HipHeight` gives the fixed root height |

## Rejected or narrowed in round 14

| Proposal | Decision |
|---|---|
| Drop `offer_buy` attribution (zoomout) | kept: it is the only way to see which offer card sells, and it costs one table in `Economy` |
| Drop the empty `MIGRATIONS` list (zoomout) | kept: one line now saves a schema change later from being written in a hurry |
| Save the profile right after the Dojo payout (round 13) | removed: Coins and `LastOnline` roll back together, so the extra save only added DataStore writes |
| `LastKeepLootBag` = 0 on an empty out-of-Spore (zoomout) | not done: a late receipt should still pay the bag the player bought, so an empty run leaves the older bag |

## Rejected or narrowed in round 15

| Proposal | Decision |
|---|---|
| Start jitter 300 s for the publish read wave (design) | not done: 8,000 servers × 2 KB in 2 min is about 8 MB a minute, under the per-key limit (UNVERIFIED, M5) |
| Replace the receipt save coalescer with a save queue (design) | not done: the coalescer already queues one save; only FIFO eviction of `PurchaseIdCache` was added |
| Remove Autopilot's stop-and-jump under hanging thorns (zoomout) | kept and moved into 01: without it, Auto-Delve turns itself off in Zone 2 |

## Rejected or narrowed in round 16

| Proposal | Decision |
|---|---|
| Escalating Mega-Pod re-grab penalties (inventive) | replaced by the simpler zoomout rule: one progress check, one 3 s cooldown |
| Refresh the schedule on an unknown code (inventive) | not done: codes are written 15 min ahead like events |
| Fail receipts at 7.5 s (inventive) | not done: the M1 ProfileStore check comes first |
| Playtime Gems while Auto-Delve runs (inventive) | decided 2026-12-18: none (`auto_delve.gems_per_min` 0). The sim counts active play only, so its Gem pacing stays valid, and Auto ships after the soft launch anyway |

## Fresh Opus review (2026-12-18), compared with rounds 3–16

Full report: `reviews/opus-fresh/findings.md`. Adopted: restricted-market Robux products no longer add Gems or luck (policy), the Dojo cap of half the last session's bank (sim v9: casual players were getting 0.72×–1.46× offline income), the FTUE Spore-warning time, three one-time hints (jump, Skill, boss), Keep Loot before Starter on one return, no Recall hold with a wave under 2.5 s away, the Secret announcement rule and the AV comparison, and track-file counts. Rejected: the missing `ui-2026-12.md` claim (the file exists). Left for the author: V1 scope cut, roster [3,2,3,2,1], VIP and Mega-Pod reward size, Rebirth unlocks, first-minute pacing, Auto-Delve Gems, payer-rate scenarios.

## Author decisions on the Opus items (2026-12-18)

The author's rule: change nothing that breaks the economy maths, Roblox's terms, or revenue.

| Item | Decision |
|---|---|
| V1 scope | soft launch M1–M4 first; Mega-Pod, Auto-Delve, the LiveOps reader, Blood Bloom and darkness follow as Saturday updates (00). No sim number or Robux product is removed |
| Roster | [3, 2, 3, 2, 1] with Kaida Emberfang, Juro Galeblade and Mirelle Starweaver; the Starter Pack hero is Kaida. `dojo_rate` 0.003 → 0.0015 keeps offline income at 0.24× (sim v10) |
| VIP | 150 Gems a day (was 500), which protects Crystal sales; VIP now speeds Rebirth 5 by 8% instead of 14% (superseded: VIP luck ×1.5 in sim v11 gives −14%, below) |
| Mega-Pod reward | 20 Gems, 2 Trait Scrolls and +25% server luck for 5 min, so Server Luck keeps selling |
| Days 2–7 | one cosmetic unlock per Rebirth (no number changes) |
| First minute | no cost change (it would move every milestone); instead each Blade level visibly grows the blade glow and the damage numbers (12) |
| Auto-Delve Gems | none |

## Rejected or narrowed in round 18

| Proposal | Decision |
|---|---|
| `trait_roll` and `daily_shop_buy` analytics events (details) | not now: the 16-event set is kept for the soft launch; Creator Analytics economy events can be added with M5 |
| Start jitter 300 s (design, again) | not done: the per-key limit is checked in M5 first (round 15 numbers) |
| Trim `Lane` internals from design_draft #13 (zoomout, round 17) | kept: the builder reads #13 as the checklist |

## Rejected or narrowed in round 19

| Proposal | Decision |
|---|---|
| `DojoCapBank` pooled cap (design, inventive) | tried and reverted: carry-over let 10-min-a-day players reach 1.19× offline at p90 (guardrail 7); instead a session that banks nothing leaves `LastSessionBanked` unchanged |
| Sim drain off-by-one at d = 100 (zoomout) | not a bug: the sim's d is 0-based, so `d // 100` equals `zoneAt(d + 1) − 1` |
| Player attributes for other players' hero proxies (design) | narrowed: the Rebirth banner is local-only; proxies and chat tags read public attributes `LeadHeroId`, `Rebirths`, `IsVip` set by `Economy` |

## Rejected or narrowed in round 20

All 7 reviewers checked the 8 GrassChopper-edge guardrails in 00: all hold.

| Proposal | Decision |
|---|---|
| Deep Lungs card on 2 losses instead of 3 near-equal runs (zoomout) | kept: the depth rule targets players who keep failing at one wall, the moment the pass helps |
| Soft pull instead of the 6 m snap (inventive) | not now: the M1 lag test decides (Opus review) |
| MemoryStore cache in front of `LiveOps/Schedule` (inventive) | deferred to M5, only if the per-key limit check fails |
| `laneProfile` table instead of `inMegaPod` branches in `Lane` (inventive) | not done (round 12: one writer of `serverX`); M5 may adopt it |

## Final review (round 21): fresh Opus 5.5, 7 Gemini, OpenCode Zen (Hy, DeepSeek, MiMo), OpenRouter (Nemotron Ultra, Lightning)

Adopted: Recall becomes a red-Spore rescue only (Opus B1: a full-bag 2.5 s hold let a bot reach Rebirth 5 in 169 min instead of 366; no economy number changes, the sim bot already walks home); FTUE steps renumbered by real time; `DojoCapLeft` so joins without a bank cannot repeat the payout; full odds display rules for summons and traits; M5 strictly after the gate with zone 3 rows in week 1; funnel, thumbnails, telemetry and Codes in M4; Starter Pack repeat-buy guard; Tier 3 labelled ×49; `LastKeepLootBag` survives Rebirth; `UltimateCharge` owner; Input Action System property type; DataStore limits from the Roblox page.

| Proposal | Decision |
|---|---|
| Keep the Recall hold and retune every cost (Opus B1 option B) | rejected: changes many economy numbers and keeps a near-free ride home |
| Free summons assumed 1 a day instead of 2 (Opus m3) | rejected: the plan targets 2–3 sessions a day; changing it moves every hero timing |
| Thorn waves from 25 m (Opus m4) | rejected: aerial pods from 10 m teach jumping in the first minute |
| Defer the Ultimate dash; 2 Rebirth cosmetics (Opus m6) | rejected: no new evidence beyond round 5; cosmetics are cheap and carry the Rebirth reward |
| Bag-loss rate in the sim (Hy B1) | narrowed: the tables are labelled perfect-play and the gate reads the out-of-Spore share instead; a loss rate would be a guess until telemetry |
| Build M5 before launch with flags off (Hy B2) | rejected: the author chose M5 after the D1 gate; zone 3 ships as data in week 1, darkness follows with M5 |
| Lower the Dojo cap to 0.35 (Hy m7) | rejected: guardrail 7 allows 0.5 for casual players; documented instead |
| Auto-Delve split, daily cap, hazard tiers (Ultra 1, 10) | deferred: M5 adds an Auto bot to the sim first (Opus M6) |
| RTT-adaptive slack, MegaPod opt-in carry, MemoryStore shards (Ultra 2, 4, 5) | rejected: the M1 lag test decides slack; Mega-Pod is M5; 50K CCU is about 4,200 servers × 2 KB per 10 min ≈ 0.9 MB a minute, far under 25 MB |
| Price and pass changes: Lucky split, VIP ×1.5, Daily Shop Epic 300 Gems, storage 200 (Ultra 7–9, 12) | rejected: author rule, no economy changes in the final review; revisit with soft-launch data |
| `delve_end.zone` off by one (DeepSeek 5) | not a bug: `ceil(runMaxX)` is the column index, and column 100 spans 99–100 m in zone 1 |

## Economy proposals re-tested on merit after the final review (sim v11)

| Proposal | Sim or maths | Decision |
|---|---|---|
| VIP luck ×1.2 → ×1.5 at 299 R$ (Nemotron Ultra, narrowed) | VIP Rebirth 5 335.6 → 316.0 min (−14%); all three passes 200.3 → 191.3 | ADOPTED: fixes the weakest pass at no price change |
| VIP + 10% coins at 399 R$ | 301.6 min; all three 182.6 (about day 3 for payers) | rejected: price rise and faster content burn for payers |
| Lucky ×1.5 at 199 R$ | 330.8 vs 323.6 for ×2 at 449 | rejected: Lucky sells rarer heroes (Mythic 0.55% → 1.04%), and a cheaper price is a guess until soft-launch sales data |
| Dojo cap 0.5 → 0.35 | 10 min a day: Rebirth 5 226 → 246 min | rejected: slows the casual players retention depends on |
| Free summons 2 → 1 a day | Rebirth 5 366 → 363, zone 2 boss 105.5 → 109 | no change: within noise |
| Daily Shop Epic 800 → 300 Gems | a chosen Epic costs about 500 Gems by summoning (20% Epic, 2 Epics, 50 a pull) | rejected: 300 would undercut summons |
| Shiny Secret announcements never fire | the threshold is 1 in 1M; every Secret (1 in 10,000) is announced | not a bug |

## External review (Gemini, high effort, 2026-12-18)

Adopted (all 8 bugs verified against the repo and build-refs): retreat swing direction, `UseJumpPower = false`, `MaxPlayers` out of Rojo, analytics field values as strings, FTUE numbering in 09, sim first-kill per zone, volume-tween ducking, live `PriceInRobux`, thumbstick snap. Also adopted: Motor6D rig with 3 clips, 3-part vine clusters, parallax layers, hub archway, leaderboards and Dojo mat, a 150 m cosmetic landmark, `Highlight` on rare proxy leads, the friend bonus in M4, and two ad test waves.

| Proposal | Decision |
|---|---|
| 50-Gem reward at the 150 m landmark | narrowed: cosmetic title only, so no economy number changes |
| `.claudeignore` | replaced: not a Claude Code feature; `conductor/workflow.md` tells builders which files not to read |
| Install selene | ADOPTED by the author 2026-12-18: Selene 0.33.0 installed, `selene src` is part of every worker check |
| Scores (8.1 / 6.0) | noted, not adopted: opinion, not measurement |

## Naming, skills and optimization (2026-12-18)

- **Naming (14):** two registers (anime heroes, botanical jungle), recipes for 13 kinds of name, a word bank, a banned list and a 7-step checklist. The soft currency shows as **Amber**; its code key stays `coins`. Research: 22 Roblox games and fantasy naming systems (`docs/research/naming/`).
- **Skills:** installed systematic-debugging and verification-before-completion (obra/superpowers, MIT) and the Karpathy rules. Roblox tools are planned per milestone in `docs/process/skills.md` (later trimmed: outside tools are added only for a real snag; see the second external review below). Each is read before install.
- **Optimization (15):** 24 rules and 11 budgets, with a perf check added to every track. The worker report's Highlight cap, unreliable-payload cap and park-not-reparent claims were not on the cited pages, so they are marked UNVERIFIED and our limits sit well below them. Selene does not flag `wait()`, so a grep check was added.

## Second external review (Gemini, high effort, 2026-12-18)

All 8 findings were checked against the repo and adopted: `Workspace.PlayerScriptsUseInputActionSystem` (the design said `Players.`); design item 22, 09 and the M1 track updated to 3-Part vine clusters and retreat swinging (they still described 1 part per column and +x only); the stale "no linting" line removed; the M3 perf check moved off the Mega-Pod, which ships in M5; vines never collide, and one invisible barrier part at the front living column blocks the player (02 and 15 rule 7 had disagreed); the grep regex uses POSIX `[:alnum:]` (Lua's `%w` gave false matches on `respawn(`), tested; `TextScaled` only on variable-length labels (06); the `coins2x` pass displays as 2× Amber; naming hard rule 3 applies within one rarity; the zone 5 boss is Heartroot Prime (Ancient is a trait); Lighting style is set by hand on the M1 Studio checklist. Tooling trimmed: by default only the built-in Studio MCP, Selene, the two skills and build-refs; outside tools are added only for a real snag, and never two Studio MCP servers at once.

## Pre-build audit (Gemini high + Sonnet, 2026-12-18)

Every finding was checked against the files; all were real and were fixed. Both reviewers found: M1 Bootstrap and SelfTest required M2–M4 modules (now each milestone loads only what exists); M4 put zone 3 and hero rows into Economy.json before soft launch (now kept in `tools/week1-rows.json` and merged on week 1, simulated at 60/20/10 min a day); M4 required `megapod_join` (now 15 events); the hero rig sentence said both Motor6D and "no Motor6D" (now Motor6D, root anchored and limbs unanchored); `lowGfx` compared an enum to a number; the stale Recall-hold leftovers (`recall_still_m`, `recallStart`); button names in 14. Gemini only: `Enum.PreferredTextSize` is Medium, not Normal; the M1 Studio checklist was missing from the M1 track; sim citations. Sonnet only: features with no milestone (parallax, hints, Rebirth cosmetics, hub dressing, landmark); UI and FX constants given a home in `Theme.luau`; a stale collision line in 02; 16.6 vs 16.7 ms and emulator vs real phone; the pass shown as 2× Amber everywhere; FTUE step 8; weeks 1–2; ProfileStore not yet vendored; the analytics MCP left in M4 after the tooling trim; UNVERIFIED APIs listed for a Studio check in M1–M2. No economy number changed (the sim self-test passes).
