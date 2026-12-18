# Round 10 Implementation Readiness Review

Applied lens: Implementation Readiness Goldfish (`docs/egm/personas/implementation_readiness.md`). Checked `docs/gdd/00-master.md` through `13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, and `docs/research/sim-v7-results.txt`.

## Contradictions & Readiness Gaps

### 1. [Blocker] FTUE Epic (`ryo_thunderstep`) skipped if player banks before 45 s
- **Where:** `04-economy-progression.md` (Currencies), `06-ux-hud-offers.md` (FTUE), `09-tech-architecture.md` (Networking `ClientEvent`), `docs/research/sim-v7-results.txt`.
- **Issue:** `sim-v7-results.txt` puts the median first upgrade at 22 s. A player who banks and buys an upgrade before 45 s advances `FtueStep` to 6. `04` grants `ftue_epic_id` (`ryo_thunderstep`) at 45 s only "if `FtueStep` < 4", so fast players never get Ryo.
- **Fix:** Add `FtueEpicGranted` `[false]` to `DataSchema.luau`. Grant `ryo_thunderstep` at 45 s of session play (or on first bank if earlier) whenever `not FtueEpicGranted`, then set `FtueEpicGranted = true`.

### 2. [Blocker] `ProcessReceipt` vs `ProfileStore` join race
- **Where:** `09-tech-architecture.md` (Data/Receipts), `design_draft.md` (§17 `Receipts.luau`).
- **Issue:** Roblox can invoke `MarketplaceService.ProcessReceipt` immediately on join for a pending receipt before `PlayerData.start(player)` finishes `StartSessionAsync`. Neither `09` nor `design_draft.md` specifies waiting for the profile.
- **Fix:** At the start of `ProcessReceipt`, if `PlayerData.get(player) == nil`, yield (polling `onLoaded` or 0.1 s steps up to `receipt_wait_s = 15 s` while `player.Parent == Players`) before returning `NotProcessedYet`.

### 3. [Blocker] `Formulas.dojoPerSec` off-by-one and `bestDepth = 0` bug
- **Where:** `02-combat-math.md` (Units), `04-economy-progression.md` (Offline Dojo), `design_draft.md` (§6 `Formulas.luau`), `tools/econ_sim.py` (line 54).
- **Issue:** `02` defines `columnCoins(i)` as 1-based (`d = i - 1`), so `columnCoins(0)` evaluates `d = -1`. Meanwhile `econ_sim.py` line 54 calls `coin(s.best)` (0-based depth, where `coin(0) = 15`). Passing `bestDepth` (0-based metres) into `columnCoins(bestDepth)` is off by 1 column and breaks when `bestDepth == 0` (new life after Rebirth).
- **Fix:** Have `Formulas.dojoPerSec(idleHeroes, bestDepth)` call `columnCoins(bestDepth + 1)` so it matches `econ_sim.py` (`coin(0) = 15`).

### 4. [Major] First-session login reward vs FTUE suppression
- **Where:** `06-ux-hud-offers.md` (Offers without pop-up spam #1), `09-tech-architecture.md` (Networking `InitState`).
- **Issue:** `06` requires skipping the join card in the player's first session ("the login streak starts with the next session's card"), yet `LastLoginClaimUtc` defaults to `0`, which makes `loginReady` true on join unless gated.
- **Fix:** In `PlayerData`/`Economy`, set `loginReady = (profile.LastOnline > 0)` and reject `Claim {what = "login"}` while `LastOnline == 0`.

### 5. [Major] Client auto-swing trigger & Auto-Delve regrown-column skip
- **Where:** `01-core-loop.md` (The 3-minute loop, Auto-Delve), `02-combat-math.md` (Server checks), `design_draft.md` (§13 `Lane.luau`, §22 `LaneView.luau`).
- **Issue:** The docs do not specify when the client auto-swings: only while holding Move right, or whenever a living column/boss is within `reach_m` (`2 m`) ahead (necessary at stationary boss walls and for regrown columns on retreat, as in `econ_sim.py` lines 70–72). Also, `01` says Auto-Delve skips regrown columns, but `Lane.onCutBatch` has no server guard rejecting regrown columns while `auto ~= "off"`.
- **Fix:** Client auto-swings whenever a living target is in `[x, x + 2 m]` (except when `auto == "retreat"`). Server `Lane.onCutBatch` ignores columns with `cutAt[i]` set while `auto ~= "off"`.

### 6. [Major] `SummonResult` missing `DailyShop` slot 4; `Slam`/`Ultimate` Crit & charge rules
- **Where:** `02-combat-math.md` (Damage, Ultimates), `08-liveops-events.md` (Daily shop), `09-tech-architecture.md` (Networking `SummonResult`).
- **Issue:** `09` omits `BuyDailyShop` slot 4 (`featured_epic`, 800 Gems) from `SummonResult` triggers. `02` does not state whether `Slam` and non-field `Ultimate`s roll `Crit` (5% ×2) or whether `Slam` kills grant `+1%` Ultimate charge.
- **Fix:** Fire `SummonResult` on `BuyDailyShop` slot 4. Specify in `02` that `Slam` and `Ultimate` use non-crit `SwingDamage` (`Crit = 1`) and `Slam` grants `+1%` Ultimate charge per column cut (0% on boss hits).

### 7. [Minor] In-flight thorn waves at boss wall
- **Where:** `02-combat-math.md` (Bosses, Hazards), `tools/economy.json` (`boss.thorn_pause_m`).
- **Issue:** `02` pauses new thorn waves within `3 m` of a living boss, but leaves whether already-spawned waves freeze, despawn, or keep rolling at `12 m/s`.
- **Fix:** Despawn active thorn waves when `serverX >= zone * 100 - 3` while the zone boss is alive, and pause the spawn timer.

## Remaining Builder Decisions (Non-Blockers)
- `Heroes.luau`: exact `palette` hexes and `hair` part shapes per hero (within `12-art-style.md` ≤ 20 Parts budget).
- `Sounds.luau`, `Zones.luau`, `Products.luau`, and Darkness radial mask `ImageLabel`: Creator Store / Dashboard asset IDs filled during M1–M5 setup.
