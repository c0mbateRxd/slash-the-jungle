# Structural Review — Round 17 (BRAINSTORM)

## Blocker: Contradictory Monetization & Policy Rules Across Files
- **Affected Scope:** `docs/gdd/03-heroes-summons.md` (§Two currencies), `docs/gdd/04-economy-progression.md` (§Currencies, §Pass effects), `docs/gdd/05-monetization.md` (§Game passes, §Developer products), `design_draft.md` (§CUJ 4, §Target Files #5).
- **What is wrong:**
  1. **Restricted-market Starter Pack:** `03` (§Two currencies), `05` (Starter Pack table row), and `design_draft.md` (CUJ 4) state the 49 R$ Starter Pack grants **500 Gems** to restricted players. `05` (§Developer products prose, line 37) contradicts this: *"The Starter Pack grants only its hero and coins, and VIP gives +25% coins instead of its luck and Gem perks."* No coin formula or `coin_mult_restricted` key exists in `tools/economy.json` or `Products.luau`.
  2. **Starter Pack hero:** `05` (§Developer products) names **Kaida Emberfang** (`kaida_emberfang`), matching `11-risks-alternatives.md` (Author decisions). `design_draft.md` (§Target Files #5) specifies `starter {heroId = "hayate_tidecutter", crystals = 500}`, which collides with the Day-7 login hero (`economy.json` `login.day7_first_week`).
  3. **VIP daily Gems:** `economy.json` (`passes.vip.daily_gems: 150`), `docs/research/sim-v10-results.txt`, `04` (§Pass effects), and `05` (§Game passes) use **150 Gems/day**. `04` (§Currencies table, `Gems` and `Login streak` rows) still states **500/day**.
- **Concrete fix:**
  1. Set `04` (§Currencies) VIP daily Gems to `150` in both rows.
  2. Change `design_draft.md` (§Target Files #5) Starter Pack `heroId` from `"hayate_tidecutter"` to `"kaida_emberfang"`.
  3. Align `05` line 37 with `03` and CUJ 4 (500 Gems for restricted Starter Pack, or add explicit `coin_mult` / `coins` keys to `economy.json` `passes.vip` and `Products.luau` if coins are intended).

## Major: Missing Saved Key in `DataSchema` (`Hints`)
- **Affected Scope:** `docs/gdd/06-ux-hud-offers.md` (§FTUE), `docs/gdd/09-tech-architecture.md` (§Data), `design_draft.md` (§Target Files #11).
- **What is wrong:** `06` (§FTUE, line 111) requires three saved one-time hint booleans: `Hints {jump, skill, boss}`. `09` (§Data table) omits `Hints` completely. Because `DataSchema.luau` is built from `09` (§Data), `TEMPLATE` will lack `Hints`, breaking `Reconcile` and persistence.
- **Concrete fix:** Add `Hints {jump, skill, boss}` `[false, false, false]` to `09` (§Data, `Progress` or `Other` row).

## Major: Stale Roster Count (`8` vs `11`) and Dojo Rate (`0.003` vs `0.0015`)
- **Affected Scope:** `docs/gdd/03-heroes-summons.md` (§Duplicates and storage, §Launch roster), `docs/gdd/04-economy-progression.md` (§Offline Dojo), `docs/gdd/12-art-style.md` (§Direction), `design_draft.md` (§Overview, §Target Files #5).
- **What is wrong:** `economy.json` `roster` is `[3, 2, 3, 2, 1]` (**11 heroes**) and `dojo_rate` is `0.0015` (sim v10). `03` (lines 66, 69, 71), `12` (line 8), and `design_draft.md` (lines 12, 172) still say **8 heroes** / **16 entries**, and `04` (line 34) still prints `0.003` in the Dojo formula.
- **Concrete fix:** Replace `8` heroes / `16` entries with `11` heroes / `22` entries in `03`, `12`, and `design_draft.md`; update `0.003` to `0.0015` in `04` (§Offline Dojo).

## Major: `Lane.luau` Coupling & `KeepLoot` / `StarterPack` Ordering Gap
- **Affected Scope:** `docs/gdd/06-ux-hud-offers.md` (§Offers without pop-up spam), `docs/gdd/09-tech-architecture.md` (§Networking, §Folder layout), `design_draft.md` (§Target Files #13, #15).
- **What is wrong:**
  1. `06` (line 111) mandates: *"Keep Loot and the Starter Pack never show on the same return to the hub: Keep Loot wins and the Starter card waits for the next return."* On an out-of-Spore return, `Lane` fires both `onOutOfSpore` and `onHubReturn`. `Economy` listens to `onHubReturn` to queue `starter` in `offers`, but `Lane` exposes no `hasPendingKeepLoot(player)` getter in `design_draft.md` #13, so `Economy` cannot tell whether Keep Loot is active on that return.
  2. `Lane.luau` owns 25+ fields across two distinct modes (`personal` vs `inMegaPod`), forcing `inMegaPod` branches into `Heartbeat`, `CutBatch`, `Recall`, `CollectPod`, and `CharacterAdded`.
- **Concrete fix:** Pass `hasKeepLoot` in `Lane.onHubReturn(player, hasKeepLoot)` (or expose `Lane.hasPendingKeepLoot(player)`) and guard `Economy`'s `starter` queue on `not hasKeepLoot`. Add an explicit mode/state-transition table (`hub` / `personal` / `megapod`) in `09` to bound `Lane`'s branching.

## Minor: Structural & Formatting Deviations Builders Must Resolve
- **Affected Scope:** `docs/gdd/08-liveops-events.md` (§Event switching), `docs/gdd/09-tech-architecture.md` (§Networking, §Folder layout), `design_draft.md` (§Target Files #5, #18).
- **What is wrong:**
  1. `Events.luau` (`design_draft.md` #5) omits default `notes = {version = 0, text = ""}` and `codes = {}` needed by `InitState` before the first Open Cloud `LiveOps/Schedule` write.
  2. `09` (§Networking, line 97) still says `offer` (singular) in the `InitState` snapshot description, contradicting `offers` (list) in line 92 and `06`.
  3. `01` (lines 44, 52), `08` (line 34), and `09` (lines 95, 97, 112, 115) embed multi-branch state machines inside 300–500-word prose paragraphs instead of structured lists/tables.
- **Concrete fix:** Add `notes = {version = 0, text = ""}` and `codes = {}` defaults to `Events.luau`; rename `offer` → `offers` in `09` line 97; extract `Mega-Pod` and `Receipts` step lists into numbered blocks.
