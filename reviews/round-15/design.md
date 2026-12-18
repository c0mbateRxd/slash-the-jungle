# Design Review — Round 15 (Mode: BRAINSTORM)

## Findings

### 1. [Blocker] Mega-Pod spawn overlaps Column 1 and sits 0.5 m from exit
- **Files:** `docs/gdd/01-core-loop.md` (Server event: Mega-Pod), `docs/gdd/09-tech-architecture.md` (Mega-Pod rules), `tools/economy.json` (`megapod.spawn_x_m`).
- **Issue:** Column 1 spans `x ∈ [0, 1]`, and `Lane` clamps `serverX` to at most 2 m past the first living column while the client gives living columns collision. Spawning entrants at `x = 0.5 m` places all players inside Column 1's collider, where forward-only auto-swing (`> x`) may not target Column 1 and moving 0.5 m left (0.06 s at 8 m/s) immediately triggers the `x ≤ 0` exit.
- **Fix:** Place Mega-Pod columns 1–60 at `x ∈ [1, 61]` (column `i` spans `[i, i + 1]`) and keep `spawn_x_m = 0.5`, `deliver_x_m = 0.5`, exit at `x ≤ 0`.

### 2. [Major] `Receipts.luau` `inFlight` callback deadlock and save fan-out
- **Files:** `docs/gdd/09-tech-architecture.md` (Receipts), `design_draft.md` (File 17).
- **Issue:** `PlayerData.saveAndWait` relies on an unverified ProfileStore 1.0.3 `OnSave`/`OnAfterSave` `inFlight` flag. If a DataStore save fails and `OnAfterSave` does not fire as expected, `inFlight` can stall receipts for the full 15 s (`receipt_wait_s`). Furthermore, if multiple receipts arrive concurrently while a save is in flight, step (2) wakes all of them and has each call `Profile:Save()`, violating the "at most one queued save" rule. `PurchaseIdCache` eviction order at 50 entries is also unspecified.
- **Fix:** Replace the `inFlight` boolean with a per-player save-queue coroutine in `PlayerData.saveAndWait` that runs `Profile:Save()` sequentially, checks `LastSavedData.PurchaseIdCache` after each yield, and coalesces callers. Specify FIFO eviction (`table.remove(cache, 1)`) when `#PurchaseIdCache >= 50`.

### 3. [Major] `LiveOps/Schedule` poll interval contradiction and publish thundering herd
- **Files:** `docs/gdd/08-liveops-events.md` (Event switching), `docs/gdd/11-risks-alternatives.md` (Rounds 3 & 12), `design_draft.md` (CUJ 6), `tools/economy.json` (`liveops_poll_s`).
- **Issue:** `08` and `economy.json` (`600`) specify a **10 min** poll + 0–120 s jitter (up to 12 min) and **15 min** advance writes, but `11` (lines 45, 121) and `design_draft.md` (line 80) still state a **5 min** poll and **10 min** advance write. A 10 min advance write can miss `startUtc` under a 12 min poll. Additionally, `08` checks steady-state bandwidth (1.5 MB/min at 8,000 servers) but ignores the startup thundering herd when a publish restarts 8,000 servers within `liveops_start_jitter_s = 120` (~4,167 reads/min on one key).
- **Fix:** Update `11` and `design_draft.md` to 10 min poll / 15 min advance write, and increase `liveops_start_jitter_s` to `300` (5 min) since `Events.luau` provides safe defaults until the first read.

### 4. [Major] Playtime Gems hub-AFK loophole and tick ambiguity
- **Files:** `docs/gdd/01-core-loop.md` (Auto-Delve), `docs/gdd/04-economy-progression.md` (Currencies), `tools/economy.json` (`playtime_gems_tick_s`, `playtime_active_move_m`).
- **Issue:** `Lane.getLastActiveUtc` updates whenever `serverX` moves ≥ 1 m, which includes pacing inside the hub (`x ∈ [-15, 0]`), enabling risk-free AFK Gem farming (4–5 Gems/min). Builders also must guess whether the 60 s timer is a global loop or per-player, and whether toggling Auto off at 59 s pays a full 60 s tick.
- **Fix:** Count `serverX` movement toward `lastActiveUtc` only while `serverX > 0` (or on an accepted cut in `Lane`/`MegaPod`), and track playtime Gems via a per-player 60 s accumulator that pauses while Auto-Delve is not `off`.

### 5. [Minor] `skipBelow` range vs. Skip Summon Animation pass
- **Files:** `docs/gdd/06-ux-hud-offers.md` (Settings), `docs/gdd/09-tech-architecture.md` (Networking: `UpdateSetting`).
- **Issue:** `06` states the pass skips every reveal "whatever `skipBelow` says", while `09` validates `skipBelow` as integer `1–6` (clamped to `3` without the pass). A builder must decide whether the pass unlocks 4–6 in UI or overrides the setting.
- **Fix:** Clamp `skipBelow` to `1–3` for all players in `UpdateSetting`, and disable/hide the control in Settings when `Passes.skip_anim` is owned.

### 6. [Minor] Open builder decisions
- **Other-player hero proxies (`09` line 123, `12` line 8):** Specify how 12 pooled proxies render arbitrary `heroId` appearances without `Instance.new`/`Destroy` (e.g., one shared rig with recoloured Parts and all launch hair parts pre-parented, toggled via `Transparency`).
- **Save table shapes (`09` lines 107–110):** Specify whether `DailyShop.bought`, `RedeemedCodes`, and `SeenHeroes` are boolean sets (`{[key] = true}`) or arrays, so `Profile:Reconcile`, `InitState`, and client UI agree.
