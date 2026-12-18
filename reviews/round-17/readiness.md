# Implementation Readiness Review (Round 17)

## Blockers

### 1. Restricted-market monetization is contradicted and unbuildable
- **Scope:** `05-monetization.md` (§Developer products, §Restricted markets line 37), `03-heroes-summons.md` (§Two currencies line 39), `design_draft.md` (CUJ 4 line 70, #5 line 172, #17).
- **Problem:** Following `11-risks-alternatives.md` line 163, `05` line 37 hides Crystal packs, Trait Scroll packs, Lucky Summoner, Luck potions, and Server Luck for `ArePaidRandomItemsRestricted` players; Starter Pack grants hero + **coins**; VIP grants **+25% coins** instead of luck and Gems. However:
  1. `03` line 39, `05` line 30, and `design_draft.md` lines 70 & 172 still grant **500 Gems** on Starter Pack, and `design_draft.md` line 70 keeps **potions and Server Luck** visible.
  2. `05` line 37 gives **no coin formula or amount** for Starter Pack coins.
  3. `design_draft.md` #5/#17 lack a restricted-market branch for VIP (+25% coins) and Starter Pack coins, and `Products.luau` sets `starter.heroId = "hayate_tidecutter"` instead of `"kaida_emberfang"` (`05` line 30, `11` line 172).
- **Fix:** Align `03` line 39, `05` line 30, and `design_draft.md` lines 70 & 172 with `05` line 37; set `starter.heroId = "kaida_emberfang"`. Add `starter_restricted_coins_s = 1800` (× `dojoPerSec`, min `50000`) to `economy.json`, and wire `Passes.vip` restricted `+25%` coins in `Formulas.coinsPaid` and `Receipts.luau`.

### 2. One-time `Hints` have no schema, remote, or owner
- **Scope:** `06-ux-hud-offers.md` (§FTUE line 111), `09-tech-architecture.md` (§Networking `ClientEvent`, §Data), `design_draft.md` (#11, #15, #23).
- **Problem:** `06` line 111 requires saved `Hints {jump, skill, boss}` booleans, but `09` Data (`DataSchema.luau`) omits `Hints`, `09` `ClientEvent` only accepts `"ftue" | "offer_view"`, and `design_draft.md` assigns no writer.
- **Fix:** Add `Hints = {jump = false, skill = false, boss = false}` to `DataSchema.luau` (`09` Data). Extend `ClientEvent` (`09` & `Economy.clientEvent`) to accept `{kind = "hint", value = "jump" | "skill" | "boss"}`.

## Major

### 3. Hero roster is 8 in prose/plan vs 11 in `economy.json` and `03` table
- **Scope:** `03-heroes-summons.md` (lines 66, 69, 71), `12-art-style.md` (line 8), `design_draft.md` (lines 12, 172).
- **Problem:** Those lines still say **8 heroes** (and `design_draft.md` line 172 says 8 rows), while `economy.json` (`roster: [3, 2, 3, 2, 1]`), `03` lines 73–87, and `11` line 172 define **11 heroes**. `SelfTest` (#20) checks `Heroes.luau` against `roster`, so 8 rows fails `SelfTest`.
- **Fix:** Update "8 heroes" / "8 rows" / "16 entries" to **11 heroes** / **11 rows** / **22 entries** in `03`, `12`, and `design_draft.md`.

### 4. Stale VIP daily Gems and Dojo rate in `04-economy-progression.md`
- **Scope:** `04-economy-progression.md` (§Currencies lines 20 & 22, §Offline Dojo line 34).
- **Problem:** `04` lines 20 & 22 state VIP gives **500/day** (vs `economy.json` `daily_gems = 150`, `04` line 66, `05` line 17, `11` line 173). `04` line 34 states Dojo rate **0.003** (vs `economy.json` `dojo_rate = 0.0015`, `11` line 172, `sim-v10-results.txt` 0.24×).
- **Fix:** Update `04` lines 20 & 22 to `150/day` and `04` line 34 to `0.0015`.

### 5. `< 3 s` thorn-wave Recall block is unspecified in server/plan
- **Scope:** `06-ux-hud-offers.md` (line 111), `09-tech-architecture.md` (§Networking `Recall` line 72), `design_draft.md` (#13 `Lane.luau`).
- **Problem:** `06` line 111 forbids starting a Recall hold when a warned thorn wave is `< 3 s` away, but `09` `Recall`, `economy.json`, and `design_draft.md` #13 omit the server check and constant.
- **Fix:** Add `recall.wave_block_s: 3` to `economy.json`; specify in `09` line 72 and `design_draft.md` #13 that `Lane.recall("hold_start")` returns `State.recall = "cancelled"` if any wave's ETA (`atUtc - now + (waveX - serverX) / 12`) is `< 3 s`.

### 6. Rebirth 1–5 cosmetics lack config and client build specs
- **Scope:** `04-economy-progression.md` (§Rebirth line 29), `design_draft.md` (#5, #22, #23).
- **Problem:** `04` line 29 defines 5 Rebirth cosmetics (glow, banner, trail, title, vine skin), but `design_draft.md` has no config table or client rendering assignment for them.
- **Fix:** Add `RebirthCosmetics` (colours/titles for Rebirths 1–5+) to `design_draft.md` #5, rendered by `Fx.luau` and `Hud.luau`.

### 7. Soft-launch (M1–M4) vs post-gate (M5) boundary in `InitState`
- **Scope:** `00-master.md` (§Launch scope lines 91–94), `design_draft.md` (#12, #18, #20, #21).
- **Problem:** `00` ships M1–M4 before M5 (Mega-Pod, Auto-Delve, `LiveOps/Schedule`), yet `design_draft.md` #20 builds `InitState` from `LiveOps` and `MegaPod` without stating M1–M4 defaults.
- **Fix:** Specify in `design_draft.md` #20 that M1–M4 `Bootstrap` stubs `Events.luau` defaults, `inMegaPod = false`, and `autoDelve = "off"` until M5.

## Minor

### 8. Stale FTUE Spore-warning timestamp
- **Scope:** `10-launch-analytics.md` (line 12), `design_draft.md` (CUJ 1 line 55).
- **Problem:** Both say Spore warning at `1:30`, whereas `06` line 104 is `~0:12` (50% of 25 s base Spore).
- **Fix:** Change `1:30` to `~0:12` in `10` line 12 and `design_draft.md` line 55.
