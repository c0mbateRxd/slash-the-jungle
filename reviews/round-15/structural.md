# Round 15 Review — Structural Goldfish

## Findings

### 1. Major — `design_draft.md` (CUJ 6) vs `08-liveops-events.md` (Event switching) & `tools/economy.json`
- **Issue:** Direct contradiction on LiveOps polling cadence and lead time. `08-liveops-events.md` and `tools/economy.json` (`liveops_poll_s: 600`, `liveops_poll_jitter_s: 120`) specify a **10 min** poll (+ 0–120 s jitter) and writing scheduled events **≥ 15 min** before `startUtc`. `design_draft.md` CUJ 6 states `(or within 5 min if written later than 10 min before it)`, left over from an earlier revision.
- **Concrete fix:** Update `design_draft.md` CUJ 6 to `(or within 12 min if written later than 15 min before it)` so it matches `liveops_poll_s (600) + liveops_poll_jitter_s (120)`.

### 2. Major — `09-tech-architecture.md` (Mega-Pod rules) & `design_draft.md` (#13 `Lane`, #18 `MegaPod`, #20 `Bootstrap`)
- **Issue:** `PlayerRemoving` teardown order and carrier state cleanup across `MegaPod` and `Lane` are unspecified. `01-core-loop.md` requires a disconnecting pod carrier to drop the pod, and `10-launch-analytics.md` requires logging `megapod_join {completed = "no"}` when a participant leaves mid-event. If `Bootstrap` calls `Lane` cleanup before `MegaPod` handles disconnect, `MegaPod` loses the carrier/participant state. Additionally, `Lane.setMegaPod(player, false)` does not explicitly state that it clears `isCarrier` (resetting `WalkSpeed` from `22.4` to `32` and the `5.6 m/s` clamp to `8 m/s`) when the event ends or the pod is delivered.
- **Concrete fix:** Specify in `09-tech-architecture.md` and `design_draft.md` #20 that `Bootstrap`'s `PlayerRemoving` runs in reverse dependency order: `MegaPod.onPlayerRemoving(player)` (drops pod if carrier, logs `megapod_join` `completed = "no"`, removes from lane) → `Lane.cleanup(player)` (destroys world `PlaneConstraint` part) → `Economy.cleanup(player)` → `PlayerData.stop(player)`. State explicitly that `Lane.setMegaPod(player, false)` clears `isCarrier` and restores `WalkSpeed = 32`.

### 3. Minor — `08-liveops-events.md` (Event switching) & `design_draft.md` (#18 `LiveOps`)
- **Issue:** `08-liveops-events.md` specifies dropping malformed `events` entries when `eventId`, `startUtc`, or `endUtc` fail validation, but does not validate `params` values. A non-numeric `yieldMult`, `luckAdd`, `shinyMult`, or `megapodIntervalS` in `LiveOps/Schedule` will throw a Luau arithmetic error inside the schedule-apply path.
- **Concrete fix:** Require `LiveOps` to check `type(v) == "number"` for `yieldMult`, `luckAdd`, `shinyMult`, and `megapodIntervalS` (ignoring unknown `params` keys) and drop the bad event entry with `warn()` and `liveops_fetch_fail` if any known param is non-numeric.

### 4. Minor — `09-tech-architecture.md` (`Recall` remote) & `design_draft.md` (#13 `Lane`)
- **Issue:** Builder ambiguity on `Recall` hold cancellation timing and state clearing. `09-tech-architecture.md` states a hold completes after `2.5 s` if `serverX` moved `≤ 0.5 m` (`recall_still_m`) and no hazard hit, else `State` sends `recall = "cancelled"`. It does not say whether drift `> 0.5 m` or a hazard hit cancels `recallStart` immediately on Heartbeat or only at `2.5 s`, nor that `outOfSpore` and `setMegaPod(player, true)` clear `recallStart`.
- **Concrete fix:** Specify in `Lane` (`design_draft.md` #13) that Heartbeat checks `abs(serverX - recallStartX) > 0.5` each tick and cancels `recallStart` immediately (flushing `recall = "cancelled"`), and that `outOfSpore` and `setMegaPod(player, true)` clear `recallStart` without sending `cancelled`.

### 5. Minor — `design_draft.md` (#13 `Lane`) & `02-combat-math.md` (Server checks)
- **Issue:** `design_draft.md` #13 notes only `CharacterAdded while inLane = out of Spore`, omitting what `CharacterAdded` must do in the other two states (`hub` and `inMegaPod`).
- **Concrete fix:** State in `design_draft.md` #13 that every `CharacterAdded` sets `HipHeight` (`standing_root_y_studs = 3`), attaches `PlaneConstraint` (`z = 0`, or `40` only before `onMegaPodLeave`), and assigns the `Players` collision group; if `inLane`, it calls `outOfSpore`; if `inMegaPod`, it fires `onMegaPodLeave`; otherwise it places the character at hub spawn (`x = -5 m`).

### 6. Minor — `06-ux-hud-offers.md` (Offers)
- **Issue:** The Deep Lungs 3-run out-of-Spore streak resets on bank, Recall, or Rebirth, but does not state whether triggering the `lungs` offer (or setting `LastLungsOfferUtc`) resets the streak counter.
- **Concrete fix:** Reset `Economy`'s Deep Lungs out-of-Spore streak to `0` when `lungs` is added to `offers` (in addition to bank, Recall, and Rebirth).

## Numbers & Parity Check
- `tools/economy.json`, `tools/econ_sim.py`, and `docs/research/sim-v8-results.txt` match all quoted values in `00-master.md`, `02-combat-math.md`, `03-heroes-summons.md`, and `04-economy-progression.md` (medians, pass deltas, `odds(10)` sum/values, `bossHp(zone)` = `80 × columnHp(100 × zone + 1)`).
