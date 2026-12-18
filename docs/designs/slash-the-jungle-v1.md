# Slash the Jungle V1: Build Design

*   **Author:** c0mbateRxd
*   **Status:** Draft (GDD Goldfish rounds 3–21 and the final Opus review applied; fresh-context review pending)
*   **Date:** 2026-12-18
*   **Source:** `docs/gdd/00-master.md` and files 01–15 (the design), `tools/economy.json` + `tools/econ_sim.py` (the numbers), `docs/research/` (the evidence). This document does not repeat the GDD: it says how to build it, file by file.

--------------------------------------------------------------------------------

## Overview

Slash the Jungle is a 2.5D side-view delve game for Roblox, phones first. The player walks right into a lane of vines that an automatic blade cuts, pushes deeper while the Spore bar drains, walks back to bank before it runs out, then spends coins on upgrades and Gems on anime-archetype heroes who follow them and multiply their damage. Zone bosses grant Blade Tiers, Rebirth resets for a permanent bonus, and an offline Dojo earns while the player is away. V1 ships zones 1–2, 11 heroes, 6 passes and 12 products, built in 5 milestones (M1–M5); the code for Saturday weeks 1–2 (Blood Bloom, darkness, daily shop) is built in M5 behind flags.

## The Problem

**For the player.** GrassChopper's loop ("push deeper, run out of air, get out, upgrade") holds attention, but its players name its failures: useless jumping, a chore side farm, a hard skill tree, stutter with many tiles, a button-holding zone 2, content gone after 2.5 hours, and no phone version (`GAME_BRIEF.md`).

**For the business.** Cutting alone does not draw a Roblox audience: grass-cutting games peak at 182–7,013 concurrent players. What earns in 2026 is collecting heroes and coming back: Anime Vanguards, Anime Pixel Legends (1.53M peak with a 2D side view), Grow a Garden and Steal a Brainrot (weekly updates). The design wraps the delve loop in a hero-summon and return loop, built and run by one developer with free worker agents (`docs/research/market-2026-12.md`).

**The counter-argument we keep in view.** Roblox players expect 3D, and a side view can read as cheap in the first seconds; hero gacha is the most crowded part of Roblox. If the delve is not fun on its own, heroes will not save it. That is why the first 3 minutes are tracked step by step and the soft launch decides growth spend (`docs/gdd/10`).

## Goals

Each is a **[TARGET]** and is measured by telemetry or Creator Analytics.

*   **G1, first minutes:** first cut < 3 s, first upgrade ~24 s (sim v10), free Epic at 45 s, second summon < 3:00. 70% of new players reach `ftue_step` 5 (first bank).
*   **G2, retention:** D1 ≥ 12% (Roblox example peer median 12.11%).
*   **G3, paced progression:** the live game's medians stay within ±25% of sim v10: zone 1 boss 17.0 min, zone 2 boss 105.5 min, Rebirth 5 366 min (`docs/research/sim-v10-results.txt`).
*   **G4, every GrassChopper flaw fixed:** jumping has 3 uses; the Dojo runs itself; upgrades are one card list with Buy Max; every 5th Blade level widens the cut; weekly content.
*   **G5, phone performance:** ≤ 16.7 ms frames and ≤ 300 draw calls in MicroProfiler on a real test phone, including a 12-player Mega-Pod (M5); 0 instances created in hot loops after warm-up.
*   **G6, no lost purchases or saves:** a purchase retried after a disconnect is granted exactly once; data survives a rejoin and a server shutdown.
*   **G7, live ops without publishing:** events, codes and pre-built features switch on and off from one DataStore key.
*   **G8, fair monetization:** every zone, boss and hero rarity is reachable without Robux; passes sell speed, luck, convenience and flex, never access; no pop-up offers; restricted markets get no paid randomness.

## Non-Goals

*   Trading, PvP, stealing.
*   Copied anime characters or names.
*   Quests (cut in round 4 until a Saturday update designs them).
*   Zones 3–5 content in V1; code for Saturday weeks 3–6 (season pass, aerial crystals, Rebirth shrines, boss rush) is specified and built later, 2 weeks before each ships.
*   Blender assets, frameworks (Knit, Flamework, React-Lua, Fusion), external servers.
*   Tools beyond Rojo and Selene (user decision: no Rokit, StyLua, luau-lsp, Lune).
*   Rewarded-video Keep Loot (Roblox ads need 2,000 monthly visitors) and global rare-pull announcements (no V1 summon is rarer than 1 in 1M).

## Open Questions

*   **$ paid per Robux (0.0125)** in the revenue bands is ASSUMED; it only changes the revenue estimate, not the build.
*   **[TUNE] values** (regrowth 20 s, Ultimate multipliers, weak-point timing, Auto-Delve 50%, offer limits) are settled by playtests, not by more design.

## Critical User Journeys (CUJs)

### CUJ 1: First session
*   **Given**: a new account on a phone, no data.
*   **When**: the player joins and holds right.
*   **Then**: the first cut lands in < 3 s; the Spore warning teaches retreat at ~0:12; the first bank gives +50 Gems and the first upgrade is bought in 1 tap at ~24 s; an Epic hero is granted at 45 s; `ftue_step` 1–8 fire in order.

