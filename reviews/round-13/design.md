# Round 13 Design Critic Review

**Mode:** BRAINSTORM / Stress-Test (GDD `00`–`13`, `design_draft.md`, `economy.json`, `econ_sim.py`, `sim-v8-results.txt`).

## Blockers

### 1. `LastKeepLootBag` survives Rebirth (post-Rebirth coin injection)
- **Where:** `09-tech-architecture.md` (Data), `design_draft.md` (§15 `Economy`, §17 `Receipts`).
- **Issue:** Rebirth clears `PendingKeepLootBag` and resets `Coins` to 0, but does not clear `LastKeepLootBag`. If a player loses Spore with a large bag (e.g., 100B), declines or re-enters the lane (`PendingKeepLootBag = 0`, `LastKeepLootBag = 100B`), Rebirths, and then a delayed Keep Loot (29 R$) receipt processes, `Receipts` pays `LastKeepLootBag` into the new Rebirth—skipping the early-game reset.
- **Fix:** `Economy.rebirth` must set both `PendingKeepLootBag = 0` and `LastKeepLootBag = 0`.

### 2. Single `State.offer` key drops simultaneous offers
- **Where:** `06-ux-hud-offers.md` (Offers), `09-tech-architecture.md` (Networking → `State`).
- **Issue:** `State.offer` is a single one-shot key. If a player has killed the Zone 1 boss (`StarterPack.shownUtc == 0`) and then hits their 3rd consecutive out-of-Spore run within 10 m, `Lane` fires both `onOutOfSpore` (`offer = "lungs"`) and `onHubReturn` (`offer = "starter"`) in the same transition, overwriting one offer with the other.
- **Fix:** Change `State.offer` to `offers` (array, e.g., `{"lungs", "starter"}`), or have `Economy` defer `starter` until `PendingKeepLootBag == 0` (triggering it when Keep Loot closes or declines).

## Majors

### 3. Dojo double-payout on server crash within 60 s of join
- **Where:** `04-economy-progression.md` (Offline Dojo), `design_draft.md` (§15 `Economy`).
- **Issue:** `dojoPayoutOnJoin` credits up to 8 h of coins on join, sets `LastOnline = now` in memory, and refreshes it every 60 s. If the server crashes before the first 60 s save (ProfileStore only persists on periodic save, `Profile:Save()`, or `EndSession`), DataStore retains the old `LastOnline` and pays the same 8 h Dojo income again on rejoin.
- **Fix:** When `dojoPayoutOnJoin` credits `off > 0`, write `LastOnline = now` to `Profile.Data` immediately and call `Profile:Save()`.

### 4. Manual `Recall` while `Auto-Delve` is `on` creates an inescapable loop
- **Where:** `01-core-loop.md` (Auto-Delve), `design_draft.md` (§13 `Lane`, §21 `Autopilot`).
- **Issue:** `01` states Recall works while Auto is `on`, and Auto turns `off` only on out-of-Spore, hazard-forced retreat, Mega-Pod entry, or the hub toggle. Because banking sets `retreat` back to `on`, a player using Recall to stop for upgrades/Rebirth is immediately walked back into the lane (`x > 0`) by `Autopilot` before they can toggle Auto off.
- **Fix:** Completing a manual `Recall` (2.5 s hold or `-25%` tap) must set `Auto = off` (same path as `autoForceOff`), leaving the player in the hub.

### 5. `BestDepth` live-update owner and write rate unspecified
- **Where:** `04-economy-progression.md` (Rebirth), `design_draft.md` (§13 `Lane`, §15 `Economy`).
- **Issue:** `04` specifies `BestDepth = floor(serverX)` updates live even on failed runs, but neither `Lane` (§13) nor `Economy` (§15) in `design_draft.md` owns updating it. Pushing `BestDepth` via `PlayerData.pushState` on every new metre at 8 m/s (8 Hz) consumes almost the entire 10 Hz `State` budget per player.
- **Fix:** Assign `BestDepth` updates to `Lane`: track `max(BestDepth, floor(serverX))` in memory on `Heartbeat`, push to `PlayerData` at most once per 1 s (1 Hz) and on `onBank`/`onOutOfSpore`/`PlayerRemoving`.

### 6. FTUE Step 7/8 client-server race
- **Where:** `06-ux-hud-offers.md` (FTUE), `09-tech-architecture.md` (`ClientEvent`), `design_draft.md` (§15 `Economy`).
- **Issue:** Step 8 triggers when a player summons while `FtueStep == 7`, but Step 7 is set by the client via `ClientEvent {kind = "ftue", value = 7}`. If a fast player summons before `ClientEvent` arrives (or if it is dropped), `FtueStep` remains 6 and Step 8 never fires.
- **Fix:** Have the server set `FtueStep = 7` automatically when the player buys their first upgrade after `FirstBankDone`, or gate Step 8 on `FtueStep >= 6 and FirstBankDone`.

## Minors (Builder Decisions & Cross-Doc Friction)

- **Daily Shop potion grant (`08-liveops-events.md` vs `05-monetization.md`):** `08` defines slot 2 as a `+50% luck potion` (300 Gems) with the `> 2700 s` grey-out rule, but never states the duration added to `Potions.luck50`. Specify `Economy.json` `potions.luck50.seconds` (`900` s / 15 min).
- **`Recall` hub guard (`09-tech-architecture.md` Networking):** `Recall` remote table does not list `serverX > 0` and `not inMegaPod` as server rejections (only `01` mentions `inMegaPod` stops Recall). Add both guards to `Lane.recall`.
- **`Parity.json` unit wording (`02-combat-math.md` vs `design_draft.md` §3):** `02` says `Parity.json checks d = 99, 100, 101` while `design_draft.md` says `zoneAt for columns 100, 101, 102`. Both test the same boundary (`i = d + 1`), but `design_draft.md` should clarify `1-based column indices 100, 101, 102 (d = 99, 100, 101)`.
- **`Telemetry` field mapping (`10-launch-analytics.md`, `design_draft.md` §19):** `AnalyticsService:LogCustomEvent` uses `CustomField01`..`03` keys, not named keys (`reason`, `is_auto`, `zone`). Specify the deterministic field order per event in `Telemetry.luau`.
