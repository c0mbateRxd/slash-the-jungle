# Round 13 Implementation Readiness Review (Mode: BRAINSTORM)

**Number & parity check:** `00-master.md`, `04-economy-progression.md`, and `03-heroes-summons.md` match `docs/research/sim-v8-results.txt` (zone 1 boss 17.0 min, zone 2 boss 103.7 min, Rebirth 5 362.2 min, offline 0.21×, pass deltas −14%/−35%/−49%, luck-10 odds 49.6%/13.3%/33.3%/3.67%/0.067%).

## Findings

### 1. [Blocker] Mega-Pod `carry` has no client trigger or button
- **Files:** `01-core-loop.md` (Server event: Mega-Pod), `06-ux-hud-offers.md` (Button budget), `09-tech-architecture.md` (Networking), `design_draft.md` (#18, #22)
- **Problem:** `01` says "whoever touches it first carries it" and `06` locks the HUD to Skill + Recall + Jump (no Carry button). Yet `09` and `design_draft.md` require `MegaPodAction {action = "carry"}` (≤ 6/s) without specifying which client script sends it or how proximity spam is debounced.
- **Fix:** Remove `action = "carry"` from `MegaPodAction`. Have `MegaPod.luau` auto-assign the carrier on `Heartbeat` when a player in the lane has `Lane.getServerX(p)` within `pod_reach_m` (1.5 m) of `podX` and `regrab_cooldown_s` (1 s) has elapsed.

### 2. [Blocker] Rollback with an unknown `heroId` in `Squad` crashes combat and visuals
- **Files:** `03-heroes-summons.md` (Duplicates and storage), `design_draft.md` (#6, #14, #15, #16, #22)
- **Problem:** `03` states an unknown `heroId` (from a newer Saturday update after a rollback or during a staggered deploy) is kept in the save and ignored with 0 bonus. However, `Squad` stores `uid`s. If `Squad[1]` (or any slot) points to an unknown `heroId`, `Formulas.heroBonus`, `Combat.ultimate` (reads `template`/`rarity`), `Summon.addHero` (Dojo sort), and `LaneView` (lead proxy) will index `nil` in `Heroes.luau`.
- **Fix:** Specify an explicit `local cfg = Heroes[h.heroId]; if not cfg then return 0 / skip` guard in `Formulas.heroBonus`, `Combat.ultimate`, `Economy.dojoPayoutOnJoin`, and `LaneView` (fall back to default dummy look).

### 3. [Major] Schema migration hook and version stamp missing for future `SchemaVersion` bumps
- **Files:** `09-tech-architecture.md` (Data), `design_draft.md` (#11, #12)
- **Problem:** `PlayerData.start` kicks when `profile.Data.SchemaVersion > SCHEMA_VERSION`, then calls `Profile:Reconcile()`. `Reconcile` only fills missing keys; it never migrates existing values or updates `profile.Data.SchemaVersion`. If `SCHEMA_VERSION` ever bumps to 2, v1 profiles would never be migrated or stamped to 2.
- **Fix:** Add an explicit `MIGRATIONS` loop in `PlayerData.start` (empty in V1) that runs when `SchemaVersion < SCHEMA_VERSION` before `Reconcile()`, then sets `profile.Data.SchemaVersion = SCHEMA_VERSION`.

### 4. [Major] `Rebirth` forgets to clear `LastKeepLootBag`
- **Files:** `04-economy-progression.md` (Rebirth), `09-tech-architecture.md` (Data), `design_draft.md` (#15)
- **Problem:** `04` says Rebirth resets "any unclaimed Keep Loot bag." `09` splits this into `PendingKeepLootBag` and `LastKeepLootBag`, while `design_draft.md` only clears `PendingKeepLootBag`. A player who declines Keep Loot, Rebirths, and receives a late Keep Loot receipt would be paid pre-Rebirth coins post-Rebirth.
- **Fix:** `Economy.rebirth` must set both `PendingKeepLootBag = 0` and `LastKeepLootBag = 0`.

### 5. [Major] Contradiction: phantom "5-min gap" in `OfferRules.luau`
- **Files:** `06-ux-hud-offers.md` (Offers #3), `11-risks-alternatives.md` (Rejected in round 11), `design_draft.md` (#8b)
- **Problem:** `11` states `OfferRules.luau` names "which cards are exempt from the 5-min gap", but `06` never defines a 5-min gap and `ctx = {inLane, cardOpen, banksNoAfford, coins2xShown, ownedPasses}` has no timestamp field.
- **Fix:** Either delete the 5-min gap clause from `11`, or add `offer_gap_s: 300` to `economy.json` and `lastOfferUtc` to `ctx` in `06` and `design_draft.md`.

### 6. [Major] `FTUE` step 8 can be skipped by fast players
- **Files:** `06-ux-hud-offers.md` (FTUE step 8), `09-tech-architecture.md` (Networking `ClientEvent`), `design_draft.md` (#15)
- **Problem:** Step 8 triggers on a summon "while `FtueStep` = 7; server-set", but step 7 is sent by the client (`ClientEvent`). If a player summons right after step 6 before `ClientEvent(7)` arrives, step 8 never fires.
- **Fix:** Server advances `FtueStep` to 8 on any summon while `FirstBankDone == true and FtueStep < 8` (logging step 7 if skipped).

### 7. [Major] Missing rate limits for 8 remotes
- **Files:** `tools/economy.json` (`limits`), `09-tech-architecture.md` (Networking), `design_draft.md` (Non-Functional Requirements)
- **Problem:** `design_draft.md` says every remote validates rate via `economy.json → limits`, but `BuyUpgrade`, `SetSquad`, `AutoDelve`, `Claim`, `Rebirth`, `KeepLoot`, `UpdateSetting`, and `Recall` have no defined rate limits.
- **Fix:** Add `"default_remote_per_s": 10` to `economy.json` `limits` and apply it to all remotes without a specific cap.

### 8. [Minor] Remaining builder decisions to lock
- **45 s FTUE Epic across sessions (`04`, `09`):** `DataSchema` has no `FtuePlaySeconds` key. State explicitly that the 45 s timer resets per session until `FtueEpicGranted` is true (0 new keys), or add `FtuePlaySeconds [0]`.
- **`Events.luau` missing `notes` default (`08`, `design_draft.md` #5):** Add `notes = {version = 0, text = ""}` to `Events.luau` defaults so `InitState` never sends `nil`.
- **Join card dismiss (`06`):** State that the join card has only a "Collect" button (no `×`), preventing an uncollected `loginReady` state.
- **Storage cap 100 (`03`):** Clarify that at `#Heroes == 100`, duplicates of owned entries still merge into Awakening stars; only new entries convert to overflow Gems.
