# Round 11 Review — Codebase Details (BRAINSTORM)

## Findings

### 1. Blocker — `SelfTest` key-equality check fails on `passes` and `ultimate.overrides`
- **Where:** `design_draft.md` (§Detailed Implementation Plan #20), `tools/economy.json` (`passes`, `ultimate.overrides`), `05-monetization.md` (§Game passes).
- **Issue:** `design_draft.md` #20 specifies that `SelfTest.server.luau` checks that `Economy.json` `zones`, `passes`, and `ultimate.overrides` have the **same keys** as `Zones.luau`, `Products.luau`, and `Heroes.luau`. In `tools/economy.json`, `passes` has 5 keys (`vip`, `coins2x`, `lucky`, `extra_slot`, `deep_lungs`) and omits `skip_anim`, whereas `Products.luau` / `05` has 6 passes. Meanwhile `ultimate.overrides` has only 1 key (`rootking_eon`) while `Heroes.luau` has 8.
- **Fix:** Add `"skip_anim": {}` to `Economy.json` `passes` so all 6 keys match `Products.luau`, and change `SelfTest` to assert `ultimate.overrides` keys are a **subset** of `Heroes.luau` keys.

### 2. Blocker — Mega-Pod entry at `x = 1 m` conflicts with hub exit without entry grace
- **Where:** `09-tech-architecture.md` (§Networking Mega-Pod rules, §Server checks), `design_draft.md` (#13, #18).
- **Issue:** Touching the Mega-Pod portal places the player at `x = 1 m, z = 40`, and `09` states a player without the pod leaves by walking to `x ≤ 0` in that lane. `Lane` moves `serverX` toward the client's reported `HumanoidRootPart.Position.X` each heartbeat; for `0.5 s` after teleporting, lagging client packets still report the portal (`x = -10 m`), pulling `serverX ≤ 0` and immediately ejecting the player. `teleport_grace_s` (`0.5 s`) is only specified for hub returns (ignoring `x > 0`), not Mega-Pod entry.
- **Fix:** Add a `0.5 s` (`teleport_grace_s`) Mega-Pod entry grace in `Lane` that ignores reported positions `≤ 0` immediately after `setMegaPod(player, true, ...)`.

### 3. Major — `Heroes.luau` and `Products.luau` schemas incomplete for one-pass build
- **Where:** `design_draft.md` (#5), `09-tech-architecture.md` (§Folder layout), `05-monetization.md` (§Developer products), `12-art-style.md` (§Direction).
- **Issue:** `09` names `ultimateTemplate` and `archetype` in `Heroes.luau`, while `design_draft.md` #5 names `template`, `name`, and `hair` (omitting `archetype` and accessory/VFX colours). Also `design_draft.md` #5 defines `Products.luau` entries as `{id, price}`, leaving grant payloads (Crystal amounts 300/900/2000/4500/10000, Scroll amounts 10/50, Starter Pack's `hayate_tidecutter` + 500 Crystals/Gems) unspecified in config.
- **Fix:** Lock `Heroes.luau` row keys to `{id, name, rarity, template, palette, hair, vfxColor}`, and add a `reward` table to each `Products.luau` product row (e.g., `crystals = 300`, `scrolls = 10`, `starter = {heroId = "hayate_tidecutter", crystals = 500, restrictedGems = 500}`).

### 4. Major — FTUE Epic reveal on rejoin / pre-45 s bank lacks a saved flag
- **Where:** `04-economy-progression.md` (§Currencies), `09-tech-architecture.md` (§Networking `SummonResult`, §Data).
- **Issue:** `04` states that if a player banks before 45 s, the Ryo reveal plays "at the next hub return or join", whereas `09` §Networking says it fires "at the first bank" and `DataSchema.luau` has only `FtueEpicGranted` (no reveal-pending flag). If Ryo is granted at 45 s and the player disconnects before returning to the hub, nothing tells the next server to play the reveal.
- **Fix:** Add `FtueEpicRevealed = false` to `DataSchema.luau` (`Progress`), set to `true` when `SummonResult` fires for Ryo on first bank, hub return, or join.

### 5. Major — Silent `PolicyService` / game-pass failures and unaggregated `liveops_fetch_fail`
- **Where:** `09-tech-architecture.md` (§Data), `10-launch-analytics.md` (§Telemetry).
- **Issue:** `09` fails closed on `PolicyService` errors (hiding Crystal/Scroll packs) and falls back to cached `Passes` on `UserOwnsGamePassAsync` errors with **no** `warn()` or telemetry—an outage silently zeroes Crystal revenue. Meanwhile `10` sets an alert threshold of "`liveops_fetch_fail` 3 polls in a row", but `liveops_fetch_fail` is only a per-poll `warn()`, not a counter or analytics event.
- **Fix:** Log `warn()` (`sessionId`, `JobId`, `PlaceVersion`) on `PolicyService` and `UserOwnsGamePassAsync` `pcall` errors; track consecutive `LiveOps` failures per server and log `error()` at `consecutiveFails >= 3`.

### 6. Major — Undecided builder details (`applyDash`, `StarterPack` in lane, `lowGfx` auto)
- **Where:** `02-combat-math.md` (§Ultimates), `06-ux-hud-offers.md` (§Settings, §Offers).
- **Issue:**
  1. `02` says `dash` stops "at the first column that survives" without stating `serverX` (front face `j - 1` vs `min(j + 2, ...)`).
  2. `06` triggers `StarterPack` ≥ 60 s after join via an `Economy` timer (`design_draft.md` #15) while banning offers `inLane`.
  3. `06` says `lowGfx` defaults `off` yet turns `on` if `SavedQualityLevel ≤ 3`, while `DataSchema` stores a boolean.
- **Fix:** (1) Set `applyDash` stop to `j - 1` (front face of surviving column `j`). (2) Have `Economy`'s 60 s timer check `not inLane`, deferring `offer = "starter"` to `onHubReturn`. (3) Store `lowGfx = "auto"` in `DataSchema` (like `shake`), resolving to `SavedQualityLevel ≤ 3` until toggled.

### 7. Minor — `receipt.value` on non-save paths and `skipBelow` server clamp
- **Where:** `10-launch-analytics.md` (§Telemetry), `09-tech-architecture.md` (§Networking `UpdateSetting`), `06-ux-hud-offers.md` (§Settings).
- **Issue:** `10` defines `receipt.value` as `save ms`, which is undefined when `result` is `cached` or `error` (no save ran). Also `09` `UpdateSetting` does not state whether the server clamps `skipBelow` to `skip_below_free_max` (3) for non-pass owners.
- **Fix:** Set `receipt.value = 0` when no save runs; clamp `skipBelow ≤ 3` on the server unless `Passes.skip_anim` is true.
