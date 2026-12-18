# Design Critic Review — Round 11 (BRAINSTORM)

Numbers in `00`–`05` match `tools/economy.json` and `docs/research/sim-v7-results.txt` (all milestones, pass effects, cap-10 odds, 1,744 R$ pass sum, and revenue math verified). Findings below cover architectural bugs, scale risks, contradictions, and unresolved builder decisions.

## Findings

### 1. [Blocker] Mega-Pod entry triggers immediate `x ≤ 0` exit
- **Where:** `01-core-loop.md` (Mega-Pod), `02-combat-math.md` (Server checks), `09-tech-architecture.md` (Mega-Pod rules).
- **Issue:** Entering the hub portal (`x = −10 m`) teleports the player to `x = 1 m, z = 40`. `09` states a player without the pod leaves by walking to `x ≤ 0` in that lane. `02` defines `teleport_grace_s` (0.5 s) only for hub return (ignoring `x > 0`), not for Mega-Pod entry. Before the client replicates the `x = 1 m` CFrame, its `−10 m` position pulls `serverX` at `9.2 m/s` (`8 × 1.15`) across `x ≤ 0` in ~0.11 s (7 frames at 60 Hz) and ejects the player.
- **Fix:** On Mega-Pod entry, set `serverX = 1`, `recentMinX = 1`, and apply a `0.5 s` (`teleport_grace_s`) entry grace that ignores reported `x ≤ 0` and suppresses the `x ≤ 0` exit check.

### 2. [Major] `PendingKeepLootBag` cleared on delve start can zero out a 29 R$ receipt
- **Where:** `09-tech-architecture.md` (Data), `design_draft.md` (§13 `Lane.luau`).
- **Issue:** `PendingKeepLootBag` is cleared by "decline, receipt, Rebirth, or the next delve." If a player starts the Keep Loot purchase prompt (29 R$) and walks into the lane or Rebirths before `ProcessReceipt` runs, `PendingKeepLootBag` resets to `0`, and `Receipts` grants `0` Coins for 29 R$.
- **Fix:** Block entering the lane (`serverX ≤ 0`) and Rebirth while `PendingKeepLootBag > 0` until the Keep Loot screen is resolved (declined or granted), and remove "the next delve" as a clear condition.

### 3. [Major] `LiveOps/Schedule` 5-min poll lacks jitter (thundering herd)
- **Where:** `08-liveops-events.md` (Event switching), `design_draft.md` (§18 `LiveOps.luau`).
- **Issue:** At 100K CCU (~8,333 servers), polling the single `LiveOps/Schedule` DataStore key on an unjittered `300 s` interval creates synchronized read spikes after updates or restarts.
- **Fix:** Add `0–30 s` random jitter per server (`300 + math.random(0, 30)` s) on each poll.

### 4. [Major] `Starter Pack` 60 s join timer can fire in the lane and drop the offer
- **Where:** `06-ux-hud-offers.md` (Offers), `design_draft.md` (§15 `Economy.luau`).
- **Issue:** On rejoin after killing the zone 1 boss (`StarterPack.shownUtc == 0`), `Economy` sends `offer = "starter"` at `60 s` after join. If the player is already in the lane at 60 s, `OfferRules.canShow` suppresses it (`inLane`), `offer_view` never fires, and the offer is lost until the next hub return.
- **Fix:** In `Economy`, if `Lane.getServerX(player) > 0` or `inMegaPod` at 60 s, defer `offer = "starter"` to `Lane.onHubReturn`.

### 5. [Minor] `PlaneConstraint` world part leaks on `PlayerRemoving`
- **Where:** `09-tech-architecture.md` (Movement and camera), `design_draft.md` (§13 `Lane.luau`).
- **Issue:** `09` creates one anchored world part per player on `CharacterAdded`, with no cleanup on respawn or `PlayerRemoving`.
- **Fix:** Create one part per player on `PlayerAdded`, reuse it on `CharacterAdded`, and `Destroy()` it on `PlayerRemoving`.

## Builder Decisions Left Open

1. **`Profile:Save()` in-flight check (`09` Receipts):** ProfileStore 1.0.3 has no public `IsSaving` flag. Specify tracking an `inFlight` boolean via `Profile.OnSave` / `Profile.OnAfterSave`.
2. **Daily Shop slot 4 ownership (`08` Daily shop):** Specify checking `shiny == false and stars >= 5` for the featured Epic, since the shop grants a normal copy (a player with only a Shiny 5-star should still be able to buy).
3. **`BestDepth` type (`04` Rebirth vs `design_draft.md` §6):** `04` defines `BestDepth` as `serverX` (float), while `econ_sim.py` uses integer `d`. Specify `BestDepth = math.max(BestDepth, math.floor(serverX))` so `dojoPerSec` matches `Parity.json`.
4. **Playtime Gems activity check (`01` Auto-Delve, `design_draft.md` §15):** Define "moved in the last 60 s" on the server as `math.abs(serverX - lastActiveX) >= 0.1` m (plus valid `CutBatch` hits) so holding left against `x = −15 m` does not count.
5. **Mega-Pod reward ownership (`design_draft.md` §18):** `MegaPod` (load order 6) cannot require `Economy` (order 8). State that `MegaPod` grants `Gems` and `TraitScrolls` directly via `PlayerData.pushState` (order 2).
