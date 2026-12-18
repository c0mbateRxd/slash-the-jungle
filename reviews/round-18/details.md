# Round 18 Review — Codebase Details & Observability (Mode: BRAINSTORM)

## 1. Blockers

### B1. Soft-launch M1–M4 build fails on missing M5 modules (`LiveOps`, `MegaPod`)
- **Files:** `docs/gdd/00-master.md` (Launch scope), `docs/gdd/09-tech-architecture.md` (Folder layout), `design_draft.md` (§15–20)
- **What is wrong:** `00-master.md` defers M5 (`LiveOps.luau`, `MegaPod.luau`, `Autopilot.luau`) until after the soft-launch gate, stating only that `Bootstrap` sends `Events.luau` defaults and `Lane`/`Economy` keep M5 hooks as no-ops. However, `design_draft.md` requires `LiveOps` and `MegaPod` in `Bootstrap` (`[M1]`), connects `Lane.onMegaPodLeave` to `MegaPod.exitMegaPod`, has `Economy` (`[M2–M4]`) call `LiveOps.isEnabled("daily_shop")`, and has `Summon` (`[M3]`) and `Receipts` (`[M4]`) read `LiveOps.serverLuckUntil` / `LiveOps.grantServerLuck`. Building M1–M4 without M5 will fail at `require()`.
- **Fix:** Specify in `design_draft.md` (§18, §20) that M1 creates minimal stub `LiveOps.luau` (returning `Events.luau` defaults, `isEnabled() -> false`, `serverLuckUntil = 0`, `grantServerLuck` managing the `199 R$` Server Luck product timer) and `MegaPod.luau` (no-op `exitMegaPod`), or guard those `require()` calls in `Bootstrap` until M5.

### B2. `FirstBankDone == false` out-of-Spore free bank contradicts `Lane.outOfSpore` spec
- **Files:** `docs/gdd/01-core-loop.md` (The 3-minute loop), `design_draft.md` (§13 `Lane.luau`)
- **What is wrong:** `01-core-loop.md` states that before the first bank (`FirstBankDone` false), running out of Spore banks the bag for free so the FTUE never shows a paid Keep Loot prompt. `design_draft.md` §13 (`Lane.outOfSpore`) omits this check entirely: it unconditionally writes `PendingKeepLootBag` and `LastKeepLootBag` whenever `bag > 0` and opens the Keep Loot screen. A builder must guess whether `Lane` reads `FirstBankDone`, fires `onBank` (granting `+50` Gems and setting `FtueStep = 6`), or logs `delve_end.reason` as `out_of_spore` vs `bank`.
- **Fix:** In `design_draft.md` §13, specify: in `Lane.outOfSpore`, if `not profile.FirstBankDone` and `bag > 0`, bank the bag via `onBank` (paying coins + `50` first-bank Gems, setting `FirstBankDone = true`, `FtueStep = 6`), log `delve_end` with `reason = "out_of_spore"`, and skip `PendingKeepLootBag`.

## 2. Major

### M1. Contradiction: Starter Pack restricted-market grant
- **Files:** `docs/gdd/05-monetization.md` (Developer products vs Restricted markets), `docs/gdd/03-heroes-summons.md`, `design_draft.md` (CUJ 4, §5)
- **What is wrong:** `05-monetization.md` line 37 says *"The Starter Pack grants only its hero and coins"* for restricted markets, contradicting line 30 (*"hero only"*), `03-heroes-summons.md` (*"only its hero"*), and `design_draft.md` (*"only Kaida"*). No coin amount exists in `tools/economy.json` or `Products.luau`.
- **Fix:** Remove *"and coins"* from `05-monetization.md` line 37.

### M2. Observability / 3 AM Debuggability: `Telemetry` cannot access `PlayerData`'s `sessionId`
- **Files:** `docs/gdd/09-tech-architecture.md` (Folder layout, Data), `docs/gdd/10-launch-analytics.md` (Telemetry), `design_draft.md` (§19 `Telemetry.luau`)
- **What is wrong:** `10-launch-analytics.md` requires every failure `warn()` line to include `session id, game.JobId, place version and reason`. `09-tech-architecture.md` assigns `sessionId` creation to `PlayerData.start` (load order 2), but `Telemetry.luau` is load order 1 and cannot require `PlayerData`. No mechanism is specified for `Telemetry` (or `Lane`/`LiveOps`/`Receipts`) to read `sessionId`.
- **Fix:** Have `PlayerData.start` call `Telemetry.setSessionId(player, sessionId)` (and `Telemetry.clearSessionId(player)` on `PlayerRemoving`), or store it on `player:SetAttribute("SessionId", sessionId)`.

### M3. Telemetry blind spots on paid Trait Scrolls, Daily Shop, and Auto-Delve forced-off
- **Files:** `docs/gdd/10-launch-analytics.md` (Telemetry), `design_draft.md` (§13, §15, §16, §17)
- **What is wrong:**
  1. `RollTrait`/`ConfirmTrait` (`99`/`399 R$` Trait Scroll packs) have no `AnalyticsService` event in the 16-event schema, leaving scroll burn rate and `PendingTrait` abandon rate unobservable.
  2. `BuyDailyShop` logs `summon_roll` only for slot 3 (`45` Gems); slots 1 (`150`), 2 (`300`), and 4 (`800`) emit nothing.
  3. `Auto-Delve` forced-off (`autoForceOff` after `2` hazard hits) logs `delve_end` with `reason = "bank"`, making hazard-failure drop-offs indistinguishable from normal Auto-Delve banks.
  4. `Receipts.luau` lists `receipt.result = "error"` in `10-launch-analytics.md` but `design_draft.md` §17 never defines when `"error"` is logged (only `granted`, `cached`, `timeout`).
- **Fix:** Add `trait_roll` (`action`: roll/keep/discard, `rarity`/trait 1–6) and `daily_shop_buy` (`slot` 1–4) or fold into existing 100-event budget; add `auto_force_off` to `delve_end.reason` (still ≤ 8,000 combinations); specify `pcall` around `grant` in `Receipts.luau` to log `receipt` with `result = "error"` and `warn()`.

## 3. Minor

### m1. Stale comment in `tools/econ_sim.py`
- **File:** `tools/econ_sim.py` line 125
- **What is wrong:** Comment says `# login day 7 (play day 8): Hayate (the only Legendary)`, which is stale now that `economy.json` `roster` is `[3, 2, 3, 2, 1]` (3 Legendaries).
- **Fix:** Update comment to `Hayate (roster index 0)`.
