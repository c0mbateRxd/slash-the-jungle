# Round 14 Review — Codebase Details

Verified against `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v8-results.txt`, and `docs/research/luau-tech-2026-12.md`. Core formulas (`columnHp`, `columnCoins`, `bossHp`, `zoneAt`, `odds`, `dojoPerSec`, `round3`, `tierMult`) match the simulator and `economy.json`. The issues below are contradictions, missing edge cases, and unstated implementation details a builder would still have to decide.

---

### 1. [Blocker] `delve_end` telemetry has no `runMaxX` source and drops disconnect cases
- **Files**: `docs/gdd/10-launch-analytics.md` (§ Telemetry), `design_draft.md` (§ 13 `Lane.luau`)
- **Problem**: `delve_end` logs `value = depth (m)` and `zone`, with `reason` in `bank / out_of_spore / recall`. At `bank`, `serverX <= 0`, so `serverX` gives `depth = 0` and `zone = 1`. `Lane.luau` state in `design_draft.md` tracks `BestDepth` (life-long) and `recentMaxX` (0.5 s window), but has no per-run `runMaxX`. Also, `PlayerRemoving` while `inLane` has no `delve_end` rule.
- **Fix**: Add `runMaxX` (reset to `0` on hub return, updated to `max(runMaxX, floor(serverX))` on heartbeat) to `Lane.luau`. Log `delve_end` with `value = runMaxX` and `zone = Formulas.zoneAt(max(runMaxX, 1))`. On `PlayerRemoving` while `inLane`, either log `delve_end` with `reason = "out_of_spore"` or explicitly exclude disconnects.

### 2. [Major] `design_draft.md` contradicts `09-tech-architecture.md` on `LastKeepLootBag`
- **Files**: `docs/gdd/09-tech-architecture.md` (§ Data), `design_draft.md` (§ 13 `Lane.luau`, § 17 `Receipts.luau`)
- **Problem**: `09` specifies that `outOfSpore` sets both `PendingKeepLootBag` and `LastKeepLootBag`, and a Keep Loot receipt pays `PendingKeepLootBag` or else `LastKeepLootBag`, then clears both. `design_draft.md` § 13 omits setting `LastKeepLootBag` in `outOfSpore`, and § 17 states "(Keep Loot moves `PendingKeepLootBag` into Coins)" without clearing `LastKeepLootBag`. Also, if `outOfSpore` runs with `bag == 0` (e.g., character reset at `x = 1 m`), overwriting `LastKeepLootBag = 0` would void a prior declined bag's in-flight receipt.
- **Fix**: In `Lane.outOfSpore`, set `PendingKeepLootBag = bag` and `LastKeepLootBag = bag` only when `bag > 0`. In `Receipts.luau`, pay `PendingKeepLootBag > 0 and PendingKeepLootBag or LastKeepLootBag` and clear both to `0`.

### 3. [Major] `MegaPodState` payload is underspecified for inactive state and `laneHp` shape
- **Files**: `docs/gdd/09-tech-architecture.md` (§ Networking), `docs/gdd/01-core-loop.md` (§ Server event: Mega-Pod)
- **Problem**: `09` defines `MegaPodState` as `{active, laneHp, podX, carrier, timer}` at `5 Hz`, while `01` says players delving see a timer in the top bar. A builder must guess: (a) what `timer` holds when `active == false` (countdown to next event or omitted) and whether `5 Hz` runs while inactive; (b) whether `laneHp` is a 60-element array or just `{frontIndex, frontHitsLeft, frontHitsMax}` (since only the front column takes hits).
- **Fix**: Specify `MegaPodState`: when `active = false`, fire once on event end / schedule change with `{active = false, nextAtUtc}`; when `active = true`, send at `5 Hz` `{active = true, frontIndex, frontHitsLeft, frontHitsMax, podX, carrierUserId, endsAtUtc}`.

### 4. [Major] `Slam` and `Ultimate` lack `spore > 0` / column-overlap edge rules
- **Files**: `docs/gdd/02-combat-math.md` (§ Ultimates, § Server checks)
- **Problem**:
  1. `CutBatch` drops entries when `spore == 0`, but `Slam` and `Ultimate` do not check `spore > 0` (and `Slam` does not check `serverX > 0`).
  2. `Slam` hits columns "within 1 m either side (8 studs wide)". Because column `i` spans `[i - 1, i]`, a builder must decide at `serverX = 10.5` whether `[9.5, 11.5]` hits overlapping columns `10, 11, 12` or `floor(x) ± 1`.
  3. `Ultimate` (`slash`, `projectile`, `dash`) starts at `floor(serverX) + 1`, but `serverX` can be up to `2 m` past the first living column (`02` § Server checks), skipping the column right in front of the player.
- **Fix**: Require `inLane` (`serverX > 0`) and `spore > 0` for `Slam` and `Ultimate`. Define Slam's hit range as columns `max(1, floor(serverX - 1) + 1)` to `ceil(serverX + 1)`. Start `Ultimate` column scans at the first living column at or behind `serverX` (within `2 m`) if one exists, else `floor(serverX) + 1`.

### 5. [Minor] `PromptGamePassPurchaseFinished` and `StarterPack` Shop visibility edge cases
- **Files**: `docs/gdd/05-monetization.md`, `docs/gdd/06-ux-hud-offers.md`, `docs/gdd/09-tech-architecture.md`, `design_draft.md` (§ 17)
- **Problem**: `Receipts.luau` updates `Passes` and calls `recordOfferBuy` from `PromptGamePassPurchaseFinished` without noting the `wasPurchased == true` check. `05` says Starter Pack is in the Shop for 24 h, without stating it is hidden in the Shop before `StarterPack.shownUtc > 0`.
- **Fix**: Gate `PromptGamePassPurchaseFinished` on `wasPurchased == true`. Show Starter Pack in Shop only when `StarterPack.shownUtc > 0 and not StarterPack.bought and now - StarterPack.shownUtc < 86400`.

### 6. [Minor] Telemetry / 3 AM debuggability gaps
- **Files**: `docs/gdd/10-launch-analytics.md`, `docs/gdd/09-tech-architecture.md`, `docs/research/luau-tech-2026-12.md`
- **Problem**:
  1. `09` relies on `Profile.OnSave` and `Profile.OnAfterSave` for `saveAndWait`, which are not listed in `luau-tech-2026-12.md` (only `OnLastSave` and `OnSessionEnd` are documented there); verify against vendored `ProfileStore.luau` in M1.
  2. `10` requires "session id" in every `warn()` line, but no module defines how `sessionId` is generated (e.g., `HttpService:GenerateGUID(false)` in `PlayerData.start`), and non-receipt `Profile:Save()` failures (e.g., Dojo join save) have no `warn()`/`error()` rule.
- **Fix**: Generate `sessionId` in `PlayerData.start`, log `warn()` on Dojo/periodic save errors, and verify `OnSave`/`OnAfterSave` in `ProfileStore.luau` at M1.
