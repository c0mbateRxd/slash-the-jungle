# Round 18 Review — Implementation Readiness

**Verdict:** Not ready to build M1–M4 in one pass without resolving 2 blockers and 3 major contradictions/gaps.
**Numbers check:** `tools/economy.json` matches `docs/research/sim-v10-results.txt` and `docs/gdd/04-economy-progression.md` (first upgrade 24 s, boss1 17.0 min, boss2 105.5 min, Rebirth 5 366.0 min, offline/active 0.24×, pass deltas −36%/−12%/−35%/−8%/−45%). `odds` (sum 1.0000) and `traits` (sum 1.000) match `03`.

---

## Findings

### 1. [Blocker] `LiveOps.luau` is `[M5]` while M1–M4 modules depend on it
- **Where:** `design_draft.md` (#5 `Events.luau`, #18 `LiveOps.luau`, #20 `Bootstrap`), `docs/gdd/00-master.md` (Launch scope), `docs/gdd/09-tech-architecture.md` (Folder layout).
- **What is wrong:** `00-master.md` defers M5 until after the soft-launch gate (D1 ≥ 12%), yet `09` places `LiveOps` at load order 3 before `Lane` (M1–M2), `Summon` (M3), `Economy` (M2–M4), and `Receipts` (M4). Those modules call `LiveOps.current()`, `LiveOps.grantServerLuck()`, and `LiveOps.isEnabled("daily_shop")`, and `00` states soft launch redeems codes from `Events.luau` defaults. `design_draft.md` #18 creates `LiveOps.luau` only at `[M5]`, and #5 `Events.luau` omits a `codes` default table.
- **Concrete fix:** Create `src/server/LiveOps.luau` at `[M1]` as a stub returning `Events.luau` defaults (`yieldMult = 1`, `luckAdd = 0`, `shinyMult = 1`, `isEnabled() -> false`, `serverLuckUntil` in-memory, `codes` from `Events.luau`), and add `codes = {}` to `Events.luau`. Replace the stub with the `LiveOps/Schedule` DataStore poller in `[M5]`.

### 2. [Blocker] Restricted-market VIP `+25% coins` missing from `Formulas.coinsPaid`
- **Where:** `docs/gdd/02-combat-math.md` (Vines and bosses), `design_draft.md` (#6 `Formulas.luau`), `tools/economy.json` (`passes.vip.restricted_coin_mult = 1.25`).
- **What is wrong:** `03`, `05`, `design_draft.md` (CUJ 4), and `economy.json` specify that when `ArePaidRandomItemsRestricted` is true, VIP grants `+25% coins` (`1.25×`) instead of luck and Gems. However, `CoinsPaid` in `02` and `Formulas.coinsPaid(i, {rebirths, coins2x, friends, yieldMult, autoDelve, regrown})` in `design_draft.md` #6 have no `restrictedVip` parameter, and neither file states whether it affects Dojo offline coins.
- **Concrete fix:** Add `restrictedVip` (boolean) to `CoinsPaid` in `02` and `Formulas.coinsPaid` in `design_draft.md` #6 (`× (restrictedVip and Economy.passes.vip.restricted_coin_mult or 1)`), and state that it applies to `CoinsPaid` only (like `coins2x`), not Dojo.

### 3. [Major] Contradiction on restricted-market Starter Pack grant
- **Where:** `docs/gdd/05-monetization.md` (Restricted markets paragraph, line 37) vs `05` (line 30), `03` (line 39), `design_draft.md` (CUJ 4, #5 `Products.luau`).
- **What is wrong:** `05` line 37 says *"The Starter Pack grants only its hero **and coins**"*, while `05` line 30, `03` line 39, CUJ 4, and `Products.luau` say **hero only** (`kaida_emberfang`), and no coin amount exists in `economy.json`.
- **Concrete fix:** Remove *"and coins"* from `05` line 37 so all specs grant only `kaida_emberfang` (0 Crystals, 0 Gems, 0 Coins) for restricted players.

### 4. [Major] Mega-Pod column +1 m coordinate offset omitted from `LaneView.luau`
- **Where:** `design_draft.md` (#22 `LaneView.luau`) vs `docs/gdd/09-tech-architecture.md` (Mega-Pod rules) and `docs/gdd/01-core-loop.md` (Mega-Pod).
- **What is wrong:** Personal lane column `i` spans `[i - 1, i]` m (`02`), whereas Mega-Pod column `i` (1..60) spans `[i, i + 1]` m (`09`, `01`) so `spawn_x_m = 0.5` is open ground and the pod sits at `x = 61` m. `design_draft.md` #22 only says *"60 pooled Mega-Pod lane parts at z = 40"*, leaving a builder to reuse `[i - 1, i]` and spawn players inside column 1.
- **Concrete fix:** State in `design_draft.md` #22 that Mega-Pod column `i` (1..60) is positioned at `x = [i, i + 1]` m (`4 * i` to `4 * (i + 1)` studs) and the pod at `x = 61` m (`244` studs).

### 5. [Major] `MegaPod.exitMegaPod` vs `Lane` teleport ownership contradiction
- **Where:** `design_draft.md` (#18 `MegaPod.luau`) vs `design_draft.md` (#13 `Lane.luau`) and `docs/gdd/09-tech-architecture.md` (Mega-Pod rules).
- **What is wrong:** `09` and `design_draft.md` #13 state `Lane` owns all teleports and `WalkSpeed`, and `MegaPod.exitMegaPod` only clears event state and calls `Lane.setMegaPod(player, false)`. `design_draft.md` #18 instead writes `exitMegaPod(player) (teleport to the hub spawn, WalkSpeed 32)`.
- **Concrete fix:** Update `design_draft.md` #18 so `exitMegaPod` clears `MegaPod` state and calls `Lane.setMegaPod(player, false)` without touching `CFrame` or `WalkSpeed`.

### 6. [Minor] `Receipts.luau` omits `StarterPack.bought = true`
- **Where:** `design_draft.md` (#17 `Receipts.luau`).
- **What is wrong:** `Receipts` dispatch lists `{heroId, crystals}` for `starter` but does not state setting `StarterPack.bought = true` and pushing `StarterPack` via `PlayerData.pushState`.
- **Concrete fix:** Add `StarterPack.bought = true` + `pushState` to the `starter` grant path in `design_draft.md` #17.

### 7. [Minor] Thorn wave window `0.3 s` vs `0.45 s` typo
- **Where:** `docs/gdd/02-combat-math.md` (Hazards table, Thorn wave) vs `tools/economy.json` (`thorn_jump_window_s = 0.45`).
- **What is wrong:** Prose says *"in the 0.3 s before it (`lastAirborne ≥ now − 0.45 s`)"*.
- **Concrete fix:** Change `0.3 s` to `0.45 s` in `02`.

### 8. [Minor] Builder must decide how `Autopilot` triggers jumps without `Slam`
- **Where:** `design_draft.md` (#21 `Autopilot.luau`).
- **What is wrong:** Unspecified whether `Autopilot` jumps via `Humanoid.Jump = true` or `Input`.
- **Concrete fix:** State `Autopilot` sets `Humanoid.Jump = true` directly (never firing `Slam`).
