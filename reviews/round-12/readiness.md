# Implementation Readiness Review (Round 12)

Reviewed `docs/gdd/00-master.md`–`13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, and `docs/research/sim-v7-results.txt` through the Implementation Readiness lens (actionability, contradictions, missing specs, and schema/migration/rollout safety).

---

## Findings

### 1. [Blocker] Auto-Delve repeat vs. turn-off contradiction
- **Where:** `docs/gdd/01-core-loop.md` §Auto-Delve; `docs/gdd/09-tech-architecture.md` §Networking (`State`).
- **What is wrong:** `01` states that Auto-Delve *"banks and repeats"*, yet in the same paragraph states *"only the server moves `retreat` to off (on bank or out of Spore). Running out of Spore or a hazard-forced retreat ends with Auto off."* If the server sets `autoDelve = "off"` on every bank, Auto-Delve never repeats.
- **Concrete fix:** Add `autoForceOff: boolean` to `Lane` state. Set `autoForceOff = true` only when `hazardHits >= 2` (`limits.max_hazard_hits` = 2) triggers `"retreat"`. On `onBank` while `autoDelve == "retreat"`, if `autoForceOff` is true, set `autoDelve = "off"` and clear `autoForceOff`; otherwise set `autoDelve = "on"` so the next run starts automatically. On `outOfSpore`, always set `autoDelve = "off"`.

### 2. [Blocker] `PendingKeepLootBag` lifecycle contradiction & undefined `bag` multiplier timing
- **Where:** `docs/gdd/02-combat-math.md` §Vines and bosses (`CoinsPaid`); `09-tech-architecture.md` §Networking (`KeepLoot`) & §Data; `design_draft.md` §13 (`Lane.luau`).
- **What is wrong:** `09` §Data states that while `PendingKeepLootBag > 0`, *"the player cannot leave the hub or Rebirth"*, whereas `design_draft.md` §13 says it is *"kept until decline, receipt, Rebirth or the next delve"*. Second, `09` (`KeepLoot`) says `ProcessReceipt` moves `PendingKeepLootBag` (*"coins already multiplied, as banked"*) into `Coins`, but neither `02` nor `design_draft.md` specifies whether `Lane`'s live `bag` holds raw `ColumnCoins(d)` (as in `econ_sim.py`) or `CoinsPaid` computed per cut. If `friends` or `yieldMult` changes mid-delve, cut-time vs. bank-time multiplication yields different totals and HUD `Bag` values.
- **Concrete fix:** Store raw `ColumnCoins(d)` in `Lane`'s `bag` (matching `econ_sim.py` lines 63, 74); display `bag * currentCoinMult` on the HUD; compute `PendingKeepLootBag = math.floor(bag * currentCoinMult)` (or `round`) in `Lane.outOfSpore`. Remove *"Rebirth or the next delve"* from `design_draft.md` §13 so `PendingKeepLootBag > 0` strictly blocks leaving the hub (`serverX <= 0`) and Rebirth until declined or granted.

### 3. [Major] `Slam` cut-width contradiction on bosses
- **Where:** `docs/gdd/02-combat-math.md` §Bosses (bullets 1 and 2).
- **What is wrong:** Bullet 1 says *"swings, Slams and Ultimates hit it with cut width"*, while bullet 2 says *"9× SwingDamage, once (cut width does not apply to Slams)"*. A builder must guess whether a closed-weak-point Slam multiplies by `cut width`.
- **Concrete fix:** Amend bullet 1 to *"swings and Ultimates hit it with cut width; Slams never use cut width"* (3× closed, 9× once per open 2.5 s weak-point window).

### 4. [Major] `Lane.setField` omits `fieldMult`, breaking squad swaps during Field Ultimates
- **Where:** `02-combat-math.md` §Ultimates; `09-tech-architecture.md` §Networking; `design_draft.md` §13 (`Lane.luau`).
- **What is wrong:** `Lane` stores `fieldUntil` and exposes `Lane.setField`, but no `fieldMult` field is specified. If a player swaps `Squad[1]` via `SetSquad` during the 5 s Field window, `Lane` cannot know the casting hero's rarity multiplier (`2×`–`6×`).
- **Concrete fix:** Define `Lane.setField(player, fieldMult, seconds)` (5 s from `Economy.json` `ultimate.templates.field.seconds`) storing both `fieldUntil` and `fieldMult`; `onCutBatch` uses `fieldMult` while `now < fieldUntil`, else `1`.

### 5. [Major] Missing `SchemaVersion` gate in `PlayerData.luau` (Migration & Rollout Safety)
- **Where:** `09-tech-architecture.md` §Data vs. `design_draft.md` §12 (`PlayerData.luau`).
- **What is wrong:** `09` requires older servers to reject newer profiles (`schema_mismatch_kick`, `"Update available, rejoin"`), and `10-launch-analytics.md` lists `schema_mismatch_kick` as an asserted event. `design_draft.md` §12 omits this check entirely. Running `Profile:Reconcile()` before checking `SchemaVersion` risks corrupting or silently dropping newer-schema keys during a rolling deploy.
- **Concrete fix:** In `PlayerData.start()`, immediately after `StartSessionAsync` and before `Reconcile()`, assert `if profile.Data.SchemaVersion > DataSchema.SCHEMA_VERSION then` log `schema_mismatch_kick`, end session, and kick with `"Update available, rejoin"`.

### 6. [Major] Unspecified server-side validation in `DailyShop` and incomplete `offer_buy` map in `Receipts`
- **Where:** `08-liveops-events.md` §Daily shop; `10-launch-analytics.md` §Telemetry; `design_draft.md` §15, §17.
- **What is wrong:** `08` defines UI grey-out rules for Daily Shop slot 2 (+50% luck potion when >2,700 s remain or luck ≥ 10) and slot 4 (5-star non-shiny Epic), but `design_draft.md` §15 does not require server-side rejection in `buyDailyShop`, allowing wasted Gems on lag/exploits. Separately, `design_draft.md` §17 maps only `deep_lungs → lungs` and `crystals_* → crystals` for `offer_buy`, omitting `starter → starter`, `keep_loot → keep_loot`, and `coins2x → coins2x`.
- **Concrete fix:** Reject `BuyDailyShop` server-side under the same cap/5-star rules (0 Gems spent); add all 5 trigger mappings to `Receipts.luau` and `PromptGamePassPurchaseFinished`.

### 7. [Minor] `Autopilot.luau` input override and `MegaPodState` active flag
- **Where:** `09-tech-architecture.md` §Networking (`MegaPodState`); `design_draft.md` §18, §21.
- **What is wrong:** `design_draft.md` §21 does not state how `Autopilot` overrides `Input.luau`'s `InputActionSystem` `MoveAction` without both calling `Humanoid:Move` every frame. `MegaPodState {laneHp, podX, carrier, timer}` lacks an `active: boolean` flag so clients know when the portal/lane is open.
- **Concrete fix:** Expose `Input.setAutoMode(on)` to disable `MoveAction` while `Autopilot` drives `Humanoid:Move`; add `active: boolean` to `MegaPodState`.
