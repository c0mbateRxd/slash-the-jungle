# Round 11 Review — Inventive Catalyst (Mode: BRAINSTORM)

## 1. [Major] Dead-Column `CutBatch` Lag Wastes Swing Tokens
- **Scope**: `docs/gdd/02-combat-math.md` (Server checks), `design_draft.md` (§13 `Lane.luau`, §22 `LaneView.luau`).
- **Contradiction**: Client responsiveness (auto-swing at 4 swings/s, `CutBatch` ≤ 5 Hz, `LaneDelta` ≤ 5 Hz) vs. server-authoritative HP/Crit (`CutBatch` skips dead columns without advancing).
- **What is wrong**: At `speed_max = 20` (4 swings/s, 250 ms/swing), `LaneDelta` (200 ms) plus RTT causes the client to send `frontIndex = i` for 1–2 swings after column `i` dies on the server. `02` states "a column with no HP is skipped", burning `Lane.consumeSwingToken` tokens for zero damage. Additionally, `design_draft.md` §22 does not specify whether `LaneView` predicts column HP locally or waits for `LaneDelta`.
- **Inventive Pattern**: **Beforehand Cushioning** + **Inversion**. In `Lane.onCutBatch`, if `frontIndex` (for `index >= 1`) has `hp <= 0`, advance `index` to the first living column in `[index, min(recentMaxX + 3, serverX + 2)]` before applying `cut width`. Specify in `design_draft.md` §22 that `LaneView` waits for `LaneDelta` for HP/death (no client Crit/HP drift).
- **Secondary Trade-off**: A lagging swing can hit 1–2 m ahead of the client's visual target, so `LaneView` must anchor hit FX to `LaneDelta.index`.
- **IFR**: Every earned swing token deals full damage without client-side HP/Crit prediction.

## 2. [Major] Boss Weak-Point Clock Not Replicated to Client
- **Scope**: `docs/gdd/02-combat-math.md` (Bosses), `docs/gdd/09-tech-architecture.md` (Networking), `design_draft.md` (§13).
- **Contradiction**: Server-owned weak-point clock (`2.5 s` open every `8 s` in `Lane`) vs. client visual telegraphing (no weak-point field in `LaneDelta`, `State`, or `InitState`).
- **What is wrong**: `02` places `weakClock` in `Lane`, but `09` Networking never replicates it. A builder cannot render the glowing 4-studs-up weak point or let players time `Slam` (9× damage).
- **Inventive Pattern**: **Preliminary Action**. Add `weakStartUtc` (number, `0` when idle) to `State` (set when the player first hits the boss; cleared on leave/kill). The client computes `((Workspace:GetServerTimeNow() - weakStartUtc) % 8) < 2.5` locally with zero per-frame traffic.
- **Secondary Trade-off**: Subject to `GetServerTimeNow()` clock skew (~10–50 ms), negligible against a `2.5 s` window.
- **IFR**: Server and client stay phase-locked on the 8 s boss cycle from a single timestamp.

## 3. [Major] Duplicate Carrier Position Tracking in Mega-Pod
- **Scope**: `docs/gdd/09-tech-architecture.md` (Mega-Pod rules), `design_draft.md` (§13 `Lane.luau`, §18 `MegaPod.luau`).
- **Contradiction**: Single-writer `Lane.serverX` (`8 m/s × 1.15`) vs. `MegaPod` independently clamping carrier `x` (`5.6 m/s × 1.15`).
- **What is wrong**: `09` clamps `serverX` in `Lane` at `8 m/s × 1.15` while `MegaPod` separately tracks the carrier's `x` at `5.6 m/s × 1.15`. Two position trackers can diverge under lag or speed exploits.
- **Inventive Pattern**: **Extraction / Intermediary**. Extend `Lane.setMegaPod(player, on, frontX, speedMult)` (`speedMult = 0.7` while carrying, `1.0` otherwise) so `Lane` enforces the `5.6 m/s × 1.15` clamp on `serverX` directly, and `MegaPod` reads `Lane.getServerX(player)`.
- **Secondary Trade-off**: `MegaPod` must call `Lane.setMegaPod` on pod pickup/drop.
- **IFR**: One `serverX` authority across all lanes and speed states.

## 4. [Minor] Synchronized `LiveOps/Schedule` Poll Herd
- **Scope**: `docs/gdd/08-liveops-events.md` (Event switching), `design_draft.md` (§18 `LiveOps.luau`).
- **Contradiction**: Fresh 5-min schedule sync vs. single-key DataStore hot-key contention at scale (e.g., ~8,333 servers at 100K CCU).
- **Inventive Pattern**: **Dynamics**. Add ±30 s random jitter (`270–330 s`) to the 5-min poll loop in `LiveOps.luau` (events are written ≥ 10 min before `startUtc`).
- **Secondary Trade-off**: Worst-case discovery lag rises from 300 s to 330 s.

## 5. [Minor] Cross-File Checks & Remaining Builder Decisions
- **Numbers verified**: `economy.json`, `sim-v7-results.txt`, `04` pass deltas (−34%/−8%/−33%/−12%/−49%), `05` pass sum (`1,744 R$`), and `05` revenue math (`$0.0020–$0.0276/DAU/day`) all match.
- **Builder gaps**:
  1. `design_draft.md` §17 (`Receipts.luau`) omits calling `Economy` to log `offer_buy` within the `120 s` `offer_view` attribution window (`10-launch-analytics.md`), including for GamePasses via `PromptGamePassPurchaseFinished`.
  2. `09-tech-architecture.md` (Data): `FirstJoinUtc` has `[set on first join]`—specify default `0` in `DataSchema.TEMPLATE` (non-nil self-test) and initialize when `0`.
  3. `01-core-loop.md` (Mega-Pod): clarify whether a player who cuts 1 column and exits to the hub before delivery still receives the reward (fix: track `participants[userId]` for the event duration and pay if still in-server at delivery).
