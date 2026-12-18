# EGM Round 17 Design Review (Mode: BRAINSTORM)

## 1. Blocker — Restricted-market Starter Pack violates policy and lacks a coin amount
- **Files:** `docs/gdd/03-heroes-summons.md` (Two currencies), `docs/gdd/05-monetization.md` (Developer products), `design_draft.md` (CUJ 4, Target Files #5).
- **What is wrong:** `03` line 37 states that for `ArePaidRandomItemsRestricted` players, "no Robux product adds Gems or luck ... for them Gems are earned only." However, `03` line 39, `05` line 30, and `design_draft.md` lines 70 & 172 still state the 49 R$ Starter Pack grants **500 Gems** to restricted players. Meanwhile, `05` line 37 says the restricted Starter Pack "grants only its hero and coins," with no coin amount or formula in `economy.json` or `Products.luau`.
- **Fix:** Remove the 500 Gems grant from the restricted Starter Pack in `03`, `05`, and `design_draft.md`. Add a concrete coin grant to `tools/economy.json` (e.g., `"starter_restricted_coins_s": 1800` multiplied by `ColumnCoins(bestDepth + 1)`, minimum `15000` Coins) and wire `Products.luau` / `Receipts.luau` to it.

## 2. Blocker — Starter Pack hero contradiction (`hayate_tidecutter` vs `kaida_emberfang`)
- **Files:** `design_draft.md` (Target Files #5, #20), `docs/gdd/05-monetization.md` (Developer products), `docs/gdd/11-risks-alternatives.md` (Author decisions).
- **What is wrong:** `05` line 30 and `11` line 172 lock **Kaida Emberfang** (`kaida_emberfang`) as the Starter Pack hero specifically so it does not collide with the day-7 login hero (`hayate_tidecutter` in `economy.json` line 303). `design_draft.md` line 172 specifies `starter {heroId = "hayate_tidecutter", crystals = 500}`. Additionally, `design_draft.md` line 235 says `SelfTest` validates the Starter Pack hero against `Heroes.luau`, but `economy.json` has no `starter_hero_id` key.
- **Fix:** Change `design_draft.md` line 172 to `kaida_emberfang` and add `"starter_hero_id": "kaida_emberfang"` to `economy.json`.

## 3. Major — Soft-launch scope vs M5 milestone contradiction (Daily Shop & Codes)
- **Files:** `docs/gdd/00-master.md` (Launch scope), `docs/gdd/08-liveops-events.md` (Weekly update), `design_draft.md` (Overview, Target Files #15, #18).
- **What is wrong:** `00` line 93 puts **daily shop** and **codes from a config table** in Soft Launch (V0.9, M1–M4) and defers `LiveOps/Schedule` to Saturday updates (M5). However, `08` line 21 puts daily shop in Week 2, `design_draft.md` line 12 puts daily shop in M5, and `design_draft.md` line 215 gates `buyDailyShop` on `LiveOps.isEnabled("daily_shop")` (`LiveOps.luau` is M5). No config table for V0.9 codes is specified in `src/shared/Config/`.
- **Fix:** Either move `daily_shop` and codes out of V0.9 in `00-master.md` to match `08` and `design_draft.md`, or specify `src/shared/Config/Codes.luau` for M4 and default `daily_shop` to enabled in `Events.luau` (`LiveOps` stubbed in M4).

## 4. Major — Stale `500/day` VIP Gems and `0.003` Dojo rate in `04-economy-progression.md`
- **Files:** `docs/gdd/04-economy-progression.md` (Currencies, Offline Dojo), `tools/economy.json`, `docs/research/sim-v10-results.txt`.
- **What is wrong:** `04` lines 20 & 22 state VIP gives **500 Gems/day**, contradicting `04` line 66 (`150/day`), `05` line 17 (`150 Gems a day`), `11` line 173, and `economy.json` (`"daily_gems": 150`). `04` line 34 also states `dojo_rate` is **0.003**, contradicting `economy.json` (`0.0015`) and `11` line 172.
- **Fix:** Update `04` lines 20 & 22 from `500` to `150` and line 34 from `0.003` to `0.0015`.

## 5. Major — Stale hero count (`8` vs `11`) across GDD and `design_draft.md`
- **Files:** `docs/gdd/03-heroes-summons.md` (Duplicates, Launch roster), `docs/gdd/12-art-style.md` (Direction), `design_draft.md` (Overview, Target Files #5), `tools/economy.json`.
- **What is wrong:** `03` lines 73–87 and `economy.json` (`roster: [3, 2, 3, 2, 1]`) define **11** launch heroes, but `03` lines 66, 69, 71, `12` line 8, and `design_draft.md` lines 12 & 172 still say **8** heroes (and `03` line 66 says "16 entries" instead of 22).
- **Fix:** Replace `8` with `11` (and `16 entries` with `22 entries`) in `03`, `12`, and `design_draft.md`.

## 6. Major — Builder decisions left open (Rebirth cosmetics, Blade glow, Recall wave guard)
- **Files:** `docs/gdd/04-economy-progression.md` (Rebirth), `docs/gdd/12-art-style.md` (Performance), `docs/gdd/06-ux-hud-offers.md` (FTUE), `docs/gdd/09-tech-architecture.md` (Networking, Performance), `design_draft.md` (Target Files #22).
- **What is wrong:**
  1. `04` line 29 defines Rebirth 1–5 cosmetics (hub banner with player name, cutting trail, title tag, vine-skin set), but `09`, `12`, and `design_draft.md` specify no assets, placement, or code for them.
  2. `12` line 42 specifies 8 blade-glow steps (levels 1–40), but `09` line 120 (`ReplicatedStorage.Assets`) and `design_draft.md` (`Fx.luau`) omit the blade asset and glow scaling.
  3. `06` line 111 blocks Recall start when a thorn wave is `< 3 s` away, but `09` line 72 (`Recall` remote) and `design_draft.md` omit whether this is client-only (`Input.luau`) or server-enforced (`Lane.luau`).
- **Fix:** Defer Rebirth 2–5 cosmetics to Saturday updates (keep only Rebirth 1 blade glow colour in `Fx.luau`), add `Assets.Blade` to `09` line 120, and state in `09` line 72 that the `< 3 s` wave guard is client-only in `Input.luau` (server still cancels on hit).