### CUJ 2: Return after 9 hours
*   **Given**: a player with 6 heroes outside the squad, best depth 80 m this life.
*   **When**: the player rejoins.
*   **Then**: one join card shows Dojo earnings for 8 h (capped) plus the login reward, with one Collect button; no offer appears.

### CUJ 3: Purchase under failure
*   **Given**: a player buys 300 Crystals.
*   **When**: the server shuts down before the save completes, and Roblox retries the receipt on the next server.
*   **Then**: the Crystals are granted exactly once; `receipt` telemetry shows the retry.

### CUJ 4: Restricted market
*   **Given**: `ArePaidRandomItemsRestricted` is true.
*   **When**: the player opens Summon and Shop.
*   **Then**: Crystal packs and Trait Scroll packs are hidden; Lucky Summoner, Luck potions and Server Luck are hidden; the Starter Pack gives only Kaida; VIP gives +25% coins instead of luck and Gems; the other passes and Keep Loot remain.

### CUJ 5: Mega-Pod
*   **Given**: 12 players in one server, mixed progress.
*   **When**: the 15-minute timer opens the shared lane.
*   **Then**: every column needs 1–6 hits (players who cut in the last 5 s; 1 when only one did, else clamped to 2–6), whoever hits it; anyone can carry the pod; if it reaches the hub within 90 s, every participant gets 20 Gems, 2 Trait Scrolls and 5 min of +25% server luck; frames stay ≤ 16.6 ms.

### CUJ 6: Saturday event without publishing
*   **Given**: Blood Bloom is pre-built and off.
*   **When**: the developer writes an event `{eventId: "blood_bloom", startUtc, endUtc, params: {shinyMult: 3}}` to `LiveOps/Schedule` through Open Cloud (the automatic hourly Blood Bloom is the separate `enabledFeatures` flag of GDD 08).
*   **Then**: at `startUtc` (or within 12 min if written later than 15 min before it) every server shows the weather and Shiny odds ×3 in the live odds; a malformed entry is ignored and logged as `liveops_fetch_fail`.

## Technical Plan (Architecture)

Full detail in `docs/gdd/09-tech-architecture.md`. The shape:

```text
 CLIENT (StarterPlayerScripts.Client)                 SERVER (ServerScriptService.Server)
 Input ──► Autopilot? ──► LaneView (pools, cut fx) ─CutBatch(≤5/s)──► Lane: serverX, token bucket, HP table,
   │                         ▲                                         Spore, bag, hazards, bosses, regrowth
   ├─ Slam / Ultimate / Recall ─────────────────────────────────────► Combat: Slam, Ultimate checks   
   │                         │◄──────── LaneDelta (≤5 Hz) ───────────┘      │
 Hud / Panels / Theme ◄──── State (≤10 Hz) ◄── Economy: upgrades, Rebirth, Dojo, claims, codes
   │                                           Summon: SummonOdds, pity, traits, in-server announce
   └─ purchase prompts ─────► MarketplaceService ─► Receipts: profile → saved id? → grant → Save → wait
                                                    PlayerData (ProfileStore) ◄─ DataSchema (v1, Reconcile)
 SHARED (ReplicatedStorage.Shared): Config/Economy.json · Formulas · SummonOdds · Format · Remotes
 LiveOps: LiveOps/Schedule (DataStore, 10-min poll)  → events, flags, codes; Mega-Pod shared lane
 Telemetry: AnalyticsService (≤ 3 low-variety fields per event); session id and JobId only in warn() logs
```

Principles: the server owns every value; pure math lives in shared modules used by both sides and by the self-tests; numbers come only from `Economy.json`; visuals come only from pools.

## Alternatives Considered

The full list with reasons is in `docs/gdd/11-risks-alternatives.md` (concept-level, round 3 and round 4 rejections). The architecture-level ones:

### Alternative A: Server-simulated lanes (server moves the character and cuts)
*   **Pros**: no trust in client position.
*   **Cons**: input lag on phones makes the core feel bad; more server CPU per player.
*   **Reason for Rejection**: Rejected by author: the client plays instantly and the server bounds everything that has value with `serverX`/`recentMaxX` and a token bucket, which caps a cheater's gain at zero extra damage.

### Alternative B: A framework (Knit) and a UI library (React-Lua/Fusion)
*   **Pros**: structure for large teams.
*   **Cons**: extra concepts for workers to learn, more code, a dependency to keep current.
*   **Reason for Rejection**: Rejected by author (GAME_BRIEF banned list): vanilla modules are enough for one lane per player.

### Alternative C: MessagingService for every rare-pull announcement
*   **Pros**: simple.
*   **Cons**: publish limits break at scale (100K CCU ≈ 8,333 servers).
*   **Reason for Rejection**: no V1 summon is rarer than 1 in 1M, so V1 announces only inside the server (`Announce` remote); cross-server messages wait for a rarer variant.

### Alternative D: Saturday content as code releases
*   **Pros**: no flag system.
*   **Cons**: a solo developer must code, test and publish every week; GAG and SAB have ~12 developers.
*   **Reason for Rejection**: weeks 1–2 code is built in M5 behind flags; later code is built 2 weeks ahead; weekly work is mostly config rows.

