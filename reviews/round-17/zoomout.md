# Round 17 Review — Zoom-Out Architect (`BRAINSTORM`)

## Findings

### 1. [Blocker] Restricted-market monetization rules contradict across 4 files
- **Where:** `docs/gdd/05-monetization.md` (Developer products), `docs/gdd/03-heroes-summons.md` (Two currencies), `docs/gdd/11-risks-alternatives.md` (Fresh Opus review), `design_draft.md` (CUJ 4, Target Files #5).
- **What is wrong:** `05` (updated per Opus policy review in `11`) hides Lucky Summoner, Luck potions, and Server Luck for `ArePaidRandomItemsRestricted`, removes Gems from Starter Pack ("hero and coins"), and changes VIP to "+25% coins". `03` and `design_draft.md` still state the old rule (Starter Pack gives 500 Gems; passes, potions, and Server Luck remain). Additionally, `05`'s Starter Pack "coins" amount and VIP's "+25% coins" have no numbers in `tools/economy.json` (`passes.vip` has no `coin_mult`), no formula in `02-combat-math.md`, and no handling in `Formulas.coinsPaid`.
- **Concrete fix:** Align `03` and `design_draft.md` to `05`'s policy rule. To avoid inventing unsimulated coin-grant formulas for Starter Pack and a restricted-only VIP branch (YAGNI), either hide Starter Pack for restricted markets or grant only `kaida_emberfang` at 49 R$ (0 coins), and add `restricted_coin_mult: 1.25` to `economy.json` `passes.vip` (used in `Formulas.coinsPaid` when `restricted` is true).

### 2. [Blocker] Starter Pack hero ID mismatch
- **Where:** `design_draft.md` (#5 `Products.luau`), `docs/gdd/05-monetization.md` (Developer products), `docs/gdd/11-risks-alternatives.md` (Author decisions).
- **What is wrong:** `design_draft.md` sets Starter Pack to `heroId = "hayate_tidecutter"`, which is the Day-7 login hero (`economy.json` `login.day7_first_week`). `05` and `11` lock the Starter Pack hero to **Kaida Emberfang** (`kaida_emberfang`).
- **Concrete fix:** Update `design_draft.md` #5 to `heroId = "kaida_emberfang"`.

### 3. [Blocker] Stale 8-hero count and stale VIP / Dojo numbers vs `economy.json` & `sim-v10-results.txt`
- **Where:** `docs/gdd/03-heroes-summons.md` (Duplicates, Launch roster), `docs/gdd/04-economy-progression.md` (Currencies, Offline Dojo), `docs/gdd/12-art-style.md` (Direction), `design_draft.md` (Overview).
- **What is wrong:**
  - `economy.json` `roster` is `[3, 2, 3, 2, 1]` (**11 heroes**), `03`'s table lists 11 heroes, and `sim-v10-results.txt` runs 11 heroes. `03`, `12`, and `design_draft.md` still say **8 heroes** (and `03` says "16 entries", actually 11 × 2 = 22).
  - `04` (Currencies, twice) still says VIP gives **500 Gems/day**, contradicting `economy.json` (`daily_gems: 150`), `05` (150/day), `11` (150/day), and `04`'s own pass table (150/day).
  - `04` (Offline Dojo) still prints `dojo_rate` as **0.003**, contradicting `economy.json` (`0.0015`), `11` (0.0015), and `sim-v10` (0.24× offline share).
- **Concrete fix:** Replace "8 heroes" with "11 heroes" (22 max entries) in `03`, `12`, `design_draft.md`; change `04` VIP daily Gems to `150` and Dojo rate to `0.0015`.

### 4. [Major] Soft-launch (V0.9) vs V1 build scope is ambiguous
- **Where:** `docs/gdd/00-master.md` (Locked decision #8 vs Launch scope), `design_draft.md` (Overview, CUJ 5–6, Target Files #13, #15, #18).
- **What is wrong:** `00-master.md` defers Mega-Pod, Auto-Delve, `LiveOps/Schedule`, Blood Bloom, and darkness past V0.9 soft launch (M1–M4), yet `design_draft.md` wires M5 hooks (`inMegaPod`, `setAutoDelve`, `buyDailyShop`, `LiveOps.isEnabled`) directly into M1–M4 `Lane.luau` and `Economy.luau`, and locked decision #8 mandates building weeks 1–2 code before launch.
- **Concrete fix:** State explicitly in `design_draft.md` whether M5 is built *after* the M4 soft-launch gate (meaning `Lane` and `Economy` omit `MegaPod`/`LiveOps`/`DailyShop` until M5) or *before* launch behind `enabledFeatures` flags (making V0.9 a config-only toggle).

### 5. [Major] Implementation weeds in `design_draft.md` alongside missing builder decisions
- **Where:** `design_draft.md` (#13 `Lane.luau`), `docs/gdd/02-combat-math.md` (Hazards), `docs/gdd/06-ux-hud-offers.md` (Offers #5).
- **What is wrong:** `design_draft.md` #13 dumps ~35 internal state fields and private helpers already in `02`/`09` (altitude drop), while builders still must decide:
  1. **Thorn-wave airborne tracking (`02`):** "kept current while airborne" requires either a heartbeat `Humanoid:GetState()` check or an `isAirborne` flag + `lastAirborne = now` on landing.
  2. **Restricted-market Starter Pack / VIP (`05`):** exact coin grant and `coin_mult` (see Finding #1).
  3. **Shop Starter Pack banner (`06`):** confirm the banner is hidden while `StarterPack.shownUtc == 0` (before Zone 1 boss).
- **Concrete fix:** Trim `design_draft.md` #13 to public `Lane` API + signals (point to `02`/`09` for internals); specify `isAirborne or (now - lastAirborne <= 0.45)` in `02`; explicitly hide the Starter Pack Shop banner when `shownUtc == 0`.

### 6. [Minor] Mega-Pod reward omission in `11-risks-alternatives.md`
- **Where:** `docs/gdd/11-risks-alternatives.md` (Author decisions).
- **What is wrong:** Lists Mega-Pod reward as "20 Gems and +25% server luck for 5 min", omitting `2 Trait Scrolls` (`economy.json` `reward_scrolls: 2`, `01`, `design_draft.md`).
- **Concrete fix:** Add "2 Trait Scrolls" to the row in `11`.
