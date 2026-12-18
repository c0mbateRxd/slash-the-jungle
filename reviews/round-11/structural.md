# Round 11 Review — Structural

## Blockers

### 1. `zoneAt(d)` off-by-one at zone boundaries
- **Where:** `docs/gdd/02-combat-math.md` §Bosses; `design_draft.md` §Target Files #6 (`Formulas.luau`).
- **What is wrong:** `02` §Bosses specifies `zoneAt(d) = clamp(ceil(max(d, 1) / 100), 1, #zones)`, while `02` §Units defines 1-based column index `i` with `d = i - 1` and Zone 2's first column as `i = 101` (`d = 100`). At `d = 100`, `ceil(100 / 100)` evaluates to `1` instead of `2`, applying Zone 1's `drain_mult` to Zone 2's first column (and Zone 2's to Zone 3's first column at `d = 200`).
- **Fix:** Define `zoneAt(i)` on 1-based column index `i` as `clamp(ceil(max(i, 1) / 100), 1, #zones)` (or on depth `d` as `clamp(floor(max(d, 0) / 100) + 1, 1, #zones)`). Add boundary cases `d = 99, 100, 101` to `Parity.json`.

### 2. `SelfTest` key-equality assertions will fail on `passes` and `ultimate.overrides`
- **Where:** `design_draft.md` §Target Files #20 (`SelfTest.server.luau`); `tools/economy.json`; `docs/gdd/05-monetization.md` §Game passes.
- **What is wrong:** `design_draft.md` #20 states `SelfTest` checks that `Economy.json` `zones`, `passes`, and `ultimate.overrides` have the *same keys* as `Zones.luau`, `Products.luau`, and `Heroes.luau`. In `tools/economy.json`, `passes` has 5 keys (omitting `skip_anim`, which is the 6th pass in `05` and `Products.luau`), and `ultimate.overrides` has only 1 key (`rootking_eon`) while `Heroes.luau` has 8 heroes.
- **Fix:** In `SelfTest.server.luau`, check `ultimate.overrides` as a subset of `Heroes.luau` keys, and either add `"skip_anim": {}` to `Economy.json` `passes` or exempt `skip_anim` from the `passes` key-equality check.

## Majors

### 3. Duplicate carrier position state between `Lane` and `MegaPod`
- **Where:** `docs/gdd/09-tech-architecture.md` §Networking (Mega-Pod rules and module ownership); `docs/gdd/01-core-loop.md` §Server event: Mega-Pod.
- **What is wrong:** `09` states `Lane` owns every `serverX` rule in both lanes (including `WalkSpeed`), yet Mega-Pod rules state "The carrier's x is tracked by `MegaPod` at ≤ 5.6 m/s × 1.15". Maintaining a second speed-clamped `x` in `MegaPod` duplicates `Lane.serverX` and creates a state-sync risk when `Lane.setCarrier` is called.
- **Fix:** Keep `serverX` single-owned in `Lane`. When `Lane.setCarrier(player, true)` is active, `Lane` sets `WalkSpeed = 22.4` and clamps `serverX` delta to `5.6 * 1.15 * dt` (instead of `8.0`); `MegaPod` reads `Lane.getServerX(player)` for idle/progress/delivery checks.

### 4. Transient event keys sent through diffed `State` remote
- **Where:** `docs/gdd/09-tech-architecture.md` §Networking (`Recall`, `InitState`, `State`); `docs/gdd/06-ux-hud-offers.md` §Offers without pop-up spam.
- **What is wrong:** `State` is specified as `{key = value}` for changed keys only, but `09` and `06` use `State` to deliver one-shot events (`recall = "cancelled"`, `offer = "starter"`, `offer = "lungs"`). A diffing `PlayerData.pushState` will suppress a second `recall = "cancelled"` in the same session, and `InitState` lists `pending offer` without specifying how `offer` clears after `ClientEvent {kind = "offer_view"}`.
- **Fix:** Mark `recall` and `offer` as un-cached event keys in `PlayerData.pushState` (always forwarded, never stored in the diff snapshot), or route them through a dedicated `ClientNotice` remote; clear any server-side pending `offer` on `offer_view` or hub exit.

### 5. Builder ambiguities in edge-case state transitions
- **Where:** `docs/gdd/04-economy-progression.md` §Currencies; `docs/gdd/06-ux-hud-offers.md` §Offers; `docs/gdd/02-combat-math.md` §Hazards and pods; `design_draft.md` #13, #15.
- **What is wrong:** Three transitions leave decisions to the builder:
  1. **FTUE Epic at 45 s (`04`):** Ryo Thunderstep is placed into `Squad[1]`. If the player already banked and filled all 3 `Squad` slots before 45 s (e.g. via Starter Pack, Crystals, or free summon), the spec does not say whether to evict `Squad[3]` or skip equipping.
  2. **Deep Lungs offer (`06`):** Fires on 3 out-of-Spore runs in a row within 10 m, but `Lane.outOfSpore` only opens the Keep Loot screen when `bag > 0` (`design_draft.md` #13). If the 3rd run has `bag == 0`, no screen opens to display the card.
  3. **Stale thorn waves (`02`, `09`):** Waves are removed only at `x ≤ 0`, not on `onHubReturn` (Recall/Bank/Out-of-Spore). Re-entering the lane immediately could collide with a wave from the previous delve.
- **Fix:** (1) On FTUE Epic grant, prepend `ryo_thunderstep` to `Squad[1]` and trim `Squad` to `squadLimit` (3, or 4 with pass). (2) Trigger `offer = "lungs"` only when `bag > 0` on the 3rd out-of-Spore run. (3) Clear the player's active thorn waves in `Lane` on every hub return.

## Minor

### 6. `Parity.json` omitted from `09` folder layout
- **Where:** `docs/gdd/09-tech-architecture.md` §Folder layout; `design_draft.md` §Target Files #4.
- **What is wrong:** `design_draft.md` #4 adds `src/shared/Config/Parity.json` (generated by `econ_sim.py --parity`), which is missing from `09`'s `src/shared/Config/` tree.
- **Fix:** Add `Parity.json` under `src/shared/Config/` in `09-tech-architecture.md`.