--------------------------------------------------------------------------------

## Non-Functional Requirements

*   **Security**: every remote validates types, ownership and rate (`economy.json` → `limits`). Client-reported hazards and pods are accepted risks (≤ 4 s Spore, ≤ 15 Gems a pod); damage, coins, Gems from play time, summons and purchases are server-only.
*   **Performance**: budgets in `docs/gdd/12` (≤ 300 draw calls, ≤ 200k triangles, 24 damage billboards, other players shown as their lead hero only).
*   **Data and rollout**: `SchemaVersion` 1 with `Reconcile` for added keys; flags in `LiveOps/Schedule`; rollback = clear the flag or republish the previous place version (saved data stays readable because keys are only added).
*   **Compliance**: Roblox paid random item rules (live odds, pity shown, restricted markets), real timers, rewarded-video limits.

--------------------------------------------------------------------------------

## Additional Resources

*   `docs/gdd/00-master.md` … `15-optimization.md`; `docs/research/*-2026-12.md`; `docs/LESSONS.md`; `conductor/tracks/m1.md` … `m5.md`.

## Future Improvements

*   Quests, trading (with a locked two-player swap), zones 3–5 rows, Rootgod tier, BigNum past 1e300, Lune-based tests outside Studio if the tool policy changes.

--------------------------------------------------------------------------------

## Detailed Implementation Plan

Every path is under the repo root. Milestone in brackets. "Self-test" = a `selfTest()` function with `assert`s, run by `SelfTest.server.luau` in Studio.

### Target Files to Create/Modify

#### 1. `default.project.json` (Modify) [M1]
*   **Type / Scope**: Rojo project.
*   **Proposed Changes**: map `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`, `src/client` → `StarterPlayer.StarterPlayerScripts.Client`; set `Workspace.StreamingEnabled = false`, `Workspace.PlayerScriptsUseInputActionSystem = "Enabled"` (Enum.RolloutState) under `$properties`, with a manual Studio check. `Players.MaxPlayers` (12), `StarterPlayer.CharacterUseJumpPower` (false) avatar settings, `Lighting.LightingStyle` (Soft) and `Lighting.PrioritizeLightingQuality` (false) are set by hand, not by scripts, so they go in the M1 Studio checklist, not in Rojo (build-refs/liveops.md §9).

#### 2. `src/shared/Config/Economy.json` (Create by moving `tools/economy.json`) [M1]
*   **Type / Scope**: data, synced by Rojo as a ModuleScript returning a table.
*   **Proposed Changes**: the single source of numbers. `tools/econ_sim.py` changes its path constant to this file in the same commit. Keys starting with `_doc` are comments.

#### 3. `tools/econ_sim.py` (Modify) [M1]
*   **Type / Scope**: Python simulator.
*   **Proposed Changes**: read `src/shared/Config/Economy.json`; add `--parity` that writes `src/shared/Config/Parity.json` with expected outputs of `hp`, `coin`, `cost`, `odds`, `round3` for 5 fixed inputs each, and `zoneAt` for 1-based columns 100, 101, 102 (d = 99, 100, 101).

#### 4. `src/shared/Config/Parity.json` (Create, generated) [M1]
*   **Type / Scope**: test fixture.
*   **Proposed Changes**: written only by `econ_sim.py --parity`; read by the Formulas and SummonOdds self-tests so Luau and Python can never drift (LESSONS: config drift).

#### 5. `src/shared/Config/Zones.luau`, `Heroes.luau`, `Products.luau`, `Events.luau`, `Sounds.luau`, `Strings.luau` (Create) [M1–M4]
*   **Type / Scope**: non-numeric config.
*   **Proposed Changes**: `Strings`: every player-facing name from GDD 14 (`{coins = "Amber", gems = "Gems", coins2x = "2× Amber", ...}`, Ultimate names per hero id); UI reads names only from here. `Zones`: `{[id] = {name, colors (hex from GDD 12), assetIds}}`. `Sounds`: asset ids and volumes for the GDD 07 list. `Heroes`: the 11 rows of GDD 03 `{id (snake_case of the full name), name, rarity (1–5), template ("slash"|"projectile"|"dash"|"field"), palette = {primary, secondary, accent}, hair}`; every reader checks `Heroes[id]` first (unknown ids give 0 bonus). `Products`: `{passes = {vip, coins2x, lucky, extra_slot, deep_lungs, skip_anim}, products = {starter, crystals_300, crystals_900, crystals_2000, crystals_4500, crystals_10000, luck50, luck100, server_luck, keep_loot, scrolls_10, scrolls_50}}` each `{id, price, grant}` (`grant` e.g. `{crystals = 300}`, `{scrolls = 10}`, starter `{heroId = "kaida_emberfang", crystals = 500}`, hero only for restricted players; `{potion = "luck50"}`, `{potion = "luck100"}`, `{serverLuck = true}`, `{keepLoot = true}`; `Receipts` dispatches only on `grant` keys; ids filled after creating them in the Creator Dashboard). `Events`: defaults `{yieldMult = 1, luckAdd = 0, shinyMult = 1, megapodIntervalS = Economy.megapod.interval_s, enabledFeatures = {}, codes = {{code = "SLASH", gems = 100, expiresUtc = 0}}, notes = {version = 0, text = ""}}`. Feature specs for Blood Bloom, darkness and the daily shop are in GDD 08.

