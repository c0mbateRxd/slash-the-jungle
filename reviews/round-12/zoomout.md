# Round 12 Review — Zoom-Out (Skeptical Architect)

## Findings

### 1. Major — Contradiction & over-engineered hub-lock on `PendingKeepLootBag`
- **Files & sections:** `04-economy-progression.md` (Rebirth), `09-tech-architecture.md` (Data, Networking: `Rebirth`), `design_draft.md` (#13 `Lane.luau`, #15 `Economy.luau`).
- **What is wrong:** Three-way contradiction. `09` (`Data`) locks the player in the hub (`serverX <= 0`) and blocks `Rebirth` while `PendingKeepLootBag > 0`. `04` (`Rebirth`) says Rebirth *resets* any unclaimed Keep Loot bag, yet `09` (`Rebirth`) rejects Rebirth if one is pending. Meanwhile, `design_draft.md` (#13) says `PendingKeepLootBag` is "kept until decline, receipt, Rebirth or the next delve," which is impossible if `Lane` clamps `serverX <= 0`. Locking movement adds a cross-system clamp for an edge case.
- **Concrete fix:** Remove the `serverX <= 0` forward clamp and the Rebirth block on `PendingKeepLootBag > 0`. Clear `PendingKeepLootBag = 0` when the player declines, buys Keep Loot, Rebirths, or starts the next delve (`x > 0`).

### 2. Major — Speculative combinators in `LiveOps.luau`
- **Files & sections:** `08-liveops-events.md` (Event switching without republishing), `design_draft.md` (#18 `LiveOps.luau`).
- **What is wrong:** Locked Decision #8 requires pre-building weeks 1–2 code, which stays. However, `LiveOps/Schedule` adds `minPlaceVersion` gating, overlapping-event math (summing `luckAdd`, multiplying `yieldMult` and `shinyMult`, then taking `max` against Blood Bloom's `3`), and per-event exact-start timer arming. A solo dev running one scheduled event at a time does not need multi-event overlap combinators.
- **Concrete fix:** Evaluate at most **1** active scheduled event (first entry with `startUtc <= now < endUtc`) on the 300 s (+0–30 s jitter) poll, and drop `minPlaceVersion` and multi-event overlap math. Keep `Blood Bloom` (`shinyMult = 3`) as a simple `math.max(event.shinyMult, bloodBloomMult)`.

### 3. Major — Missing `Lane` API for `Auto-Delve` & `MegaPod` state ownership
- **Files & sections:** `01-core-loop.md` (Auto-Delve, Mega-Pod), `09-tech-architecture.md` (Networking, module order), `design_draft.md` (#13 `Lane.luau`, #15 `Economy.luau`).
- **What is wrong:** `09` enforces strict one-way require order (`Lane` 4 → `MegaPod` 6 → `Economy` 8). `Economy` handles the `AutoDelve` remote and `MegaPod` turns Auto-Delve off on portal entry, yet `Lane` owns `auto` (`off`/`on`/`retreat`) and `09` defines no `Lane.setAutoDelve(player, state)` method.
- **Concrete fix:** Add `Lane.setAutoDelve(player, mode)` to `Lane`'s public API in `09` and `design_draft.md` #13, or handle the `AutoDelve` remote directly in `Lane` (checking `PlayerData.get(player).AutoDelveUnlocked`).

### 4. Major — Client rendering of Bosses and Mega-Pod lane unspecified
- **Files & sections:** `02-combat-math.md` (Bosses), `12-art-style.md` (Direction), `design_draft.md` (#5, #22 `LaneView.luau`).
- **What is wrong:** `design_draft.md` #22 specifies a 40-part vine pool for personal columns, but never specifies how `LaneView` spawns, positions, or updates the Zone 1/2 Boss `MeshPart`s (≤ 4,000 tris), their weak-point visual (`weakStartUtc`), or the 60-column Mega-Pod lane and carried pod. Builders must invent asset storage (`ReplicatedStorage` vs `ServerStorage`), boss rig/model structure, and weak-point feedback.
- **Concrete fix:** Specify in `09` and `design_draft.md` #22 that Boss and Pod templates live in `ReplicatedStorage.Assets`, `LaneView` spawns one Boss model at `x = 100 * zone` (400 / 800 studs) when `ZoneCleared < zone`, toggles a glowing weak-point Part via `(GetServerTimeNow() - weakStartUtc) % 8 < 2.5`, and pools 60 Mega-Pod column parts at `z = 40`.

### 5. Minor — Dead 5-minute offer cooldown & restricted Starter Pack gap
- **Files & sections:** `06-ux-hud-offers.md` (Offers without pop-up spam), `05-monetization.md` (Developer products), `design_draft.md` (#5 `Products.luau`, #8b `OfferRules.luau`).
- **What is wrong:**
  1. `06` exempts Keep Loot, Deep Lungs, and Starter Pack from `min_gap_s = 300`, leaving `2× Coins` as the only card subject to it—even though `2× Coins` is already capped at once per session (`coins2xShown`). `lastCardUtc` and `min_gap_s = 300` do nothing.
  2. `design_draft.md` #5 defines Starter Pack grant as `{heroId = "hayate_tidecutter", crystals = 500}` without noting the `05`/`06` rule that restricted players (`ArePaidRandomItemsRestricted`) receive `500` **Gems** instead of Crystals.
- **Concrete fix:** Drop `min_gap_s` / `lastCardUtc` from `Economy.json` `offers` and `OfferRules.luau`. In `design_draft.md` #17 (`Receipts.luau`), explicitly convert `starter.crystals` to `Gems` when `restricted` is true.

## Numbers & Evidence Check
- `economy.json`, `econ_sim.py`, and `sim-v7-results.txt` match `00`, `02`, `03`, and `04` (first upgrade 22 s, zone 1 boss 13.5 min, zone 2 boss 76.8 min, Rebirth 1 90.8 min, Rebirth 5 326.8 min, offline Dojo 0.24×).
- `Auto-Delve`, `Ultimates`, `Slam`, `Pods`, and `Mega-Pod` are not modeled in `econ_sim.py` (`04` discloses this; all speed players up).

## Remaining Builder Decisions
1. Whether `Upgrades` auto-collapse ("collapsed twice") resets per session or on manual open (`06`).
2. Exact Creator Store sound asset IDs (`07` / `Sounds.luau`) and Studio-built hero hair/palette details (`11` deferred to M3).
