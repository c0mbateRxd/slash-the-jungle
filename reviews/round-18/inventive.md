# Round 18 Review — Inventive Catalyst (BRAINSTORM)

## 1. [Blocker] `LiveOps.luau` M5 scheduling vs M1–M4 dependencies
- **Files & Sections:** `docs/gdd/00-master.md` (Launch scope), `docs/gdd/09-tech-architecture.md` (Folder layout, Receipts), `design_draft.md` (#18 `LiveOps.luau`).
- **Contradiction (Parameter X vs Parameter Y):** Deferring `LiveOps` to M5 (post-gate speed) vs M1/M3/M4 (`Bootstrap`, `Summon`, `Receipts`) requiring `LiveOps` for `Events.luau` defaults and the 199 R$ `+100% Server Luck` product (`grantServerLuck`, `serverLuckUntil`). As written, M1–M4 cannot compile or sell Server Luck if `LiveOps.luau` is created in M5.
- **Inventive Resolution Pattern:** **Segmentation** + **Extraction**. Extract `Events.luau` defaults, `isEnabled()` (returning `false`), and `ServerLuck` timer state into a minimal M1/M4 `LiveOps.luau` stub; segment the `LiveOps/Schedule` DataStore poller and `MegaPod.luau` into M5.
- **Secondary Operational Trade-off:** `LiveOps.luau` is edited across two milestones (M1 stub, M5 poller) instead of one.
- **Ideal Final Result (IFR):** M1–M4 build, pass self-tests, and sell Server Luck with zero DataStore polling overhead until M5.

## 2. [Major] `ServerBoost` (+1.0 / 15 min) vs `Mega-Pod` (+0.25 / 5 min) luck collision
- **Files & Sections:** `docs/gdd/03-heroes-summons.md` (Luck), `docs/gdd/01-core-loop.md` (Server event: Mega-Pod), `docs/gdd/09-tech-architecture.md` (Networking `InitState`/`State`), `tools/economy.json` (`server_luck`, `megapod`).
- **Contradiction (Parameter X vs Parameter Y):** `03` defines a single `LiveOps.serverLuckUntil` timer fixed at `+1.0` ("product or Mega-Pod... never stacking above +1.0"), whereas `01` and `economy.json` set Mega-Pod's reward to `+0.25` (`reward_luck_add`) for `300 s` (`reward_luck_s`) vs the 199 R$ product's `+1.0` for `900 s`. Sharing one timer forces a false compromise: either Mega-Pod overwrites paid `+1.0` luck down to `+0.25`, or Mega-Pod extends `+1.0` for free (cannibalizing the 199 R$ product).
- **Inventive Resolution Pattern:** **Segmentation**. Replace the single `serverLuckUntil` with two independent timers in `LiveOps` and `State`: `paidLuckUntil` (`+1.0`, capped at `3600 s` remaining) and `megaPodLuckUntil` (`+0.25`, `300 s`), with `LiveOps.current().serverAdd = math.min(1.0, (paidActive and 1.0 or 0) + (megaPodActive and 0.25 or 0))` (or `math.max` if non-stacking).
- **Secondary Operational Trade-off:** Adds 1 key to `InitState`/`State` and up to 2 server-luck timer chips in the HUD when both run concurrently.
- **Ideal Final Result (IFR):** Paid Server Luck and free Mega-Pod luck coexist cleanly without degrading paid value or inflating free rewards.

## 3. [Major] Contradiction on restricted-market Starter Pack contents
- **Files & Sections:** `docs/gdd/05-monetization.md` (Developer products vs Restricted markets paragraph), `docs/gdd/03-heroes-summons.md` (Two currencies), `design_draft.md` (CUJ 4, Target Files #5).
- **What is wrong / builder ambiguity:** `05` (Restricted markets, line 37) states the Starter Pack grants "only its hero **and coins**" (with no coin amount or formula in `economy.json`), contradicting `05` (table, line 30), `03` (line 39), and `design_draft.md` (CUJ 4 & `Products.luau`), which all specify **hero only** (`kaida_emberfang`, 0 coins). A builder would have to invent a coin grant.
- **Concrete Fix:** Remove "and coins" from `05-monetization.md` line 37 so all four places specify `heroId = "kaida_emberfang"` only (`0` coins, `0` Crystals).

## 4. [Minor] Unspecified `delve_end.zone` calculation on zone transition
- **Files & Sections:** `docs/gdd/10-launch-analytics.md` (Telemetry table), `design_draft.md` (#13 `Lane.luau`).
- **What is missing:** When a player kills the Zone 1 boss and continues into Zone 2 during the same delve (`02-combat-math.md`), neither `10` nor `design_draft.md` specifies whether `delve_end.zone` logs `Formulas.zoneAt(ceil(runMaxX))` (deepest zone reached) or `ZoneCleared + 1` (zone at run end).
- **Concrete Fix:** Specify `zone = Formulas.zoneAt(math.max(1, math.ceil(runMaxX)))` in `10-launch-analytics.md` and `design_draft.md` #13.

## Parity & Contradiction Check Summary
- **Simulator parity:** `docs/research/sim-v10-results.txt` matches `00-master.md` and `04-economy-progression.md` (all 12 milestones, offline share `0.24`, and all 5 pass-effect percentages).
- **Core architecture:** No other false compromises detected; client-predicted vine collision vs server `serverX`/`LaneDelta` authority is already balanced.
