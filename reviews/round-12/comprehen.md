# Round 12 Review — Comprehension Goldfish

## Paraphrase
**What this proposes:** *Slash the Jungle* is a 2.5D side-view Roblox delve game: players walk right to auto-cut vine columns while Spore drains, then retreat or Recall to bank Coins. Coins buy 3 upgrade cards and Rebirths; Gems and Crystals summon original anime-archetype heroes whose bonuses multiply swing damage, while unused heroes earn offline Coins in the Dojo. V1 ships zones 1–2, 8 heroes, 6 passes, 12 products, a 15-minute Mega-Pod lane, and flags for Saturday weeks 1–2.

**How the system works, per the docs:** The client handles input, pooled visuals, and immediate swing/jump feedback; the server (`Lane`, `Combat`, `Economy`, `Summon`, `Receipts`) owns `serverX`, vine HP, token-bucketed `CutBatch` checks, `SummonOdds`, and `ProfileStore` saves. All numbers live in `Economy.json` (`tools/economy.json`) and are parity-checked by `tools/econ_sim.py` against `Formulas.luau` and `SummonOdds.luau`.

---

## Findings

### 1. [Major] `ClientEvent` rate limit drops simultaneous Keep Loot + Deep Lungs `offer_view` events
- **Where:** `06-ux-hud-offers.md` (Offers without pop-up spam), `09-tech-architecture.md` (Networking: `ClientEvent`), `10-launch-analytics.md` (Telemetry), `tools/economy.json` (`limits.client_event_per_s`)
- **What is wrong:** `06` states the Deep Lungs card renders on the *same* out-of-Spore screen as Keep Loot ("replaces nothing; Keep Loot stays"). `10` requires `offer_view` before `offer_buy` (120 s attribution window) for both `keep_loot` and `lungs`, and `06` sets `LastLungsOfferUtc` only when the client sends `ClientEvent {kind = "offer_view", value = "lungs"}`. However, `09` and `economy.json` limit `ClientEvent` to `1` per second per `kind` (`client_event_per_s = 1`). When both cards appear together, the second `offer_view` is rate-limited and dropped.
- **Concrete fix:** Set `client_event_per_s` to `3` in `economy.json` (and `09`), or set `LastLungsOfferUtc` and the 120 s attribution window server-side in `Economy.luau` when `Economy` emits `offer = "lungs"`.

### 2. [Major] `InitState` and `State` omit `LiveOps` `notes` and `enabledFeatures`
- **Where:** `06-ux-hud-offers.md` (Screen layout), `08-liveops-events.md` (Event switching), `09-tech-architecture.md` (Networking: `InitState`, `State`), `design_draft.md` (#23)
- **What is wrong:** The client requires `LiveOps/Schedule` `notes {version, text}` for the More → Update notes red dot (`06`), `enabledFeatures` `"daily_shop"` to show the Daily tab in Shop (`06`), and `"darkness"` to enable the beyond-200 m darkness overlay (`08`, `design_draft.md`). `09` `InitState` and `State` list only `live events` and `serverLuckUntil`, omitting `notes` and `enabledFeatures`.
- **Concrete fix:** Add `notes` (`{version, text}`) and `enabledFeatures` (`{string}`) to `InitState` and to `State` patches whenever `LiveOps.luau` polls a changed schedule.

### 3. [Major] `CollectPod {index}` is undefined as 0-based or 1-based
- **Where:** `02-combat-math.md` (Hazards and pods), `09-tech-architecture.md` (Networking: `CollectPod`), `design_draft.md` (#6, #13)
- **What is wrong:** Pods spawn "one per 15 m from 10 m" (`first_m = 10`, `spacing_m = 15`), and the server validates `CollectPod {index}` within `1.5 m` of `serverX`. Neither the GDD nor `design_draft.md` states whether `index = 1` is at `10 m` (`10 + 15 × (index − 1)`) or `index = 0` is at `10 m` (`10 + 15 × index`). A client/server mismatch breaks all pod collection.
- **Concrete fix:** Specify 1-based `index ≥ 1`, `x = first_m + spacing_m × (index − 1)` in `02-combat-math.md` and `Formulas.luau`, and assert `index = 1 -> 10` and `index = 2 -> 25` in `SelfTest`.

### 4. [Major] `SummonResult` field types (`rarity`, `starUp`) are ambiguous
- **Where:** `09-tech-architecture.md` (Networking: `SummonResult`), `03-heroes-summons.md`, `design_draft.md` (#16)
- **What is wrong:** `SummonResult` sends `{heroId, shiny, rarity, starUp, overflowGems}`. Across the GDD, `rarity` is both integer `1..5` (`Heroes.luau`, `06` `skipBelow`, `10` `summon_roll`) and string `"Rare".."Secret"` (`03`, `economy.json`), and `starUp` could be boolean or the resulting star level (`1..5`).
- **Concrete fix:** Define in `09`: `rarity` is integer `1..5`, `starUp` is boolean (`true` if an Awakening star was added), and `overflowGems` is integer `≥ 0` (`0` when not overflowed).

### 5. [Minor] Contradiction on `PendingKeepLootBag` vs Rebirth and "next delve"
- **Where:** `04-economy-progression.md` (Rebirth), `09-tech-architecture.md` (Data), `design_draft.md` (#13 `Lane.luau`)
- **What is wrong:** `04` states Rebirth works only "with no Keep Loot bag pending" yet also says Rebirth "resets ... any unclaimed Keep Loot bag." `09` blocks leaving the hub or Rebirthing while `PendingKeepLootBag > 0`, whereas `design_draft.md` says it is "kept until decline, receipt, Rebirth or the next delve."
- **Concrete fix:** Delete "any unclaimed Keep Loot bag" from `04` and "Rebirth or the next delve" from `design_draft.md` #13; state explicitly in `09` that `PendingKeepLootBag > 0` also blocks Mega-Pod portal entry.

### 6. [Minor] FTUE menu button visibility and `Settings` value types left to builder
- **Where:** `06-ux-hud-offers.md` (Screen layout, Settings, FTUE), `09-tech-architecture.md` (`UpdateSetting`)
- **What is wrong:** (a) FTUE step 7 says "after step 6: Summon button appears", leaving unstated whether `Squad` and `Shop` are also hidden until `FirstBankDone = true`. (b) `06` writes `lowGfx` and `shake` as `"auto"` or `on/off`, while `hideOtherHeroes`/`dmgNumbers` are booleans.
- **Concrete fix:** (a) Hide `Summon`, `Squad`, and `Shop` until `FirstBankDone` is true. (b) Specify `lowGfx` and `shake` accept `"auto" | true | false`.