#### 6. `src/shared/Formulas.luau` (Create) [M1]
*   **Type / Scope**: pure functions, used by server, client and tests.
*   **Proposed Changes**: `round3(x)`, `columnHp(i)`, `columnCoins(i)` (1-based column index; d = i − 1 inside), `bossHp(zone)` (= 80 × `columnHp(100 × zone + 1)`, depth 100 × zone as in the simulator), `sporeDrain(d, drainMult)`, `sporeCap(lungs, spore_mult)`, `bladeBase(L)`, `tierMult(zonesCleared)`, `heroBonus(hero)`, `zoneAt(i)` (1-based index, `clamp(ceil(max(i, 1) / 100), 1, #zones)`), `swingDamage(s)` where `s = {bladeL, zonesCleared, squad, rebirths, fieldMult}` (fieldMult 1, or 1 + rarity multiplier during a field Ultimate) (crit applied by the caller), `swingsPerSec(speedL)`, `cutWidth(bladeL)`, `cost(card, L)`, `buyMax(card, L, coins) -> (n, total)` (sums `round3` prices, at most `buy_max_cap` levels, and for `speed` at most `speed_max − L`), `rebirthCost(n)` (round3), `coinsPaid(i, {rebirths, coins2x, friends, yieldMult, autoDelve, regrown, restrictedVip})`, `regrow(i) -> (hp, coins)` (1-based like the others), `dojoPerSec(idleHeroes, bestDepth)` (uses `columnCoins(bestDepth + 1)`, matching the simulator's `coin(best)`), `ultimateDamage(template, rarity, swingDmg)` (slash, projectile, dash; field only sets `fieldMult`), `ultimateMove(heroId)` (15 m override for Rootking Eon), `selfTest()` against `Parity.json`, plus asserts that `columnCoins` and Spore drain rise every metre from 0 to 200 m (guardrail 2).

#### 7. `src/shared/SummonOdds.luau` (Create) [M3]
*   **Type / Scope**: pure.
*   **Proposed Changes**: `finalLuck({rebirths, potionAdd, serverAdd, eventAdd, lucky, vip}) -> number` (capped at `luck_cap`; callers pass `vip = owns VIP and not restricted`), `odds(luck) -> {p1..p5}`, `shinyChance(shinyMult)`, `roll(rng, luck, pity) -> (rarity, newPity)` with Legendary pity 50 and Mythic pity 400 shared across currencies, `traitRoll(rng, pityT) -> (traitIndex, newPityT)`, `selfTest()` (sums to 1 at luck 1/5/10/50; pity at exactly 50/400/1,500; Parity values).

#### 8. `src/shared/Format.luau` (Create) [M1]
*   **Type / Scope**: pure.
*   **Proposed Changes**: `short(n) -> "1.25T"` with the suffix ladder of GDD 02; `full(n)`; `selfTest()` (`1.5e12 -> "1.5T"`, `999 -> "999"`, `1e15 -> "1Qa"`).

#### 8b. `src/shared/OfferRules.luau` (Create) [M4] (kept as a shared pure module so the server self-test covers the offer rules)
*   **Type / Scope**: pure rules.
*   **Proposed Changes**: `canShow(trigger, ctx) -> boolean` implementing GDD 06 (the 2× Amber card plus the client gates: never `inLane`, never while another card is open, never for an owned pass; Starter Pack and Deep Lungs limits are server-side in `Economy`; `ctx` holds the session counters kept by `Hud`); `selfTest()`.

#### 9. `src/shared/Remotes.luau` (Create) [M1, extended each milestone]
*   **Type / Scope**: remote registry.
*   **Proposed Changes**: on the server creates every RemoteEvent/RemoteFunction listed in GDD 09 Networking; on the client waits for them; `Remotes.get(name)`.

#### 10. `src/server/Data/ProfileStore.luau` (Create, vendored 1.0.3) [M1]
*   **Type / Scope**: third-party module, unmodified (Apache-2.0).

#### 11. `src/server/Data/DataSchema.luau` (Create) [M1]
*   **Type / Scope**: data template.
*   **Proposed Changes**: `SCHEMA_VERSION = 1`; `TEMPLATE` with every key listed in GDD 09 Data; `selfTest()` checks every template key has a non-nil default.

#### 12. `src/server/Data/PlayerData.luau` (Create) [M1]
*   **Type / Scope**: session lifecycle.
*   **Proposed Changes**: `start(player)` (StartSessionAsync; if `SchemaVersion` is newer than `SCHEMA_VERSION`, log `schema_mismatch_kick`, end the session and kick with "Update available, rejoin" before `Reconcile`; then run `MIGRATIONS` (empty in V1) for older profiles and stamp `SchemaVersion`, then `Reconcile`, kick on lock failure with `profile_lock_fail`, `PolicyService` in `pcall` failing closed, 6 parallel `UserOwnsGamePassAsync` `pcall`s), `get(player) -> profile`, `sendInitState(player, snapshot)` (the session part comes from `Bootstrap`), `pushState(player, patch)` (the only sender of `State`; buffers per player and flushes every 0.1 s, one-shot `recall` and `outOfSpore` at once), `isRestricted(player)`, `saveAndWait(player, purchaseId)` (coalesces concurrent saves; returns on the id in `LastSavedData`, 15 s, or session end), `stop(player)` (EndSession; no receipt wait needed, see GDD 09 Receipts); exposes `onLoaded` signal.

#### 13. `src/server/Lane.luau` (Create) [M1–M2]
*   **Type / Scope**: per-player delve state.
*   **Proposed Changes**: state `{serverX, recentMaxX and recentMinX (0.5 s ring), dashGraceUntil, teleportGraceUntil, hp = {}, regrowAt = {}, regrown = {}, bag, spore, inLane, inMegaPod, megaFrontX, auto, bossHp, weakClock, fieldUntil, hazardsHit (once each per delve), lastAirborne, bucket, hazardHits}`; `consumeSwingToken(player)` (also used by the Mega-Pod); `damageColumns`, `damageBoss`, `applyDash` (column by column, stops at the first survivor, moves the character, 0.5 s hazard immunity), `setMegaPod(player, on, frontX)` (entry grace until arrival, ≤ 2 s; all teleports happen in `Lane`), `setCarrier` (5.6 m/s limit, WalkSpeed 22.4 / 32), `setAutoDelve(player, mode)` (rejected while `inMegaPod`; a completed Recall sets `off`), `setField(player, fieldMult, seconds)`, `getServerX`, `getLastActiveUtc`; `BestDepth` written at most once a second and on bank, out of Spore and leaving; `CutBatch` and `CollectPod` rejected while `inMegaPod`; state also `autoForceOff`, `lastWeakWindow`, `weakStartUtc` (sent in `State`; set by `damageBoss` on the first hit); thorn waves cleared on hub return; a normal bank turns `retreat` back to `on`; signals `onBank`, `onLaneEnter`, `onOutOfSpore(player, depth, bag)`, `onBossKill`, `onHubReturn`, `onMegaPodLeave` (connected by `Bootstrap`); `CharacterAdded` sets HipHeight (`max(0, 3 − rootPart.Size.Y / 2)`), the plane attachment and the Players collision group; in the lane it is out of Spore, in the Mega-Pod it fires `onMegaPodLeave`, else the character goes to the hub spawn; owns boss HP and the weak-point clock; clears `hp`/`regrowAt`/`regrown` on every hub return and checks regrowth lazily (a column whose `regrowAt` has passed becomes regrown once, at 0.25 HP); decides Auto-Delve turn-back (`retreat`) on the server; the only sender of `LaneDelta`; `onCutBatch(player, frontIndices)` (1 token per entry; drop all while Spore is 0; a boss entry (index < 0) is checked first, only by the boss index rule of GDD 02; a column entry is dropped outside `[recentMinX − 3 m, recentMaxX + 3 m]` or past the next living boss, a dead front column moves on to the first living one up to `serverX + 2 m`, and regrown columns are skipped while Auto is on; apply SwingDamage to cut-width columns with `Formulas`; regrowth after 20 s); `Heartbeat` step (Spore drain while x > 0 and not `inMegaPod`, `serverX` moves ≤ 8 m/s × 1.15 × dt toward the reported x and, moving right, never more than 2 m past the first living column at or ahead of it, nor past the next boss (none once all zones are cleared); personal clamp, hazards and banking are off while `inMegaPod`; teleports to the hub spawn with an arrival grace (≤ 2 s), hazard schedule (`Hazard` warnings to the client, waves moved 12 m/s × dt and removed at x ≤ 0) and hit checks, auto-bank at x ≤ 0); `recall(player)` (only while Spore < 30%, 25% bag fee); `Lane.onCutBatch` adds 1% `UltimateCharge` per accepted column cut and `Combat.slam` per accepted Slam cut, both through `PlayerData.pushState`; `outOfSpore(player)` (before `FirstBankDone` the bag is banked through the normal bank path (an empty bag only teleports, without the first-bank Gems), with `delve_end` reason out_of_spore and no `onOutOfSpore`; otherwise if the bag is > 0, writes it to `PendingKeepLootBag` and `LastKeepLootBag` and opens the Keep Loot screen; fires `onOutOfSpore`), `takeKeepLoot(player) -> amount` and `clearKeepLoot(player)` (clears `PendingKeepLootBag` only; with `outOfSpore` and `takeKeepLoot` the only writers of both bags), `runMaxX` per run for `delve_end`, the `x ≤ 0` leave not fired for the pod carrier; `keepLoot(player, "decline")` (Robux goes through Receipts); `collectPod(player, index)`; sends `LaneDelta` ≤ 5 Hz.

#### 14. `src/server/Combat.luau` (Create) [M2–M3]
*   **Type / Scope**: Slam, Ultimates, bosses.
*   **Proposed Changes**: `slam(player, x)` (rejected while `inMegaPod`; Jumping or Freefall, 1 s cooldown, within 1 m of `serverX`, boss index rule, weak-point window, 9× once), `ultimate(player)` (rejected while `inMegaPod`, in the hub, or with an empty squad; lead hero = `Squad[1]`, charge 100 cuts, template math from GDD 02, dash clamped at the boss wall with the 0.5 s `dash_grace_s`), validates the request and calls `Lane` (the weak-point clock and boss HP live in `Lane`).

#### 15. `src/server/Economy.luau` (Create) [M2–M4]
*   **Type / Scope**: currencies and progression.
*   **Proposed Changes**: `buyUpgrade(player, card, mode)`, `rebirth(player)` (hub only; turns Auto-Delve off; `Lane.clearKeepLoot`, which keeps `LastKeepLootBag`), `clearPendingOffers` on `onLaneEnter`, `starter` queued on every hub return without a Keep Loot bag while `MaxZoneEverCleared` ≥ 1, 60 s after join, `shownUtc` 0 and not bought; an in-memory `sessionBanked` that each bank adds to and writes to `LastSessionBanked`; Starter Pack timer checks `Profile:IsActive()`, `updateSetting` type and range checks, `dojoPayoutOnJoin(player)` (credited automatically, cap 8 h and at most 0.5 × `LastSessionBanked` (the last session that banked anything; a session without a bank leaves it unchanged), drawn from `DojoCapLeft` and subtracted, highest HeroBonus first; sets `LastOnline` now and every 60 s; join card data), state changes go through `PlayerData.pushState`, `claim(player, what)` (UTC days; streak wraps 7 → 1), `redeemCode(player, code)` (code trimmed and `string.upper`ed for both lookup and the `RedeemedCodes` key), `buyDailyShop(player, slot)` (only while `LiveOps.isEnabled("daily_shop")`; resets `bought` on a new UTC day; rejects the potion and featured-Epic slots under the 08 grey-out rules without spending Gems; slots 3 and 4 fire `SummonResult`), `markHeroSeen(player, heroIds)` (up to 10), `clientEvent(player, kind, value)` (FTUE steps forward only; `offer_view` sets `StarterPack.shownUtc` / `LastLungsOfferUtc` and starts the 120 s `offer_buy` window), FTUE Epic at 45 s of play once per account (`FtueEpicGranted`; lead slot, squad trimmed; reveal tracked by `FtueEpicRevealed`), Starter Pack 60 s timer only if in the hub (else on `onHubReturn`), offer triggers from `Lane` signals (Deep Lungs streak, session-only and reset by bank, Recall or Rebirth; Starter Pack on hub return or 60 s after join) kept in a pending `offers` list until `offer_view` or lane entry, first-bank Gems from `onBank`, `setSquad(player, uids)`, `setAutoDelve(player, on)`, playtime Gems (only when not Auto and active in the last 60 s), friend coin bonus.

#### 16. `src/server/Summon.luau` (Create) [M3]
*   **Type / Scope**: heroes.
*   **Proposed Changes**: `summon(player, currency, count ∈ {1, 10})`, `rollOne(player, source)` (daily shop slot 3, logs `summon_roll.currency = "shop"`), `addHero(profile, heroId, shiny, replaceWeakest)` (`replaceWeakest` true only for the Starter Pack and day 7, comparing `Formulas.heroBonus`) (uid, stars, overflow Gems, storage 100, a new entry auto-joins a free squad slot; every roll fires `SummonResult`), `rollTrait(player, uid)`, `confirmTrait(player, accept)`, announcements via the `Announce` remote (in-server, 1 in 1M or rarer; global messages are not in V1, GDD 03).

#### 17. `src/server/Receipts.luau` (Create) [M4]
*   **Type / Scope**: `MarketplaceService.ProcessReceipt`.
*   **Proposed Changes**: wait ≤ 15 s for the profile at join (else `NotProcessedYet`) → return `PurchaseGranted` only if the id is in `LastSavedData` (an id only in memory skips the grant and waits) → grant via a product table (Server Luck also fires `Announce {kind = "server_luck"}`; logs `receipt`, and `offer_buy` through `Economy.recordOfferBuy(player, key)` with the map keep_loot → keep_loot, starter → starter, coins2x → coins2x, deep_lungs → lungs, crystals_300…crystals_10000 → crystals (other keys are ignored), also from `PromptGamePassPurchaseFinished`; Keep Loot pays `PendingKeepLootBag` or else `LastKeepLootBag`) (Starter Pack is granted even after its timer expired, but only if `StarterPack.bought` is false; a repeat buy grants nothing, logs a warning and returns `PurchaseGranted`) → push id (cache ≤ 50) → `Profile:Save()` (if one is in flight, wait for `OnAfterSave` and save again if the id is missing) → wait ≤ 15 s for the id in `LastSavedData` → `PurchaseGranted` or `NotProcessedYet`; pass ownership via `UserOwnsGamePassAsync` on join and `PromptGamePassPurchaseFinished`.

#### 18. `src/server/LiveOps.luau` and `src/server/MegaPod.luau` (Create as stubs in M1, GDD 09 "Soft-launch stubs"; the two luck timers and `grantServerLuck` are live from M4 for the Server Luck product; full versions) [M5]
*   **Type / Scope**: schedule, events, Mega-Pod.
*   **Proposed Changes**: poll `LiveOps/Schedule` (`{events, codes, notes, enabledFeatures}`) in `pcall`, arm exact-start timers, validate keys against `Events.luau`, honour `minPlaceVersion`, add `luckAdd` and multiply `yieldMult`/`shinyMult` across overlapping events (then the larger of that `shinyMult` and Blood Bloom's 3), first read after a random 0–120 s, poll every 600 s + random 0–120 s, schedule ≤ 2 KB, `onScheduleChanged` signal, error line after 3 failed polls in a row, serve `codes`; expose `isEnabled(feature)` (top-level `enabledFeatures`), `current()`, `grantServerLuck(seconds)` / `paidLuckUntil`, `megaPodLuckUntil` (used by MegaPod, Summon and Receipts). `MegaPod` (separate module): the carrier is assigned on its heartbeat by distance (1.5 m, no carry remote); every `megapodIntervalS` (900 s; 300 during Admin Abuse), lane at z = 40 studs reached by the hub portal, entrants start at x = 0.5 m (entry grace in `Lane`), `cut` validated as in GDD 09 Mega-Pod rules, front column passed to `Lane.setMegaPod`, carrier speed through `Lane.setCarrier`, positions read with `Lane.getServerX`, participants (1 cut, or 5 s of carrying in total) kept for the whole event, rewards paid through `PlayerData.pushState` and `LiveOps.grantServerLuck`, `inMegaPod` flag in `Lane`, 2–6 hits per column using `Lane.consumeSwingToken`, carrier rules, `exitMegaPod(player)` (clears event state and calls `Lane.setMegaPod(player, false)`; `Lane` does the teleport and WalkSpeed), rewards. Blood Bloom on the UTC hour clock; daily shop rotation.

#### 19. `src/server/Telemetry.luau` (Create) [M1]
*   **Type / Scope**: analytics.
*   **Proposed Changes**: `log(player, event, value, fields)` asserts at most 3 low-variety fields (table in GDD 10) and calls `AnalyticsService:LogCustomEvent` / `LogOnboardingFunnelStepEvent` for `ftue_step`; only the 16 event names and the field values listed in GDD 10 are allowed (asserted); server-wide failures and every failure also `warn()` with session id, `game.JobId` and place version; critical failures also `task.spawn(error, msg)`; fields map to `CustomField01`–`03` in GDD 10 order; 16 event names.

#### 20. `src/server/Bootstrap.server.luau` and `src/server/SelfTest.server.luau` (Create) [M1]
*   **Type / Scope**: entry points.
*   **Proposed Changes**: Bootstrap requires modules in order (Remotes, Telemetry, PlayerData, LiveOps, Lane, Combat, MegaPod, Summon, Economy, Receipts); each module requires only modules earlier in this list, so there are no require cycles; Bootstrap requires only modules that exist at the current milestone (M1: Remotes, Telemetry, PlayerData, LiveOps, Lane, MegaPod stub), and each later milestone adds its modules to the list in this order; it connects `Lane` signals to `Economy`, `Summon` and `MegaPod` (`onMegaPodLeave` → `exitMegaPod`), builds the `InitState` snapshot after the profile loads, and sends a pending FTUE Epic reveal (`FtueEpicGranted` and not `FtueEpicRevealed` and `FirstBankDone`) as `SummonResult` right after `InitState` (the client holds it until the join card closes), sets the `Players` collision group, binds PlayerAdded/Removing and `BindToClose`. SelfTest runs only in Studio, checks that `Economy.json` zone indices 1..#zones all exist in `Zones.luau` (the hub palette is `Zones.hub`) and that `passes` has the same keys as `Products.luau` passes, that `ultimate.overrides` keys, `ftue_epic_id`, the login day-7 hero and the Starter Pack hero are `Heroes.luau` ids, and that `Heroes.luau` rarity counts match `Economy.json` `roster`, and calls the `selfTest()` of `Formulas`, `SummonOdds`, `Format`, `OfferRules` and `DataSchema` (each check and each module only from the milestone that creates it; M1 runs the `Zones`, `Formulas`, `Format` and `DataSchema` checks) (it never requires `Bootstrap`) printing `SELFTEST OK` or the failing assert.

#### 21. `src/client/Input.luau`, `Camera.luau`, `Autopilot.luau` (Create) [M1; Autopilot M5]
*   **Type / Scope**: control.
*   **Proposed Changes**: InputContext with Move (X only; |x| > 0.25 snaps to ±1 so a drifting thumb does not slow the player; check the IAS `MoveAction` name in Studio on day 1), Jump, Skill, Recall bound for touch/keys/gamepad (GDD 06 table); Scriptable camera at `RenderPriority.Camera + 1`, distance 24, lead 6 studs; Autopilot (`Input.setAutoMode(true)` disables `MoveAction` while Autopilot drives `Humanoid:Move`) holds Move right while `State.autoDelve` is `on`, left when it is `retreat`, and jumps (`Humanoid.Jump = true`, never Slam) 0.35 s before each warned wave's predicted arrival (if that point falls in a hanging-thorn window it stops 1.5 m before the thorn and jumps there; on retreat velocity is −8 and the thorn window becomes [x − 4 m, x + 1 m]; arrival = `atUtc + (waveX − x) / (12 + v)` with v = 8, 0 or −8; when stopped short of a thorn it waits until the wave has passed; inside a window it walks out without jumping) (from `Hazard` `x` and `atUtc`), never when a hanging thorn lies within [x − 1 m, x + 4 m] (the jump carries the player forward; `hazards.hanging_start_m`, `hanging_spacing_m`, `hanging_half_width_m`); it does no Spore math.

#### 22. `src/client/Pools.luau`, `LaneView.luau`, `Fx.luau`, `Audio.luau` (Create) [M1–M2]
*   **Type / Scope**: visuals and sound.
*   **Proposed Changes**: generic pools (parts, billboards, sounds; CFrame-parked); `Fx` draws the squad followers (2 studs apart, 0.8 s attack) and 12 lead-hero proxies from public attributes; vine window of 40 columns (one per 1 m), each a 3-Part cluster (GDD 12), 120 pooled parts with no collision, plus one invisible anchored barrier part moved to the front living column's x so the player cannot walk through uncut vines (GDD 02, 15 rule 7); boss models from `ReplicatedStorage.Assets` at x = 100 × zone with a weak-point part driven by `weakStartUtc` (hidden while it is 0); 60 pooled Mega-Pod lane parts at z = 40 (column i spans x from i to i + 1 m, the pod at 61 m); a local `columnState[index] = {dead, regrowAt, hpFraction}` that pooled Parts rebind from, cleared when `serverX` ≤ 0 outside a teleport grace or when `inMegaPod` changes; auto-swing whenever a living column or boss is within 2 m ahead in +x, and while walking left at regrown columns within 2 m in −x (GDD 01); kills predicted with `Formulas` only to drop collision at once; pods, thorn waves and hanging thorns pooled here, and `CollectPod` sent from here (no regrown-column cuts while Auto is on); regrowth shown at `regrowAt` from `LaneDelta`; cut batching (≤ 5/s); damage text (24 billboards, `MaxDistance` 60); hit-stop and shake honouring reduced motion; Blood Bloom red sky in `Fx`; sound list of GDD 07 with combo pitch `2^(n/12)`, 4 voices, 30 ms retrigger.

#### 23. `src/client/Hud.luau`, `Theme.luau`, `Panels/*.luau` incl. `DailyShop` and `Index`, and `ClientState.luau` (Create) [M2–M5]
*   **Type / Scope**: UI.
*   **Proposed Changes**: layout and rules of GDD 06 (top-bar info, 3 combat buttons, hub-only menu, Upgrades side panel, More drawer, join card, out-of-Spore screen, darkness overlay (one ImageLabel beyond 200 m, image `darknessMaskId` in `Config/Zones.luau`, centred with `Camera:WorldToViewportPoint(rootPart.Position)` because the camera leads by 6 studs), boss kill toast (no panel), Shop Starter Pack banner, Summon, Squad with Dojo line, Shop with a Daily tab (it treats `bought` as empty once `floor(GetServerTimeNow() / 86400)` passes `dayIndex`), Index grid, boost timer chips, Settings); `Theme` builds one StyleSheet from the hex tokens of GDD 06 (contrast checked once in M2, not at run time). Offer rules live in the pure `src/shared/OfferRules.luau`, whose server self-test checks that no card shows while `inLane`.

#### 24. `src/client/Bootstrap.client.luau` (Create) [M1]
*   **Type / Scope**: entry point; requires client modules and wires remotes.

#### 25. `CLAUDE.md`, `conductor/tracks/m1.md`–`m5.md`, `docs/LESSONS.md` (Modify, ongoing)
*   **Type / Scope**: agent instructions.
*   **Proposed Changes**: keep the "Done when" checks in each track in step with this plan; log mistakes.

### Verification Plan

*   **Compilation/Build**: `rojo build -o build.rbxlx` exits 0, and `selene src` reports 0 errors.
*   **Unit Tests**: in a Studio playtest (through MCP), the console shows `SELFTEST OK` (Formulas, SummonOdds, Format, OfferRules, DataSchema) and no errors.
*   **Parity**: `python tools/econ_sim.py --parity` then the Formulas self-test passes, so Luau matches the simulator.
*   **Static Analysis & Linting**: `selene src` (Selene 0.33.0, `std = "roblox"`) with 0 errors, plus the GDD 15 rule 22 grep for legacy `wait`/`spawn`/`delay`.
*   **Simulation**: `python tools/econ_sim.py --test` and `python tools/econ_sim.py 30 10` after any number change; medians quoted only from the saved results file.
*   **E2E/Integration**: each milestone's "Done when" in `conductor/tracks/`; Studio test purchases (retry 3×, grant once); MicroProfiler frame time on the test phone ≤ 16.7 ms with 12 players in the hub (M3) and in a Mega-Pod (M5), per GDD 15.

--------------------------------------------------------------------------------

*Drafted with EGM*
