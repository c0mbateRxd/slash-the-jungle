# Round 13 Review — Zoom-Out Architect (Mode: BRAINSTORM)

## Findings

### 1. [Major] `OfferRules.luau` cannot enforce the per-trigger limits it claims to own
- **Files & Sections:** `docs/gdd/06-ux-hud-offers.md` (Offers without pop-up spam, rule 3), `design_draft.md` (Detailed Implementation Plan §8b)
- **What is wrong:** `design_draft.md` specifies `OfferRules.canShow(trigger, ctx)` as implementing "the per-trigger limits", yet `ctx` only contains `{inLane, cardOpen, banksNoAfford, coins2xShown, ownedPasses}`. It lacks `starterShownUtc`, `starterBought`, `lastLungsOfferUtc`, and `nowUtc`. Meanwhile `Economy.luau` already enforces `starter` (once per account) and `lungs` (once per `86400` s) server-side before sending `offer` in `State`. Only `coins2x` is actually decided by `ctx`.
- **Concrete fix:** Narrow `OfferRules.canShow(trigger, ctx)` to client-gating + `coins2x` (`banksNoAfford >= 3`, `not coins2xShown`, `not ownedPasses.coins2x`, `not inLane`, `not cardOpen`), and state explicitly that `starter` and `lungs` cooldowns (`86400` s) are server-owned in `Economy.luau`.

### 2. [Major] `State` one-shot `offer` key contradicts "clears on `offer_view` or leaving hub"
- **Files & Sections:** `docs/gdd/09-tech-architecture.md` (Networking → `State`), `design_draft.md` (§12 `PlayerData.luau`, §15 `Economy.luau`)
- **What is wrong:** `09` defines `offer` as a one-shot key ("always sent, never cached") and also says "a pending `offer` clears on its `offer_view` or when the player leaves the hub." If `PlayerData.pushState` sends uncached keys on every `State` flush (up to `10` Hz), a pending `offer` will spam the client until `offer_view` arrives. If it is sent only once, there is nothing to clear except an internal guard.
- **Concrete fix:** State that `Economy` calls `PlayerData.pushState(player, {offer = trigger})` once per trigger and holds an internal `pendingOffer` string only to suppress duplicate triggers until `ClientEvent {kind = "offer_view"}` or `inLane` becomes true.

### 3. [Major] Unthrottled `State` mutations from `Lane` Heartbeat/CutBatch
- **Files & Sections:** `docs/gdd/09-tech-architecture.md` (Networking → `State`), `design_draft.md` (§12 `PlayerData.luau`, §13 `Lane.luau`)
- **What is wrong:** `Lane` mutates `spore`, `bag`, `BestDepth`, and `UltimateCharge` on every `Heartbeat` or `CutBatch` (up to `60` Hz), while `PlayerData.pushState` is "the only sender of `State` (≤ 10 Hz)". Neither doc specifies where the `10` Hz (`0.1` s) dirty-patch batching lives, leaving the builder to choose between flooding `State` or inventing a flush timer.
- **Concrete fix:** Make `PlayerData` buffer dirty `patch` keys per player and flush at most once every `0.1` s (`1 / state_hz`), except `one-shot` keys (`recall`, `offer`) which flush immediately.

### 4. [Major] `Products.luau` `grant` schema is missing for 4 of 12 products
- **Files & Sections:** `design_draft.md` (§5 `Products.luau`, §17 `Receipts.luau`)
- **What is wrong:** `design_draft.md` defines `grant` examples for `crystals_*`, `scrolls_*`, and `starter`, but omits the `grant` table shape for `luck50`, `luck100`, `server_luck`, and `keep_loot`.
- **Concrete fix:** Specify `{potion = "luck50"}`, `{potion = "luck100"}`, `{serverLuck = true}`, and `{keepLoot = true}` in `Products.luau` so `Receipts.luau` dispatches purely by `grant` keys.

### 5. [Major] Missing rate limits for 9 client→server remotes
- **Files & Sections:** `docs/gdd/09-tech-architecture.md` (Networking), `tools/economy.json` (`limits`)
- **What is wrong:** `economy.json` defines `limits` for `CutBatch` (`5/s`), `Summon` (`2/s`), `RedeemCode` (`0.5/s`), `RollTrait` (`2/s`), `MegaPodAction` (`6/s`), `BuyDailyShop` (`2/s`), `MarkHeroSeen` (`2/s`), and `ClientEvent` (`3/s`), but leaves `BuyUpgrade`, `SetSquad`, `AutoDelve`, `Claim`, `CollectPod`, `Rebirth`, `KeepLoot`, `UpdateSetting`, and `Recall` with no rate limit.
- **Concrete fix:** Add `default_remote_per_s: 5` to `economy.json` `limits` and apply it to all client→server remotes without a specific limit.

### 6. [Minor] Dead spec: "other players' damage text" cannot exist in V1
- **Files & Sections:** `docs/gdd/09-tech-architecture.md` (Performance, line 119)
- **What is wrong:** `09` states "Above a 16.6 ms frame, other players' damage text is hidden too." However, `LaneDelta` is sent only to the lane owner, and `MegaPodState` contains no per-hit damage numbers, so other players' damage text never renders.
- **Concrete fix:** Delete the "other players' damage text" clause from `09` Performance so the builder does not implement unused culling logic.

### 7. [Minor] `SelfTest` omits hero-roster and hero-id parity checks
- **Files & Sections:** `design_draft.md` (§20 `SelfTest.server.luau`), `tools/economy.json` (`roster`, `ftue_epic_id`, `login.day7_first_week`)
- **What is wrong:** `SelfTest` checks zone and pass keys, but not that `Heroes.luau` rarity counts match `Economy.json` `roster` (`[3, 2, 1, 1, 1]`) or that `ftue_epic_id` (`"ryo_thunderstep"`), `day7_first_week` (`"hayate_tidecutter"`), and `Products.starter.grant.heroId` exist in `Heroes.luau`.
- **Concrete fix:** Add those two assertions to `SelfTest.server.luau`.

## Contradictions & Remaining Builder Decisions
- **Contradiction (`06` vs `09` on `offer_view`):** `06` table only mentions `offer_view` for `lungs` and `starter`, while `09` (`ClientEvent`) notes `keep_loot` and `lungs` can be viewed together and `10` lists `keep_loot` and `crystals` as `offer_view` triggers. Clarify whether `Hud` fires `offer_view` for `keep_loot` and `crystals` (once per Summon panel open) or only `lungs`/`starter`.
- **Builder decision (`01` vs `02` on `UltimateCharge`):** Neither file states whether `MegaPodAction {action = "cut"}` increments `UltimateCharge` (`+1%` per column) or only personal-lane cuts do. Decide explicitly (recommended: personal lane only, since Ultimates are disabled in Mega-Pod).
