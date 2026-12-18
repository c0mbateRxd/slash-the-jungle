# Comprehension Review — Round 17

Lens: naive reader / fresh builder (`docs/egm/personas/comprehension.md`). Checked `docs/gdd/00-master.md` through `13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `docs/research/sim-v10-results.txt`, and `docs/LESSONS.md`.

## Contradictions Between Files

1. **[Blocker] Restricted-market grants & hidden products**
   - **Where:** `docs/gdd/03-heroes-summons.md` (Two currencies), `docs/gdd/05-monetization.md` (Developer products, line 37), `design_draft.md` (CUJ 4; §5 `Products.luau`).
   - **What is wrong:** `03` and `design_draft.md` state that restricted players (`ArePaidRandomItemsRestricted`) receive **500 Gems** from the Starter Pack and that **potions and Server Luck remain** available. `05` line 37 states the opposite: **Lucky Summoner, Luck potions, and Server Luck are hidden**, the Starter Pack grants **only its hero and coins** (no coin amount or formula is given anywhere), and VIP gives **+25% coins** instead of luck/Gems (not in `tools/economy.json` or `Receipts`). A builder cannot implement `Products.luau`, `Receipts.luau`, or the Shop UI without guessing.
   - **Fix:** Align all three files on one policy: keep `05`'s hidden list (hide Crystal packs, Trait Scrolls, Lucky Summoner, Luck potions, Server Luck), decide Starter Pack restricted grant (**500 Gems** per `03`, or an explicit coin amount such as `0` if Gems are disallowed), and add `vip.restricted_coin_mult: 1.25` to `economy.json` if keeping VIP's +25% coins.

2. **[Blocker] Starter Pack hero ID mismatch**
   - **Where:** `docs/gdd/05-monetization.md` (Developer products), `docs/gdd/11-risks-alternatives.md` (Author decisions), `design_draft.md` (§5 `Products.luau`).
   - **What is wrong:** `05` and `11` specify **Kaida Emberfang** (`kaida_emberfang`) so the Starter Pack hero is not the day-7 login hero (**Hayate Tidecutter**). `design_draft.md` §5 still specifies `starter {heroId = "hayate_tidecutter", crystals = 500}`.
   - **Fix:** Change `design_draft.md` §5 to `heroId = "kaida_emberfang"`.

3. **[Blocker] VIP daily Gems (`150` vs `500`)**
   - **Where:** `docs/gdd/04-economy-progression.md` (Currencies, lines 20 & 22) vs `tools/economy.json` (`passes.vip.daily_gems: 150`), `04` (Pass effects), `05` (Game passes), `11` (Author decisions).
   - **What is wrong:** `04` Currencies still says VIP pays **500/day** (`500 Gems are added to the same daily claim`), while `economy.json`, `05`, `11`, and sim v10 all use **150/day**.
   - **Fix:** Replace `500` with `150` in `04` lines 20 and 22.

4. **[Major] Launch hero count (`8` vs `11`)**
   - **Where:** `docs/gdd/00-master.md` (line 93), `docs/gdd/03-heroes-summons.md` (Duplicates, Launch roster), `docs/gdd/12-art-style.md` (Direction), `design_draft.md` (Overview, §5) vs `tools/economy.json` (`roster: [3, 2, 3, 2, 1]`).
   - **What is wrong:** Prose across four files still says **8 heroes** (and `03` line 66 says 8 heroes fill at most **16** storage entries), while `economy.json` and `03`'s table list **11 heroes** (`3+2+3+2+1`, max **22** storage entries).
   - **Fix:** Update all `8 heroes` references to `11 heroes` and `16 entries` to `22 entries` in `03`.

5. **[Major] Dojo rate formula (`0.003` vs `0.0015`)**
   - **Where:** `docs/gdd/04-economy-progression.md` (Offline Dojo, line 34) vs `tools/economy.json` (`dojo_rate: 0.0015`), `11` (Author decisions).
   - **What is wrong:** `04` line 34 still prints `0.003 × ColumnCoins(best depth this life)` instead of `0.0015`.
   - **Fix:** Change `0.003` to `0.0015` in `04` line 34.

## Builder Ambiguities & Comprehension Gaps

6. **[Major] Rebirth 1–5 cosmetics have no visual or implementation spec**
   - **Where:** `docs/gdd/04-economy-progression.md` (Rebirth, line 29), `docs/gdd/12-art-style.md`, `design_draft.md`.
   - **What is wrong:** `04` lists 5 Rebirth unlocks (1: blade glow colour, 2: hub banner with player name, 3: cutting trail, 4: title tag, 5: vine-skin set), but `12` and `design_draft.md` define no hub banner slot, title-tag UI, vine-skin asset/palette table, or client module handling them. A builder must invent all 5 visuals and placements.
   - **Fix:** Either specify exact hex palettes, UI/world anchor positions, and owning client modules (`Fx.luau` / `LaneView.luau` / `Hud.luau`) in `12` and `design_draft.md`, or scope Rebirth 1–5 to blade glow and trail colour tokens only.

7. **[Minor] Thorn wave jump window wording (`0.3 s` vs `0.45 s`)**
   - **Where:** `docs/gdd/02-combat-math.md` (Hazards, line 68) vs `tools/economy.json` (`thorn_jump_window_s: 0.45`).
   - **What is wrong:** `02` says "in the `0.3 s` before it (`lastAirborne ≥ now − 0.45 s`)".
   - **Fix:** Change `0.3 s` to `0.45 s` (`thorn_jump_window_s`) in `02`.

8. **[Minor] FTUE step 8 "second summon" phrasing**
   - **Where:** `docs/gdd/06-ux-hud-offers.md` (FTUE table, step 8).
   - **What is wrong:** Calls the first manual summon "second summon" without noting why, confusing a reader who only saw one summon button press.
   - **Fix:** Clarify: `first manual summon (2nd hero after the 45 s Epic)`.
