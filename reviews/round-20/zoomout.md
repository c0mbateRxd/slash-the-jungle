# Round 20 Review — Zoom-Out (Skeptical Architect)

## GrassChopper-Edge Guardrails (`00-master.md`)
All 8 guardrails hold across `01`–`13`, `tools/economy.json`, `sim-v10-results.txt`, and `design_draft.md`. **0 Blockers**: Spore 0 loses 100% of the unbanked bag (Keep Loot 29 R$ is the only recovery), `ColumnCoins` and `SporeDrain` scale with depth, Recall costs a 2.5 s still hold or 25% below 30% Spore, cutting is central, hazards start at 40 m, bosses gate zones, Dojo offline income is 0.24× active at 60 min/day (0.50× at 10/20 min), and loops run 25 s–3 min.

---

## Findings

### 1. [Major] Contradiction: Keep Loot + Starter Pack on one hub return (`06-ux-hud-offers.md` vs `09-tech-architecture.md`)
- **What is wrong:** `06` line 91 states: *"On a hub return the order is: Keep Loot screen, then the Starter Pack card, then the auto-opening Upgrades panel, each waiting for the one before to close."* `06` line 111 contradicts this: *"Keep Loot and the Starter Pack never show on the same return to the hub: Keep Loot wins and the Starter card waits for the next return."* `09` line 97 agrees (`Economy` does not queue `starter` when `hasKeepLoot` is true).
- **Fix:** Remove *"then the Starter Pack card,"* from `06-ux-hud-offers.md` line 91.

### 2. [Major] YAGNI / Over-engineered trigger: Deep Lungs 3-run depth-clustering streak (`06-ux-hud-offers.md` § Offers, `economy.json`)
- **What is wrong:** `06` line 86 tracks a 3-run out-of-Spore streak where `max(depth) - min(depth) <= 10 m` (`lungs_card_runs: 3`, `lungs_card_depth_m: 10`), resets on bank/Recall/Rebirth/card-add, and pauses if `bag == 0` on the 3rd run. That is complex state for a once-a-day inline card.
- **Fix:** Trigger `lungs` on **2 consecutive out-of-Spore losses** with `bag > 0` (`lungs_card_runs: 2`; remove `lungs_card_depth_m`), keeping `lungs_cooldown_s: 86400`.

### 3. [Major] Builder gap: `LiveOps.grantServerLuck` in M1–M4 stub (`09-tech-architecture.md` vs `design_draft.md` #18)
- **What is wrong:** `design_draft.md` #18 marks `LiveOps.luau` as `[M5]` with an M1 stub, and `00` defers `LiveOps/Schedule` to M5. However, the 199 R$ Server Luck product ships in M4 soft launch (`00`, `05`) and calls `LiveOps.grantServerLuck(seconds)` (`03`, `09`). A builder treating `LiveOps` as a no-op stub until M5 will ship a broken 199 R$ product.
- **Fix:** In `design_draft.md` #18, explicitly mark `paidLuckUntil`, `megaPodLuckUntil`, and `grantServerLuck(seconds)` as **M1/M4 live logic**, not deferred to M5.

### 4. [Major] Builder gap: `TextChatService` chat tags unassigned (`04`, `05` vs `design_draft.md` #21–#24)
- **What is wrong:** `04` line 29 (`[R4]` tag) and `05` line 17 (gold `"VIP"` tag) use `TextChatService.OnIncomingMessage` reading `IsVip` and `Rebirths` player attributes (`09` line 133), but no file in `design_draft.md` #21–#24 owns it and `[R<n>]` has no colour.
- **Fix:** Assign `TextChatService.OnIncomingMessage` to `Hud.luau` (or `Bootstrap.client.luau`) in `design_draft.md` #23/#24, and set `[VIP]` to `#FFC83D` and `[R<n>]` to `#C8C8D8`.

### 5. [Major] Builder gap: `SelfTest.server.luau` module list (`09-tech-architecture.md` vs `design_draft.md` #20)
- **What is wrong:** `design_draft.md` #20 says `SelfTest` calls *"every shared and server `selfTest()`"*, without naming which server modules have `selfTest()` (only `Formulas`, `SummonOdds`, `Format`, `OfferRules`, and `DataSchema` specify one).
- **Fix:** List the exact 5 modules (`Formulas`, `SummonOdds`, `Format`, `OfferRules`, `DataSchema`) in `design_draft.md` #20 and state that `SelfTest` does not require `Bootstrap`.

### 6. [Major] Builder gap: `StarterPack` re-queue after lane entry (`06`, `09`, `design_draft.md` #15)
- **What is wrong:** `onLaneEnter` clears `Economy`'s pending `offers` list (`09` line 97). If `starter` is queued in the hub and the player enters the lane before `offer_view` fires, `StarterPack.shownUtc` remains `0`.
- **Fix:** State in `design_draft.md` #15 (`Economy.onHubReturn`) that `starter` is queued on any hub return without a Keep Loot bag whenever `MaxZoneEverCleared >= 1`, `now - joinUtc >= 60`, `StarterPack.shownUtc == 0`, and `not StarterPack.bought`.

### 7. [Minor] Omission & unused attribute: `Fx.luau` squad/proxies and `LeadHeroShiny` (`09` vs `design_draft.md` #22)
- **What is wrong:** `09` line 55 puts the local squad followers (2 studs apart, 0.8 s visual attack) and 12 lead-hero proxies in `Fx.luau`, but `design_draft.md` #22 omits both. Also `09` line 133 replicates `LeadHeroShiny`, yet `09` line 123 disables particles on proxies (Shiny's visual per `03` line 43).
- **Fix:** Add squad followers and 12 proxies to `design_draft.md` #22 (`Fx.luau`), and drop `LeadHeroShiny` from `09` line 133 (or specify a non-particle tint).

### 8. [Minor] Builder gap: `Darkness` cut-out asset and centring (`08-liveops-events.md` vs `design_draft.md` #23)
- **What is wrong:** `08` line 43 uses a full-screen `ImageLabel` radial cut-out for Darkness (> 200 m), but names no asset slot and omits screen positioning (the camera leads the player by 6 studs, so the player is not at screen centre).
- **Fix:** Add a `darknessMaskId` field to `Config/Zones.luau` (or `ReplicatedStorage.Assets`) and centre the cut-out via `Camera:WorldToViewportPoint(rootPart.Position)` in `design_draft.md` #23.
