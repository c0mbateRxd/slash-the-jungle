# Design Critic Review — Round 12 (BRAINSTORM)

## Findings

### 1. [Blocker] Auto-Delve `retreat` → `off` rule contradicts "banks and repeats"
- **Where:** `docs/gdd/01-core-loop.md` §Auto-Delve; `docs/gdd/09-tech-architecture.md` §Networking (`State`).
- **What is wrong:** `01` states "only the server moves `retreat` to off (on bank or out of Spore)" and then states Autopilot "banks and repeats". If banking transitions `retreat` to `off`, Auto-Delve stops after a single run and never repeats.
- **Fix:** Specify `retreat` → `on` on a normal bank, and `retreat` → `off` only on out-of-Spore, hazard-forced retreat (`max_hazard_hits = 2`), Mega-Pod entry, or manual hub toggle.

### 2. [Blocker] `MegaPod` exit from `Lane` has no signal in the module load order
- **Where:** `docs/gdd/09-tech-architecture.md` §Networking; `design_draft.md` §Target Files 13, 18, 20.
- **What is wrong:** `Lane` (load order 4) cannot require `MegaPod` (order 6), and `Lane` owns `serverX` and `CharacterAdded` in both lanes. However, `Lane` only exposes `onBank`, `onOutOfSpore`, `onBossKill`, and `onHubReturn`. There is no signal when a player without the pod walks to `x ≤ 0` or resets (`CharacterAdded`) while `inMegaPod`.
- **Fix:** Add an `onMegaPodLeave(player)` signal to `Lane` (fired on `x ≤ 0` or `CharacterAdded` while `inMegaPod`) and wire it to `MegaPod.exitMegaPod` in `Bootstrap`.

### 3. [Major] Boss Slam cut-width contradiction and `weakStartUtc` initialization gap
- **Where:** `docs/gdd/02-combat-math.md` §Bosses (lines 56–57); `design_draft.md` §Target Files 13–14.
- **What is wrong:** Line 56 states "swings, Slams and Ultimates hit it with cut width", whereas line 57 states "(cut width does not apply to Slams)". A builder cannot decide whether a closed-window Slam deals `3×` or `3× × cutWidth`. Additionally, `weakStartUtc` starts "when the player first hits the boss", but `Lane` state omits `lastWeakWindow` (for `weak_hits_per_window = 1`) and does not specify whether `Combat` (`Slam` / `Ultimate`) initializes `weakStartUtc` if it lands the first hit.
- **Fix:** State that Slam never uses cut width on bosses (`3×` closed, `9×` once per open window); add `lastWeakWindow` (default `-1`) to `Lane` state; initialize `weakStartUtc = now` inside `Lane.damageBoss` whenever `weakStartUtc == 0` (covering swings, Slams, and Ultimates).

### 4. [Major] `LiveOps/Schedule` hot-key thundering herd at server start
- **Where:** `docs/gdd/08-liveops-events.md` §Event switching; `docs/gdd/09-tech-architecture.md` §Data.
- **What is wrong:** At 100K CCU (~8,333 servers), the 5-min poll adds 0–30 s jitter, but every server reads the same `LiveOps/Schedule` DataStore key at server start with no jitter. A Saturday update that restarts servers triggers ~8,333 simultaneous `GetAsync` calls on one key.
- **Fix:** Delay the initial startup `GetAsync` by `math.random(0, 15)` s (using `Events.luau` defaults until the read completes).

### 5. [Major] `KeepLoot` 29 R$ receipt can grant 0 coins on UI-decline race
- **Where:** `docs/gdd/09-tech-architecture.md` §Networking (`KeepLoot`) & §Data; `design_draft.md` §Target Files 17.
- **What is wrong:** Declining or closing the Keep Loot screen sets `PendingKeepLootBag = 0` immediately. If a player opens the 29 R$ Roblox purchase prompt, clicks Decline/× behind it, and then confirms the Roblox prompt, `Receipts` grants `0` coins for 29 R$.
- **Fix:** Client disables Decline/× while `PromptProductPurchase` is open (`PromptProductPurchaseFinished` re-enables); server retains `LastKeepLootBag` until the next delve starts (`x > 0`), so a late `keep_loot` receipt still grants the lost bag.

### 6. [Minor] Numbers missing from `economy.json` and builder ambiguities
- **Slam downward velocity (`60 studs/s`):** Listed only in prose (`02` line 106), missing from `tools/economy.json`. **Fix:** Add `"slam_down_studs_s": 60` to `economy.json`.
- **Ultimate charge rules (`02` lines 43, 52):** Never explicitly states `UltimateCharge` resets to `0` on cast, or whether a Slam on a boss adds `1%` charge. **Fix:** State `UltimateCharge = 0` on cast and `1%` per Slam on a boss.
- **Playtime Gems in Mega-Pod (`01` line 44):** Unclear if `MegaPodAction` cuts and Mega-Pod `serverX` movement satisfy the 60 s active check for 4 Gems/min. **Fix:** State explicitly whether `inMegaPod` counts toward playtime Gems (recommend yes: `MegaPodAction` cut updates the active timestamp).
- **`StarterPack.shownUtc` reliability (`06` line 87):** Setting `shownUtc` only on `ClientEvent {offer_view}` allows a disconnect before reporting to re-trigger the offer on rejoin. **Fix:** Set `StarterPack.shownUtc = now` on the server when `Economy` queues `offer = "starter"` in `State`.
- **`OfferRules.canShow` exemption (`06` line 91, `design_draft.md` 8b):** Clarify in `design_draft.md` that `OfferRules.canShow` exempts `keep_loot`, `lungs`, and `starter` from `offers.min_gap_s` (`300` s), applying the 5-min gap only to `coins2x`.
