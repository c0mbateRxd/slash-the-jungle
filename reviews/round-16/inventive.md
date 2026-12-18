# Round 16 Review — Inventive Catalyst (BRAINSTORM)

## 1. [Major] Mega-Pod Occupancy Lock & Grief-Drop Deadlock
- **Files & Sections:** `01-core-loop.md` (Server event: Mega-Pod), `09-tech-architecture.md` (Mega-Pod rules), `tools/economy.json` (`megapod`)
- **Contradiction:** Scaling `hits_per_column` (`clamp(players_in_lane, 2, 6)`) by total lane occupancy rather than active cutters balances small vs. full servers, **but** makes the 90 s event unwinnable if passive players stand in the lane (e.g., 6 in lane locks columns at 6 hits; 1 active player at `swing_base = 2/s` needs `60 × 6 / 2 = 180 s > 90 s`). Also, two griefers can alternate 3 s idle / 1.5 m backward drops (`grief_regrab_s = 5 s`) to stall the 90 s timer.
- **Pattern:** **Dynamics** + **Beforehand Cushioning**.
  1. Compute `hits_per_column` on first hit from **active cutters** (players in the lane with a valid `MegaPodAction` cut in the last `5 s`), clamped to `[1, 6]` (`solo_hits = 1` if ≤ 1 active cutter, else `2..6`).
  2. Escalate `grief_regrab_s` per player within the event (`5 s → 15 s → 30 s`) on repeated idle/no-progress/backward drops.
- **Trade-offs:** `MegaPod.luau` tracks `lastCutUtc` and `griefDrops` per participant (trivial for `max_players = 12`).
- **IFR:** Column durability matches real cutting throughput; passive or griefing players cannot deadlock the 90 s timer.

## 2. [Major] LiveOps Poll Latency vs. Player-Count Code Split-Brain
- **Files & Sections:** `08-liveops-events.md` (Event switching without republishing), `09-tech-architecture.md` (Networking: `RedeemCode`)
- **Contradiction:** Polling `LiveOps/Schedule` every `600 s + 0–120 s` protects the DataStore per-key read budget (~1.5 MB/min at 8,000 servers), **but** creates up to a 12-minute split-brain window for `codes`: new servers accept a newly published code while older servers return `err = "invalid"`.
- **Pattern:** **Inversion** + **Beforehand Cushioning** (on-demand cache-miss pull). Keep the `600–720 s` background poll; in `RedeemCode`, if a code is missing from the cached schedule, trigger at most **one** rate-limited `GetAsync("Schedule")` refresh (`120 s` cooldown per server) before returning `"invalid"`.
- **Trade-offs:** Worst-case mistyped-code bursts across 8,000 servers add 1 read / 120 s / server (~8 MB/min, under the unverified 25 MB/min limit).
- **IFR:** New codes work on the first try across all servers without raising steady-state reads.

## 3. [Major] Receipt Save Coupling & Unverified ProfileStore Hooks
- **Files & Sections:** `09-tech-architecture.md` (Data: Join, Receipts), `10-launch-analytics.md` (Telemetry), `design_draft.md` (Item 12 & 17)
- **Contradiction:** Synchronous `Profile:Save()` in `ProcessReceipt` prevents purchase loss on crash, **but** couples `Receipts` to ProfileStore 1.0.3's `OnSave`/`OnAfterSave` hooks (tagged `**UNVERIFIED**` in `09-tech-architecture.md`) and can stall up to `receipt_wait_s = 15 s` if ProfileStore snapshots `Profile.Data` before `OnSave` or throttles back-to-back saves, risking `NotProcessedYet` spikes (> 1% alert).
- **Pattern:** **Preliminary Action** + **Beforehand Cushioning**. Verify `ProfileStore 1.0.3` `OnSave`/`OnAfterSave` snapshot timing in M1 (not M4), and fail fast at `7.5 s` (`receipt_wait_s / 2`) if an in-flight save has not fired `OnAfterSave`, logging `api_fail` (`datastore`) and returning `NotProcessedYet`.
- **Trade-offs:** Slightly earlier `NotProcessedYet` retries during DataStore brownouts (handled by Roblox's retry loop).
- **IFR:** Every purchase persists in one verified snapshot without hanging or double-saving.

## 4. [Major] Auto-Delve Gem Starvation vs. Simulator Baseline
- **Files & Sections:** `01-core-loop.md` (Auto-Delve), `04-economy-progression.md` (Currencies), `tools/econ_sim.py`
- **Contradiction:** Setting `auto_delve.gems_per_min = 0` prevents AFK Gem farming, **but** penalizes players using Auto-Delve between 15-min Mega-Pods by cutting `4/min` playtime Gems (`240 Gems/day`) to zero, diverging from `econ_sim.py` (`4 Gems/min` continuously).
- **Pattern:** **Dynamics** / **Segmentation**. Set `auto_delve.gems_per_min = 2` (50% of active rate, matching `coin_mult = 0.5`), capped at `play_min_per_day = 60` min/day of Auto Gems.
- **Trade-offs:** Adds one counter (`AutoGemMinutesToday`) and requires updating `econ_sim.py` when Auto-Delve is modeled.
- **IFR:** Active play stays 2× more rewarding without starving Mega-Pod waiters of summons.

## 5. [Minor] Builder Gaps & Edge-Case Contradictions
- **Boss-boundary `CutBatch` fallback (`01-core-loop.md`, `02-combat-math.md`):** When column `100 × zone` is already dead and a lagged `CutBatch` sends `100 × zone`, the fallback rule advances to `100 × zone + 1` (blocked by the living boss) instead of the boss (`-zone`). **Fix:** In `Lane.onCutBatch`, if `index == 100 * (ZoneCleared + 1)` is dead and `recentMaxX >= zone * 100 - 3`, forward the swing to boss `-zone`.
- **FTUE Epic in-hub reveal (`04-economy-progression.md`, `09-tech-architecture.md`):** If `FirstBankDone == true` and `serverX <= 0` when the `45 s` grant fires, `onHubReturn` will not fire until the next run. **Fix:** Trigger `SummonResult` and set `FtueEpicRevealed = true` immediately when `serverX <= 0` at `45 s`.
- **`CutBatch` client cadence (`09-tech-architecture.md`, `design_draft.md`):** Client flush interval is unspecified. **Fix:** Flush `LaneView` `CutBatch` every `0.25 s` (4 Hz, under `cut_batches_per_s = 5`).
