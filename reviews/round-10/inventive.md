# Round 10 Review: Inventive Catalyst (Mode: BRAINSTORM)

## 1. [Blocker] Auto-Delve Autopilot Jumps on Warning Instead of Impact
- **Files:** `docs/gdd/01-core-loop.md` (Auto-Delve), `02-combat-math.md` (Hazards), `09-tech-architecture.md` (Networking), `design_draft.md` (#21)
- **Contradiction:** `01` requires `Autopilot` to jump "when a thorn-wave warning appears" and cancels Auto-Delve after 2 hazard hits. However, `02` (`economy.json` `hazards`) spawns the wave 15 m ahead **0.8 s after** the `Hazard` warning, rolling at 12 m/s. While walking right at 8 m/s (closing speed 20 m/s), impact occurs at `0.8 + 15/20 = 1.55 s` (or `2.05 s` standing; `4.55 s` retreating). With `JumpHeight = 7.2` studs (`t_air ≈ 0.54 s`) plus `thorn_jump_window_s = 0.3 s`, a jump at `t = 0` ends its grace window at `0.84 s`—guaranteeing a hit on every wave.
- **Inventive Pattern (Dynamics + Preliminary Action):** `Hazard` already sends `{kind, x, atUtc}`. Have `Autopilot` compute the dynamic intercept from wave `x`, `atUtc`, and `serverX`, jumping **0.35 s** before predicted impact (suppressed if within 1 m of a hanging thorn `109 + 18k`).
- **Secondary Trade-off:** `Autopilot` must track active wave trajectories (already needed by `LaneView`/`Fx`).
- **IFR:** One wave-tracking table drives both rendering and reliable dodge timing at any velocity.

## 2. [Major] Lazy Server Regrowth vs. Client `LaneView` Synchronization
- **Files:** `01-core-loop.md`, `02-combat-math.md` (Server checks), `09-tech-architecture.md` (Folder layout)
- **Contradiction:** The server checks regrowth lazily (`now − cutAt ≥ 20 s` on cut/clamp) to avoid scanning `cutAt` every heartbeat, so it emits **no** `LaneDelta` when a vine regrows. Meanwhile, `LaneView` renders a 40 m vine window with regrowth visuals. If client and server clocks/latencies differ, the client either shows a regrown vine early (server drops cuts) or late (player walks past 2× coin/HP vines).
- **Inventive Pattern (Preliminary Action + Inversion):** Store `regrowAt = now + 20` on column kill and include `regrowAt` in `LaneDelta` when `hpFraction == 0`. Both server and `LaneView` evaluate `Workspace:GetServerTimeNow() >= regrowAt`.
- **Secondary Trade-off:** Adds one timestamp field to `LaneDelta` on kills; relies on Roblox's `GetServerTimeNow()` sync (~50 ms).
- **IFR:** Zero server polling, zero extra remotes, and deterministic regrowth visuals.

## 3. [Major] `Receipts.luau` Early `PurchaseGranted` During In-Flight Save
- **Files:** `09-tech-architecture.md` (Receipts), `design_draft.md` (#17)
- **Contradiction:** Step (1) returns `PurchaseGranted` immediately if `PurchaseId` is in `PurchaseIdCache`. Step (2) pushes `PurchaseId` into `PurchaseIdCache` in memory *before* `Profile:Save()` completes. If Roblox retries `ProcessReceipt` while the first save is still in flight, step (1) returns `PurchaseGranted` before `LastSavedData` contains the ID—risking lost purchases if the server crashes before the write lands.
- **Inventive Pattern (Beforehand Cushioning):** In step (1), short-circuit with `PurchaseGranted` **only** if `PurchaseId` is in `Profile.LastSavedData.PurchaseIdCache`; if it is only in the in-memory cache, join the `LastSavedData` wait (up to `receipt_wait_s = 15 s`).
- **Secondary Trade-off:** Minor extra branch in `Receipts.luau` to avoid duplicate in-flight `Profile:Save()` calls.
- **IFR:** `PurchaseGranted` is never returned until `PurchaseId` is durably confirmed in `LastSavedData`.

## 4. [Major] `Lane` vs. `MegaPod` Ownership & Load-Order Coupling
- **Files:** `02-combat-math.md`, `09-tech-architecture.md` (Networking, load order), `design_draft.md` (#13, #18)
- **Contradiction:** `09` Networking states `MegaPod` tracks carrier `x` at `≤ 5.6 m/s × 1.15`, while `09` architecture states `Lane` owns every `serverX` rule in both lanes. Additionally, `Lane` (load order 4) loads before `MegaPod` (load order 6), so `Lane` cannot `require(MegaPod)` to clamp `serverX` to Mega-Pod's living columns (`02`).
- **Inventive Pattern (Extraction + Inversion):** Extract `stepPosition(state, columns, maxX, maxSpeed, dt)` into a shared/pure helper (or have `MegaPod` register an active lane descriptor `{columns, maxX, maxSpeed}` with `Lane` at runtime), removing `inMegaPod` special cases from `Lane`.
- **Secondary Trade-off:** Small interface boundary between `Lane` and `MegaPod`.
- **IFR:** One position-clamping function serves both personal and shared lanes with no upward dependency.

## 5. [Major] Builder Ambiguities & File Contradictions
- **`bossHp` off-by-one trap (`design_draft.md` #6 vs `02-combat-math.md`):** `Formulas.columnHp(i)` uses `d = i − 1`, whereas `BossHP(zone)` is `80 × ColumnHP(100 × zone)` (`d = 100 × zone`). Spec explicitly that `bossHp(zone)` calls `columnHp(100 * zone + 1)` to avoid a 9.1% (`1.091×`) error.
- **`server_luck` grey-out gap (`05-monetization.md` vs `economy.json`):** Potions grey out above `potions_grey_above_s = 2700` (45 min), but `+100% Server Luck` (199 R$) has no grey-out rule even though Mega-Pods stack `serverLuckUntil` to the same 60 min cap. Apply the `2700 s` rule to `server_luck`.
- **`DailyShop` slot 4 (`08-liveops-events.md` vs `09-tech-architecture.md`):** `featured_epic` (800 Gems) is missing from `SummonResult` triggers; add it and specify checking non-shiny stars `< 5`.
- **Playtime Gems accumulator (`04-economy-progression.md`):** Specify a per-session `activeGemSeconds` accumulator (ticks by `dt` while `not auto` and active within `60 s`, pays `4` or `5` Gems at `60 s`).
