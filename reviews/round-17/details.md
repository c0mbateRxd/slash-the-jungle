# Round 17 Review — Codebase Details (`details.md`)

1. **Blocker — Restricted-market Starter Pack & VIP perks contradict across GDD and `design_draft.md`, with missing numbers**
   - **Where:** `docs/gdd/03-heroes-summons.md` (Two currencies, lines 37, 39), `docs/gdd/05-monetization.md` (Developer products & restricted markets, lines 30, 37), `design_draft.md` (CUJ 4, line 70; `Products.luau`, line 172), `tools/economy.json`.
   - **What is wrong:** `03` line 37 states no Robux product adds Gems or luck for `ArePaidRandomItemsRestricted` players, and `05` line 37 states: *"Crystal packs, Trait Scroll packs, Lucky Summoner, Luck potions and Server Luck are hidden. The Starter Pack grants only its hero and coins, and VIP gives +25% coins instead of its luck and Gem perks."* However:
     - `03` line 39, `05` line 30, and `design_draft.md` lines 70 & 172 say the Starter Pack gives **500 Gems** to restricted players.
     - `design_draft.md` line 70 (CUJ 4) says *"passes, potions, Server Luck and Keep Loot remain"*, contradicting `05` line 37 (which hides Lucky Summoner, Luck potions, and Server Luck).
     - `03` line 39 says restricted players *"can still buy passes"* without excluding Lucky Summoner.
     - Neither `tools/economy.json` nor `02`/`05` defines **how many coins** the restricted Starter Pack grants, nor `vip.restricted_coin_mult` (`1.25`) or whether it multiplies `CoinsPaid` in `02-combat-math.md`.
   - **Fix:** Align `03`, `05`, `design_draft.md`, and `economy.json` to `05` line 37: hide Lucky Summoner, Luck potions, and Server Luck for restricted players; add `vip.restricted_coin_mult: 1.25` (applied in `CoinsPaid` when `restricted` and `Passes.vip`) and a concrete restricted Starter Pack coin grant (e.g., `starter.restricted_coins` = `max(1000, 100 * ColumnCoins(BestDepth))` or a fixed value) in `economy.json`.

2. **Blocker — Wrong Starter Pack hero in `design_draft.md`**
   - **Where:** `design_draft.md` (`Target Files`, item 5 `Products.luau`, line 172).
   - **What is wrong:** Specifies `starter {heroId = "hayate_tidecutter", crystals = 500}`. `05-monetization.md` line 30 and `11-risks-alternatives.md` line 172 lock the Starter Pack hero as **Kaida Emberfang** (`kaida_emberfang`) so it does not collide with the Day-7 login hero (`hayate_tidecutter` in `economy.json` line 303).
   - **Fix:** Change `heroId = "hayate_tidecutter"` to `heroId = "kaida_emberfang"` in `design_draft.md` line 172.

3. **Major — Stale launch hero count (8 vs 11) in `03`, `12`, and `design_draft.md`**
   - **Where:** `03-heroes-summons.md` (lines 66, 69, 71), `12-art-style.md` (line 8), `design_draft.md` (Overview line 12; `Heroes.luau` line 172).
   - **What is wrong:** `tools/economy.json` `roster` is `[3, 2, 3, 2, 1]` (**11** heroes, matching `sim-v10-results.txt` and the 11-row table in `03` lines 73–85), but all five places still say **8** launch heroes, and `03` line 66 says "at most **16** entries" (11 × 2 = **22**).
   - **Fix:** Update all 5 references from 8 to **11** heroes, and `03` line 66 from 16 to **22** entries.

4. **Major — Stale VIP daily Gems (500 vs 150) and Dojo rate (0.003 vs 0.0015) in `04-economy-progression.md`**
   - **Where:** `04-economy-progression.md` (Currencies, lines 20, 22; Offline Dojo, line 34).
   - **What is wrong:** `economy.json` (`vip.daily_gems: 150`, `dojo_rate: 0.0015`), `sim-v10-results.txt` (line 1), and `05-monetization.md` (line 17) use **150** Gems/day and **0.0015** Dojo rate, while `04` still prints **500/day** (lines 20, 22) and **0.003** (line 34).
   - **Fix:** Update `04-economy-progression.md` lines 20 & 22 to `150` and line 34 to `0.0015`.

5. **Major — M1–M4 soft-launch scope vs M1 `Bootstrap` wiring in `design_draft.md`**
   - **Where:** `design_draft.md` (item 20 `Bootstrap.server.luau` [M1], line 235) vs `00-master.md` (Launch scope, lines 93–94) and `design_draft.md` (item 18 [M5], line 225).
   - **What is wrong:** `00-master.md` defers `MegaPod` and `LiveOps/Schedule` to Saturday updates after the V0.9 (M1–M4) soft-launch gate, and `design_draft.md` puts `LiveOps.luau` and `MegaPod.luau` in `[M5]`, yet `Bootstrap [M1]` requires both and connects `onMegaPodLeave`.
   - **Fix:** Note in `design_draft.md` item 20 that `Bootstrap` wires `MegaPod` and `LiveOps` schedule polling in M5 (M1–M4 `LiveOps` uses static `Events.luau` defaults + `serverLuckUntil`).

6. **Minor — Unspecified empty-bag `onBank` / `banksNoAfford` edge case**
   - **Where:** `01-core-loop.md` (line 12), `06-ux-hud-offers.md` (lines 32, 88), `09-tech-architecture.md` (line 97).
   - **What is wrong:** Crossing `x <= 0` with `bag == 0` is not explicitly gated; a builder must decide whether it fires `onBank`, auto-opens Upgrades, or increments `banksNoAfford` for the 2× Coins offer.
   - **Fix:** Specify that `onBank` fires on `x <= 0` only when `inLane` is true and `bag > 0`.
