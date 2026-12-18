# Round 10 Review: Codebase Details & Build Completeness

Checked `docs/gdd/00-master.md`–`13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, and `docs/research/sim-v7-results.txt` (all `sim-v7` numbers and `odds(10)` in `03`/`04` match the simulator).

## Blockers

### 1. `skipBelow` default `4 (Legendary)` contradicts rarity IDs and `05` free-skip rule
- **Where:** `docs/gdd/06-ux-hud-offers.md` (Settings), `docs/gdd/05-monetization.md` (Game passes), `design_draft.md` (`Heroes.luau`).
- **Issue:** `design_draft.md` maps rarities to `1–5` (1 Rare, 2 Epic, 3 Legendary, 4 Mythic, 5 Secret). `05` states free players can skip only **Rare and Epic** reveals, while Mythic/Secret always play (and Legendary is not free-skippable). `06` sets `skipBelow` default to `4 (Legendary)`. Implementing `rarity < 4` lets free players skip **Legendary (3)**, contradicting `05`, and mislabels `4` as Legendary.
- **Fix:** Set `06` `skipBelow` default and free-player max to `3` (skip below Legendary: Rare 1 and Epic 2 only); add `skip_below_free_cap: 3` to `economy.json`.

### 2. FTUE 45 s Epic (`Ryo`) is skipped when a player banks before 45 s
- **Where:** `docs/gdd/04-economy-progression.md` (Free summons), `docs/gdd/06-ux-hud-offers.md` (FTUE table), `docs/gdd/09-tech-architecture.md` (Data), `docs/research/sim-v7-results.txt`.
- **Issue:** `sim-v7-results.txt` and `06` step 3 hit the first affordable upgrade at **22 s**, prompting the player to return and bank (step 6, setting `FtueStep = 6` and `FirstBankDone = true`). `04` grants `ftue_epic_id` at 45 s only if **`FtueStep < 4`** and plays its full reveal at the first bank. Any player who banks at 22–44 s has `FtueStep >= 6`, never receives Ryo Thunderstep, and has already passed `FirstBankDone`.
- **Fix:** Replace the `FtueStep < 4` guard with a dedicated `FtueEpicGranted` boolean (default `false` in `DataSchema.luau`). If `FirstBankDone` is already `true` when 45 s arrives, play the `SummonResult` reveal immediately if in the hub, or on the next hub return.

## Majors

### 3. `cut_reject` alert (`> 2% of batches`) cannot be computed from telemetry
- **Where:** `docs/gdd/10-launch-analytics.md` (Telemetry, Alert thresholds), `docs/gdd/02-combat-math.md` (Server checks).
- **Issue:** `10` sets an alert at "`cut_reject` above 2% of batches", but `cut_reject` is throttled to 1 event per 10 s per player and no telemetry event or counter tracks total `CutBatch` count. On-call cannot compute the percentage.
- **Fix:** Either compute `rejects / batches` in server memory over a 60 s window (≥ 50 batches) and emit a `warn()` with `game.JobId` and place version when `> 0.02`, or change the `10` alert to an absolute threshold (e.g., `> 0.5` `cut_reject` events per active player-minute).

### 4. `Formulas.dojoPerSec` off-by-one trap with `columnCoins(i)`
- **Where:** `docs/gdd/02-combat-math.md` (Units), `docs/gdd/04-economy-progression.md` (Offline Dojo), `design_draft.md` (`Formulas.luau`).
- **Issue:** `02` defines `Formulas.columnCoins(i)` on 1-based column index `i` (`d = i - 1` inside), while `econ_sim.py` computes `coin(s.best)` using `bestDepth` in metres (`0..200`). `design_draft.md` lists `dojoPerSec(idleHeroes, bestDepth)` without specifying the `+ 1` offset; calling `columnCoins(bestDepth)` underpays by 1 column (and passes `d = -1` when `bestDepth = 0`).
- **Fix:** Specify in `04` and `design_draft.md` that `dojoPerSec` returns `0` for `bestDepth <= 0` and calls `columnCoins(bestDepth + 1)`.

### 5. `Lane.luau` (load order 4) cannot call `Economy` (8) or `Summon` (7) on first bank
- **Where:** `docs/gdd/09-tech-architecture.md` (Networking), `design_draft.md` (items 13, 15, 16, 20).
- **Issue:** `09` forbids requiring modules later in the load order (`Telemetry -> PlayerData -> LiveOps -> Lane -> Combat -> MegaPod -> Summon -> Economy -> Receipts`). Banking runs in `Lane.luau` (4), yet first bank must award `gems_first_bank` (50) and trigger the FTUE Epic's `SummonResult` reveal (`Summon`, 7).
- **Fix:** Expose `Lane.onBank(cb)` and wire `Economy`/`Summon` callbacks in `Bootstrap.server.luau` so `Lane` stays dependency-free above `LiveOps`.

### 6. `Telemetry.luau` enum assertions and `offer_view`/`offer_buy` triggers are incomplete
- **Where:** `docs/gdd/10-launch-analytics.md` (Telemetry), `docs/gdd/06-ux-hud-offers.md` (Offers), `design_draft.md` (item 19).
- **Issue:** `design_draft.md` states `Telemetry.luau` asserts all allowed field values from `10`, but `10` omits allowed value lists for `receipt.product`, `upgrade_buy.card`, `summon_roll.rarity`, `summon_roll.shiny`, `delve_end.reason`, `delve_end.zone`, and `boss_kill`. It also leaves unclear when `offer_view` fires for `crystals` (always visible in Summon) and whether `offer_buy` fires for Shop purchases.
- **Fix:** List every enum in `10` (`Products.luau` keys for `receipt.product`, `blade/lungs/speed` for `upgrade_buy.card`, etc.); fire `offer_view("crystals")` once per Summon screen open and `offer_buy` only from inline-card prompts.

## Minors

### 7. Prose constants missing from `economy.json` and stale header in `design_draft.md`
- **Where:** `tools/economy.json`, `docs/gdd/02-combat-math.md`, `04-economy-progression.md`, `06-ux-hud-offers.md`, `design_draft.md`.
- **Issue:** Locked Decision #7 puts every number in `economy.json`, yet hanging-thorn x half-width (`1 m`, `02`), thorn-wave spawn lead (`15 m`, `economy.json` `thorn_note`), Starter Pack join delay (`60 s`, `06`), and Deep Lungs cooldown (`86400 s`, `06`) are only in prose/notes. `04` also omits the playtime-Gem payout tick (e.g., `60 s` so VIP `5/min` is an integer), and `design_draft.md` line 4 still says `rounds 3–7 applied` instead of `3–9`.
- **Fix:** Add `hazards.hanging_half_width_m: 1`, `hazards.thorn_spawn_ahead_m: 15`, `offers.min_join_s: 60`, `offers.lungs_cooldown_s: 86400`, and `playtime_gems_tick_s: 60` to `economy.json`; update `design_draft.md` header to rounds 3–9.
