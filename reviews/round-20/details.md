# Round 20 Review — Codebase Details

**GrassChopper-edge guardrails (00-master.md):** All 8 pass. No product, pass, or rule removes delve loss, flattens depth scaling, sells a free Recall, skips a boss, lets heroes cut for the player, or pushes offline/Auto income past the caps (sim v10: 0.24× median at 60 min/day, 0.50× at 10/20 min/day).

**Number & parity check:** `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v10-results.txt`, and `docs/gdd/04-economy-progression.md` match on all quoted milestones, pass effects, and revenue math. `SelfTest.server.luau` key-parity checks (`passes` keys, `zones` indices, `roster` counts `[3,2,3,2,1]`, `ftue_epic_id`, `starter_hero_id`, `login.day7_first_week`, `ultimate.overrides`) match `economy.json`.

---

## Findings

### 1. [Blocker] Endless-mode column 300 breaks `onCutBatch` after Zone 2 boss
- **Scope:** `docs/gdd/02-combat-math.md` ("Bosses", bullet 4)
- **Issue:** `onCutBatch` "first rewrites an entry for column `100 × (ZoneCleared + 1)` that is already dead to the boss index, then runs the boss rule, then the living-column advance." In V1 (`#zones = 2`), once `ZoneCleared == 2`, the lane continues endlessly under Zone 2 rules, so column `300` (`100 × 3`) is a normal vine column. Once column 300 dies, any client swing on it is rewritten to `-3` and then dropped by the boss rule (`zone <= #zones` fails for `3 <= 2`), blocking advance to column 301.
- **Fix:** Guard the rewrite with `if ZoneCleared < #zones` so endless-mode columns (`300`, `400`, …) use the normal living-column advance.

### 2. [Major] Contradiction on Slam airborne state (`Jumping or Freefall` vs `Freefall` only)
- **Scope:** `docs/gdd/09-tech-architecture.md` (Networking `Slam` row; "Movement and camera") vs `docs/gdd/01-core-loop.md`, `02-combat-math.md` ("Server checks"), and `design_draft.md` (#14 `Combat.luau`)
- **Issue:** `01`, `02`, and `design_draft.md` allow Slam while the Humanoid is `Jumping or Freefall`, whereas `09` specifies `Freefall` only. On Roblox, a quick double-tap on mobile fires while `Humanoid:GetState()` is still `Jumping` before apex, so `Freefall`-only will drop valid Slams.
- **Fix:** Update `09-tech-architecture.md` (both the `Slam` remote row and "Movement and camera") to `Jumping or Freefall`, matching `01`, `02`, and `design_draft.md`.

### 3. [Major] `Summon.addHero` signature omits Starter/Day-7 squad replacement flag
- **Scope:** `design_draft.md` (#16 `Summon.luau`) vs `docs/gdd/03-heroes-summons.md` ("Duplicates and storage")
- **Issue:** `03` specifies that a new Starter Pack or day-7 hero replaces the weakest squad member when the squad is full, whereas normal summons do not. `design_draft.md` #16 defines `addHero(profile, heroId, shiny)` with no parameter or flag to distinguish those grants from normal summons, and does not state that "stronger" compares `Formulas.heroBonus(hero)`.
- **Fix:** Specify `addHero(profile, heroId, shiny, replaceWeakest: boolean?)` in `design_draft.md` #16 (comparing `Formulas.heroBonus`), passed `true` by `Receipts` (Starter Pack) and `Economy` (day-7 login).

### 4. [Minor] Launch code in `Events.luau` has no code string or Gem amount
- **Scope:** `docs/gdd/09-tech-architecture.md` ("Soft-launch stubs") vs `design_draft.md` (#5 `Events.luau`)
- **Issue:** `09` states "Codes stay in More with one launch code in `Events.luau`", but `design_draft.md` #5 sets `codes = {}` and no file defines the code string, Gem reward, or `expiresUtc`. A builder must invent them.
- **Fix:** Either define the exact entry in `Events.luau` (e.g. `{code = "SLASH", gems = 100, expiresUtc = 0}`) or drop the launch code from `09` and keep `codes = {}` until `LiveOps/Schedule` ships.

### 5. [Minor] `OfferRules.canShow` trigger set and `State.offers` lifecycle need explicit bounds
- **Scope:** `docs/gdd/06-ux-hud-offers.md` (rule 3) and `design_draft.md` (#8b `OfferRules.luau`)
- **Issue:** `06` says `OfferRules.canShow(trigger, ctx)` "decides only the 2× Coins card and the client-side gates", without listing the exact `trigger` strings (`"coins2x"`, `"starter"`, `"lungs"`, `"keep_loot"`, `"crystals"`) or stating that `coins2x` checks `ctx.banksNoAfford >= Economy.offers.coins_card_banks` (3). Also, when `offer_view` removes `starter` or `lungs` from `State.offers`, the client must not close the currently open card until ×, purchase, or lane entry.
- **Fix:** List the exact `trigger` keys and `coins_card_banks` check in `design_draft.md` #8b, and note in #23 (`Hud.luau`) that an open offer card is closed only by ×, purchase, or `inLane`.
