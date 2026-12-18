# Round 12 Review — Structural Goldfish (Mode: BRAINSTORM)

Scope: `docs/gdd/00-master.md`–`13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v7-results.txt`, `docs/LESSONS.md`.

---

## Findings

### 1. [Blocker] Auto-Delve `retreat` state machine contradicts itself
- **Where:** `docs/gdd/01-core-loop.md` (Auto-Delve)
- **What is wrong:** Line 44 states both *"only the server moves `retreat` to off (on bank or out of Spore)"* AND *"banks and repeats"*, plus *"If a hazard still hits twice in one run, the server sets Auto to `retreat` ... walks home and banks, then Auto is off."* Following the first rule turns Auto-Delve off after one run.
- **Concrete fix:** Track `autoRetreatReason` (`"normal" | "hazard"`) in `Lane`. On bank (`serverX <= 0`), `"normal"` transitions `autoDelve` back to `"on"`; only `"hazard"` (`max_hazard_hits = 2`) or `outOfSpore` transitions to `"off"`.

### 2. [Blocker] `OfferRules.canShow` 5-minute gap contradicts GDD 06
- **Where:** `design_draft.md` (File 8b) vs `docs/gdd/06-ux-hud-offers.md` (Offers without pop-up spam)
- **What is wrong:** `design_draft.md` says `OfferRules.canShow` enforces *"one card per 5 min outside the shop except the out-of-Spore screen"*. GDD 06 lines 86–87 and 91 exempt `keep_loot`, `lungs`, and `starter` from `min_gap_s` (300 s); only `coins2x` uses it. Implementing File 8b blocks `starter` and `lungs` when `lastCardUtc` is recent.
- **Concrete fix:** Update File 8b so `min_gap_s` (300 s) applies only to `coins2x`; `keep_loot`, `lungs`, and `starter` bypass it.

### 3. [Major] `recentMinX` omitted on hub teleports (inverted `CutBatch` bounds)
- **Where:** `docs/gdd/02-combat-math.md` (Server checks)
- **What is wrong:** Line 89 resets `serverX` and `recentMaxX` to `−5 m` on bank, Recall, out-of-Spore, and Mega-Pod exit (whereas Mega-Pod entry resets both `recentMinX` and `recentMaxX` to `1 m`). After a Recall from `x = 190 m`, `recentMinX` stays `~186 m` while `recentMaxX` becomes `−5 m`, producing an inverted acceptance interval `[183, −2]` for `lag_window_s` (0.5 s).
- **Concrete fix:** Reset `recentMinX = -5` alongside `recentMaxX = -5` on every hub teleport.

### 4. [Major] Split ownership of Mega-Pod exit and missing `PendingKeepLootBag` guard
- **Where:** `docs/gdd/09-tech-architecture.md` (Networking, Mega-Pod rules) & `design_draft.md` (Files 13, 18)
- **What is wrong:**
  1. GDD 09 states `Lane` (load order 4) owns all `serverX` rules, `PlaneConstraint` z, and `WalkSpeed` in both lanes, and cannot require `MegaPod` (load order 6). Yet `design_draft.md` File 18 places `exitMegaPod(player)` (teleport to hub spawn, `WalkSpeed = 32`) in `MegaPod.luau`, and `Lane` defines no `onMegaPodExit` signal when a non-carrier walks to `x <= 0`.
  2. `design_draft.md` File 13 says `PendingKeepLootBag` is *"kept until decline, receipt, Rebirth or the next delve"*, contradicting GDD 09 Data (which blocks Rebirth and leaving the hub while `PendingKeepLootBag > 0`). Also, Mega-Pod portal entry (`portal_x_m = -10`) checks `serverX <= 0` but does not check `PendingKeepLootBag == 0`.
- **Concrete fix:** Keep all teleports, `PlaneConstraint` z, and `WalkSpeed` resets in `Lane`; add `Lane.onMegaPodExit` wired by `Bootstrap` to `MegaPod`. Remove *"Rebirth or the next delve"* from File 13, and reject Mega-Pod entry while `PendingKeepLootBag > 0`.

### 5. [Major] `Lane.luau` is a 7-responsibility God Module (long-term tech debt)
- **Where:** `design_draft.md` (File 13) & `docs/gdd/09-tech-architecture.md` (Folder layout)
- **What is wrong:** `Lane.luau` bundles movement/anti-exploit, vine HP/regrowth/`CutBatch`, boss HP/weak-point clock, Spore/Recall/KeepLoot, thorn waves/pods, `AutoDelve` retreat logic, and `fieldUntil`. Every Saturday update adding hazards or boss modes (weeks 4, 6) will mutate this single file, increasing regression risk.
- **Concrete fix:** Split `Lane.luau` into `LaneMovement` (`serverX`, `PlaneConstraint`, teleports, Mega-Pod proxy) and `LaneCombat` (vines, boss, hazards, Spore/Recall), or extract `Hazards.luau` before M5.

### 6. [Major] `LiveOps` schedule updates not pushed to `MegaPod`; `InitState` starter-offer ambiguity
- **Where:** `docs/gdd/08-liveops-events.md`, `09-tech-architecture.md` (Networking), `06-ux-hud-offers.md`
- **What is wrong:**
  1. `MegaPod` (load order 6) has no subscription to `LiveOps` (load order 3) when `megapodIntervalS` switches from `900` to `300` (Admin Abuse), delaying the 5-min cadence up to 15 min.
  2. GDD 09 `InitState` includes `pending offer`, while GDD 06 line 87 requires `offers.min_join_s = 60` before sending `offer = "starter"`. A builder could emit `"starter"` in `InitState` at `t = 0`.
- **Concrete fix:** Add `LiveOps.onScheduleChanged` so `MegaPod` reschedules its timer immediately; document that `InitState.offer` is always `nil` at join and `"starter"` is sent only via `State` after 60 s.

### 7. [Minor] Unspecified `Products` / `Parity` / client self-test details
- **Where:** `design_draft.md` (Files 3, 5, 17, 20) vs `02-combat-math.md` & `10-launch-analytics.md`
- **What is wrong:**
  1. `crystals_*` is a wildcard in Files 5 and 17, but `Telemetry` asserts exact `Products.luau` keys; `recordOfferBuy` does not state it ignores non-offer keys.
  2. `02-combat-math.md` line 59 says `Parity.json` checks `d = 99, 100, 101` for `zoneAt`, but File 3 omits `zoneAt` from `--parity`.
  3. File 20 references client-only checks in `Bootstrap.client.luau`, but no client module defines `selfTest()`.
- **Concrete fix:** Name `crystals_300`, `crystals_900`, `crystals_2000`, `crystals_4500`, `crystals_10000` explicitly and note `recordOfferBuy` ignores non-offer keys; add `zoneAt` (`99, 100, 101`) to `econ_sim.py --parity`; remove the unused client self-test reference from File 20.
