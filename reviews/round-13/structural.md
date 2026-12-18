# Round 13 Review — Structural Goldfish (BRAINSTORM)

## 1. Blocker — `LastKeepLootBag` bypasses Rebirth reset
- **Files:** `04-economy-progression.md` (Rebirth), `09-tech-architecture.md` (Data: Daily), `design_draft.md` (§15 Economy, §17 Receipts)
- **Issue:** `04` states Rebirth resets "any unclaimed Keep Loot bag." `09` clears `PendingKeepLootBag` on Rebirth, but `LastKeepLootBag` is only cleared on "the next out-of-Spore" or a receipt. If a player runs out of Spore, declines Keep Loot (or leaves a Robux prompt open), Rebirths to 0 coins, and the Keep Loot receipt completes, `Receipts.luau` pays `LastKeepLootBag` (pre-Rebirth coins) into the post-Rebirth life.
- **Fix:** Clear both `PendingKeepLootBag = 0` and `LastKeepLootBag = 0` in `Economy.rebirth`.

## 2. Major — `CutBatch` and `CollectPod` lack `inMegaPod` guard
- **Files:** `01-core-loop.md` (Mega-Pod), `02-combat-math.md` (Hazards and pods; Server checks), `design_draft.md` (§13 Lane)
- **Issue:** `01` states `inMegaPod` disables personal Spore drain, hazards, banking, Recall, Slam, and Ultimates, but `02`'s `CutBatch` and `CollectPod` server checks never check `not inMegaPod`. While in the Mega-Pod lane (`serverX` 1–60 m, Spore > 0), a modified client can send `CutBatch` or `CollectPod` to farm personal Coins and 5–15 Gems per pod.
- **Fix:** Reject `CutBatch` and `CollectPod` in `Lane.luau` whenever `inMegaPod` is `true` (and count in `cut_reject`).

## 3. Major — Phantom "5-min gap" rule in `OfferRules.luau`
- **Files:** `11-risks-alternatives.md` (Rejected in round 11), `06-ux-hud-offers.md` (Offers without pop-up spam), `tools/economy.json` (`offers`), `design_draft.md` (§8b)
- **Issue:** `11` states `OfferRules.luau` "rules now name `ctx` and which cards are exempt from the 5-min gap." Neither `06`, `economy.json` (`offers`), nor `design_draft.md` defines a 300 s cooldown between offers or any exemption list. A builder has to guess whether to implement a 300 s gap.
- **Fix:** Either delete the "5-min gap" clause in `11` if dropped, or add `"offer_gap_s": 300` to `economy.json` `offers` and list the exempt cards (`keep_loot`, `crystals`) in `06`.

## 4. Major — One-shot `offer = "starter"` dropped when `cardOpen` is true
- **Files:** `06-ux-hud-offers.md` (Offers), `09-tech-architecture.md` (Networking: `State`), `design_draft.md` (§15, §23)
- **Issue:** `Economy` sends `offer = "starter"` as a one-shot key in `State` (60 s after join if in hub, or on hub return), and `09` clears it immediately. If `Shop`, `Summon`, or `PendingTrait` is open (`ctx.cardOpen == true`), `OfferRules.canShow` returns `false`, the client discards the one-shot `offer`, `offer_view` is never sent, and `StarterPack.shownUtc` remains `0` until a future delve and hub return.
- **Fix:** Have client `Hud` queue a received `offer` until `cardOpen == false` (discarding the queue only if `inLane` becomes `true`), or keep the pending offer server-side until `offer_view` or `inLane`.

## 5. Major — `Recall` vs `AutoDelve` state transition undefined
- **Files:** `01-core-loop.md` (Auto-Delve), `09-tech-architecture.md` (Networking: `Recall`)
- **Issue:** `01` notes Recall still works while Auto-Delve is `on`, and also states banking sets Auto-Delve back to `on`. It never defines whether a manual `Recall` (2.5 s hold or <30% Spore tap) sets `AutoDelve` to `off` or leaves it `on` (which would immediately auto-delve again upon banking).
- **Fix:** Specify in `01` and `09` that a completed `Recall` sets `AutoDelve` to `off`.

## 6. Major — FTUE step 7→8 race condition
- **Files:** `06-ux-hud-offers.md` (FTUE), `09-tech-architecture.md` (Networking: `ClientEvent`)
- **Issue:** `06` triggers step 8 on a summon "while `FtueStep` = 7; server-set," while `09` relies on the client sending `ClientEvent {kind = "ftue", value = 7}`. If a player summons right after `FirstBankDone` before `ClientEvent(7)` arrives, `FtueStep` is still `6` and step 8 is skipped.
- **Fix:** Have the server set `FtueStep = 7` immediately after `6` on `FirstBankDone` (or have step 8 accept `FtueStep >= 6`).

## 7. Minor — Config schema & `LiveOps` logging gaps for builders
- **Files:** `09-tech-architecture.md` (Folder layout), `design_draft.md` (§5), `08-liveops-events.md` vs `10-launch-analytics.md`
- **Issue:** (a) `Zones.luau` and `Heroes.luau` leave table keys (`palette`, `hair`, and the 4 hexes per zone from `12-art-style.md`) for the builder to invent. (b) `08` says `LiveOps` "writes an error line at 3" failures, whereas `10` says `liveops_fetch_fail` uses `warn()`.
- **Fix:** Fix exact keys (`Zones`: `{ground, vines, accent, bg1, bg2}`; `Heroes`: `palette = {primary, secondary, accent}`, `hairStyle`) in `09`/`design_draft.md`, and standardize `LiveOps` to `warn()` per failure plus `error()` at `liveops_fail_alert` (3).

## Numbers & Parity Check
Verified against `tools/economy.json`, `tools/econ_sim.py`, and `docs/research/sim-v8-results.txt`: `round3`, `columnHp`/`columnCoins` (`i = d + 1`), `bossHp` (`80 × columnHp(100 × zone + 1)`), `dojoPerSec` (`columnCoins(bestDepth + 1)`), `FinalLuck` (cap 10), `addHero` (5 stars + overflow Gems), and all sim v8 milestones (first upgrade 24 s, zone 1 boss 17.0 min, zone 2 boss 103.7 min, Rebirth 5 362.2 min, offline 0.21×) match `01`–`04` and `design_draft.md`.
