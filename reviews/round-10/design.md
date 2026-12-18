# Round 10 Design Review (Design Critic)

## Findings

### 1. [Blocker] `BossHP(zone)` off by 9.1% between `02` Units and `econ_sim.py`
- **Where:** `docs/gdd/02-combat-math.md` (Vines and bosses, Units) vs `tools/econ_sim.py` (`delve`), `design_draft.md` (#6).
- **Issue:** `02` Units says `Formulas` takes 1-based `i` (`d = i - 1`). Calling `columnHp(100 * zone)` yields `60 * 1.091^99`, 9.1% below `econ_sim.py`'s `80 * hp(100)` (`60 * 1.091^100`).
- **Fix:** Define `bossHp(zone) = boss_cols * vine_hp0 * vine_hp_growth^(100 * zone)` (`d = 100 * zone`), and add `bossHp(1)` to `Parity.json`.

### 2. [Blocker] `CutBatch` silently drops all boss hits if ordered as written
- **Where:** `docs/gdd/02-combat-math.md` (Server checks), `design_draft.md` (#13 `Lane.luau`).
- **Issue:** `design_draft.md` orders `onCutBatch`: token -> `[recentMinX - 3, recentMaxX + 3]` -> Spore 0 -> boss rule. Boss indices (`-1`, `-2`) fall outside `[97, 103]`, dropping every boss swing.
- **Fix:** Evaluate `index < 0` (boss rule: `index == -(ZoneCleared + 1)` and `recentMaxX >= zone * 100 - 3`) **before** the `[recentMinX - 3, recentMaxX + 3]` column check.

### 3. [Blocker] Lazy regrowth makes multi-hit regrown columns unkillable
- **Where:** `docs/gdd/02-combat-math.md` (Server checks).
- **Issue:** Regrowth is checked lazily via `now - cutAt[i] >= 20`. If a regrown column survives one swing, `now - cutAt[i]` stays `>= 20` on the next swing, resetting HP to `0.25 * ColumnHP` every hit.
- **Fix:** On first observing `now - cutAt[i] >= regrow_s`, materialize regrowth: set `hp[i] = 0.25 * ColumnHP`, `regrown[i] = true`, and clear `cutAt[i] = nil`. Clarify `cutAt[j]` is set for every killed column `j` in `[index, index + width - 1]`.

### 4. [Major] `Lane` (order 4) cannot read `MegaPod` (order 6) for column clamping
- **Where:** `docs/gdd/02-combat-math.md` (Server checks), `09-tech-architecture.md`, `design_draft.md` (#13, #18).
- **Issue:** `02` says `Lane` clamps `serverX` to 2 m past the Mega-Pod lane's first living column while `inMegaPod`, but load order forbids `Lane` (4) from requiring `MegaPod` (6), and `Lane` has no Mega-Pod front setter.
- **Fix:** Add `Lane.setMegaPodFront(x)` called by `MegaPod` when its front column advances, or move the `inMegaPod` x-clamp into `MegaPod.Heartbeat`.

### 5. [Major] `StarterPack` 60 s trigger has no timer; `OfferRules` can burn `LastLungsOfferUtc`
- **Where:** `docs/gdd/06-ux-hud-offers.md` (Offers), `design_draft.md` (#8b, #13).
- **Issue:** (a) On rejoin with `ZoneCleared >= 1`, `StarterPack` waits 60 s, yet `Lane` only checks on hub return—nothing fires at `join + 60 s`. (b) If `Lane` sets `LastLungsOfferUtc = now` and sends `offer = "lungs"`, client `OfferRules.canShow` can block it via `min_gap_s = 300`, burning the daily offer unseen.
- **Fix:** Schedule a 60 s post-join check in `PlayerData`/`Economy` when `ZoneCleared >= 1`, `StarterPack.shownUtc == 0`, and `not StarterPack.bought`; set `LastLungsOfferUtc` only on `ClientEvent {kind = "offer_view", value = "lungs"}` (or exempt `"lungs"` from the 5-min gap).

### 6. [Major] Character Reset/Death (`Humanoid.Died`) unhandled in `Lane` and `MegaPod`
- **Where:** `docs/gdd/09-tech-architecture.md` (Movement), `design_draft.md` (#13, #18).
- **Issue:** Resetting character in the Roblox menu spawns the player at `x = -5, z = 0` while `inLane` or `inMegaPod` remains true, leaving `serverX` stranded or soft-locking `PlaneConstraint` at `z = 0`.
- **Fix:** On `Humanoid.Died` (or `CharacterAdded` while `inLane`/`inMegaPod`), end the delve at the hub without Keep Loot and call `MegaPod.exitMegaPod(player)`.

### 7. [Major] `offer_buy` telemetry for `coins2x` and `crystals` lacks source tracking
- **Where:** `docs/gdd/10-launch-analytics.md` (Telemetry), `design_draft.md` (#12, #17).
- **Issue:** `offer_buy.trigger` allows `coins2x` and `crystals`. `coins2x` is a GamePass (`PlayerData`), not a Receipt, and neither `PlayerData` nor `Receipts` knows whether a purchase came from an offer card or the Shop.
- **Fix:** Record `lastOfferClick[trigger] = now` via `ClientEvent` (log `offer_buy` if bought within 60 s), or restrict `offer_buy.trigger` to `keep_loot / lungs / starter`.

### 8. [Minor] Contradictions & leftover Round-9 text
- **Where:** `docs/gdd/04-economy-progression.md`, `09-tech-architecture.md`, `design_draft.md`, `tools/econ_sim.py`.
- **Issue:** (a) `09` and `design_draft.md` (#13) still mention `"video"` clearing `PendingKeepLootBag` after round 9 cut rewarded video. (b) `04` gives Hayate *instead* of 300 Gems on Day 7, while `econ_sim.py:122-123` gives both. (c) `design_draft.md` (#15) omits `LiveOps.isEnabled("daily_shop")` in `buyDailyShop`. (d) `ClientEvent` (`1/s`) can drop `ftue_step` 3 if fired in the same second as `offer_view`.
- **Fix:** Remove `"video"` from `09` and `design_draft.md`; guard `buyDailyShop` with `LiveOps.isEnabled("daily_shop")`; separate `ftue` and `offer_view` rate buckets.

## Builder Decisions Still Unspecified
1. **Rebirth vs `PendingKeepLootBag`:** Clear `PendingKeepLootBag = 0` on `Rebirth` and on `serverX > 0` in `Lane.Heartbeat`.
2. **Hub modal precedence:** If `PendingKeepLootBag > 0` and `offer = "starter"` trigger together, show `KeepLoot` first, queue `StarterPack`, and suppress auto-`Upgrades`.
3. **`dash` Ultimate at boss wall:** State whether stopping at a living boss wall deals `3x` to the boss.
4. **`MegaPodAction {action = "carry"}`:** Require `|serverX - podX| <= 2 m`, `podCarrier == nil`, and `now >= regrabUntil[player]`.
5. **`Slam` takeoff guard:** Require a 0.1 s delay or prior-frame airborne check in `Input.luau` so the takeoff Jump press never triggers `Slam`.
