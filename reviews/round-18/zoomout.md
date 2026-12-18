# Round 18 Review — Zoom-Out Architect

## Contradictions & Blockers

### 1. [Blocker] `LiveOps.luau` is deferred to M5, but V0.9 (M1–M4) cannot run or sell Server Luck without it
- **Files & Sections:** `docs/gdd/00-master.md` (Launch scope), `docs/gdd/03-heroes-summons.md` (Luck), `docs/gdd/05-monetization.md` (Developer products), `docs/gdd/09-tech-architecture.md` (Folder layout, Networking), `design_draft.md` (items 5, 18, 20).
- **What is wrong:** `00-master.md` defers M5 (`LiveOps` reader, Mega-Pod, Auto-Delve) until after the soft-launch gate, and `design_draft.md` tags `LiveOps.luau` as `[M5]`. However:
  1. `Bootstrap`, `Lane`, `Summon`, `Economy`, and `Receipts` all require `LiveOps` in load order 3 (`09-tech-architecture.md`).
  2. The **199 R$ Server Luck** product ships in V0.9 (M4) and calls `LiveOps.grantServerLuck(900)` (`03`, `05`, `design_draft.md` item 17).
  3. `00-master.md` says V0.9 reads codes from `Events.luau`, but `Events.luau` (`09`, `design_draft.md` item 5) defines no `codes` table (`codes` only exist in `LiveOps/Schedule`).
- **Concrete fix:** Move a minimal `LiveOps.luau` into **M1/M4** (exposing `current()`, `isEnabled()`, `grantServerLuck(900)`, and `codes`), add `codes = {}` to `Events.luau`, and defer only the `LiveOps/Schedule` DataStore poller to M5.

### 2. [Blocker] Contradictory Starter Pack grant for restricted markets
- **Files & Sections:** `docs/gdd/03-heroes-summons.md` (Two currencies), `docs/gdd/05-monetization.md` (Developer products table vs. restricted-markets paragraph), `design_draft.md` (CUJ 4, item 5).
- **What is wrong:** `03` (line 39), `05` (line 30), and `design_draft.md` say restricted players (`ArePaidRandomItemsRestricted`) receive **only the hero** (`kaida_emberfang`) from the 49 R$ Starter Pack. `05` (line 37) contradicts this: *"The Starter Pack grants only its hero and coins"*.
- **Concrete fix:** Delete *"and coins"* from `05-monetization.md` line 37 so all four documents specify hero-only.

## Architecture, YAGNI & Builder Ambiguities

### 3. [Major] Hero rig spec contradicts itself and omits animation/fallback details
- **Files & Sections:** `docs/gdd/03-heroes-summons.md` (Look), `docs/gdd/09-tech-architecture.md` (Performance), `docs/gdd/12-art-style.md` (Direction), `design_draft.md` (item 22).
- **What is wrong:** `03` specifies a ~12-part chibi rig with `Assets.Hair.<key>`. `12` specifies a 7-part R6-style `Motor6D` skeleton with no `Humanoid`, posed by `Fx` via CFrame. `09` provides a plain-Part fallback for `Assets.Hair`, `Pod`, `MegaPod`, and `Boss<zone>`, but defines no `Assets.HeroRig` fallback and leaves the builder to invent how `Fx` animates `Motor6D`s vs. CFrames for the 0.8 s squad attack and walking.
- **Concrete fix:** Drop `Motor6D`s for V1 (YAGNI). Define one 7-Part `Assets.HeroRig` template (or code-built fallback in `Fx.luau`) posed purely by CFrame bob/tilt in `Fx`.

### 4. [Major] Ambiguous "collapse twice" suppression rule in `06-ux-hud-offers.md`
- **Files & Sections:** `docs/gdd/06-ux-hud-offers.md` (Screen layout; Offers without pop-up spam step 3).
- **What is wrong:** Line 32 says the Upgrades panel auto-opens after each bank, then immediately states *"Any open offer card closes as soon as the player is in the lane (not a pop-up; it collapses with one tap and stays collapsed for the session if the player collapses it twice)"*. Line 91 then lists *"Upgrades panel collapsed twice"* in `OfferRules` `ctx`. A builder cannot tell whether collapsing twice suppresses the auto-opening Upgrades panel or offer cards.
- **Concrete fix:** Explicitly state in `06` lines 32 and 91 that collapsing the **Upgrades panel** twice disables only its auto-open on bank for the session, and never suppresses Keep Loot or Starter Pack.

### 5. [Major] Missing client reset rule for `LaneView` and `StarterPack.shownUtc` state sync
- **Files & Sections:** `docs/gdd/02-combat-math.md` (Server checks), `docs/gdd/09-tech-architecture.md` (Networking), `design_draft.md` (items 15, 22).
- **What is wrong:**
  1. `Lane` clears `hp`/`regrowAt`/`regrown` on hub return without sending `LaneDelta`s; `LaneView` has no stated trigger to reset its local predicted vine HP/regrowth cache.
  2. `Economy.clientEvent` sets `StarterPack.shownUtc` on `offer_view`, but `design_draft.md` item 15 omits pushing `StarterPack` via `PlayerData.pushState` so the Shop banner can start its 24 h (`86,400 s`) countdown.
- **Concrete fix:** (1) Specify in `design_draft.md` item 22 that `LaneView` clears its local vine/regrowth cache whenever `serverX <= 0` (outside teleport grace) or `inMegaPod` toggles. (2) Push `{StarterPack = profile.Data.StarterPack}` in `Economy.clientEvent`.

### 6. [Minor] `recall.wave_block_s` (3 s) is wider than maximum wave lifetime (2.05 s)
- **Files & Sections:** `docs/gdd/02-combat-math.md` (Hazards), `docs/gdd/06-ux-hud-offers.md` (FTUE), `tools/economy.json` (`recall.wave_block_s`).
- **What is wrong:** Thorn waves warn 0.8 s before spawning 15 m ahead at 12 m/s (`0.8 + 15/12 = 2.05 s` max travel time when standing still). Blocking Recall when a warned wave is `< 3 s` away simply blocks Recall whenever any wave is active.
- **Concrete fix:** Align `recall.wave_block_s` to `2.5` (matching `recall.hold_s = 2.5`) or state *"while any warned or active wave is ahead"*.

## Numbers Check (`economy.json` & `sim-v10-results.txt`)
- All sim v10 medians/p10/p90 in `00-master.md` and `04-economy-progression.md` (including pass reductions and `0.24×` offline share) match `docs/research/sim-v10-results.txt`.
- `05-monetization.md` VIP `5/min` matches `4 × 1.25` in `economy.json`; `02-combat-math.md` Slam `3×` / `9×` matches `slam_mult = 3.0` and `boss_weakpoint_mult = 3.0`.
