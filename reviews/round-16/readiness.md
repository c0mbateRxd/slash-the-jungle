# Implementation Readiness Review (Round 16)

Lens: `implementation_readiness` (Mode: BRAINSTORM). Cross-checked `docs/gdd/00-master.md`–`13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, and `docs/research/sim-v8-results.txt`.

Numbers and formulas across `economy.json`, `econ_sim.py` (`--test` passed), `sim-v8-results.txt`, and `Formulas.luau` / `SummonOdds.luau` match. No rejected round 3–15 proposal is re-raised. Eight implementation gaps and ambiguities remain for a one-pass V1 build:

## 1. [Major] Boss HP bar reset is not replicated to the client
- **Where:** `docs/gdd/09-tech-architecture.md` (Networking: `LaneDelta`, `State`), `design_draft.md` (#13, #22).
- **Issue:** `Lane` resets `bossHp` to full when `serverX < zone * 100 - 10` (`boss.leave_m = 10`), but `LaneDelta` only fires on hits. If a player damages a boss, backs away > 10 m, and returns, the client's boss HP bar remains stuck at the old fraction until the next hit.
- **Fix:** Send `LaneDelta {index = -zone, hpFraction = 1, dmg = 0, crit = false}` whenever `Lane` resets `bossHp` (or specify that `LaneView` resets the boss HP bar to `1.0` when `State.weakStartUtc` transitions to `0`).

## 2. [Major] `Autopilot` hanging-thorn stop/jump math is incomplete
- **Where:** `docs/gdd/01-core-loop.md` (Auto-Delve), `design_draft.md` (#21 `Autopilot.luau`).
- **Issue:** `01` says Autopilot stops `1.5 m` before a hanging thorn (`thornX - 1.5` going right; `thornX + 1.5` retreating) and jumps the wave there. `design_draft.md` only gives the moving jump rule (`0.35 s` before arrival, never under `[x - 1, x + 4]`). Once stopped, closing speed against a `12 m/s` wave drops from `20 m/s` (or `4 m/s` retreating) to `12 m/s`, changing the jump time, and neither doc says when Autopilot resumes walking.
- **Fix:** Specify dynamic arrival math `arrivalUtc = atUtc + (waveX - playerX) / (12 + playerVelX)` where `playerVelX` is `8`, `0`, or `-8`, and specify that Autopilot holds `Move(0)` at `thornX ∓ 1.5 m` until `waveX < playerX` (wave has rolled past `-x`).

## 3. [Major] `ReplicatedStorage.Assets` hierarchy and missing-asset fallbacks are unspecified
- **Where:** `docs/gdd/03-heroes-summons.md` (Look), `docs/gdd/09-tech-architecture.md` (Performance), `design_draft.md` (#1, #5, #22).
- **Issue:** `03` names `Assets.Hair` (8 keys), `09` places boss and pod models in `ReplicatedStorage.Assets`, and `design_draft.md` #5 puts `assetIds` in `Zones.luau`, while `default.project.json` maps only `src/*`. A builder must guess exact child names (`Assets.Pod`, `Assets.Boss1` vs `Zones[z].bossModel`) and `LaneView`/`Fx` will error in `rojo build` places without Studio-created assets.
- **Fix:** Standardize exact paths in `09` (`Assets.Hair.<key>`, `Assets.Pod`, `Assets.MegaPod`, `Assets.Boss<zone>`) and require `LaneView`/`Fx` to fall back to a sized `Part` if a model is missing.

## 4. [Major] Starter Pack eligibility check after Rebirth is ambiguous
- **Where:** `docs/gdd/06-ux-hud-offers.md` (Offers), `design_draft.md` (#15 `Economy.luau`).
- **Issue:** `06` triggers Starter Pack after "the first zone 1 boss kill... while `StarterPack.shownUtc` = 0 and not bought", without naming `ZoneCleared` vs `MaxZoneEverCleared`. Using `ZoneCleared >= 1` would lock out the offer if a player Rebirths (`ZoneCleared = 0`) before seeing it.
- **Fix:** Specify `MaxZoneEverCleared >= 1` in `06` and `design_draft.md` (#15).

## 5. [Major] `Receipts.luau` lacks Starter Pack duplicate-grant guard and pass-ID map detail
- **Where:** `docs/gdd/05-monetization.md` (Developer products), `design_draft.md` (#17 `Receipts.luau`).
- **Issue:** `StarterPack` is once per account, yet `Receipts` has no explicit check if `StarterPack.bought` is already `true` when a receipt arrives with a new `PurchaseId`. Also, `PromptGamePassPurchaseFinished` receives a numeric `gamePassId`, not the string key needed by `Economy.recordOfferBuy` (`coins2x`, `deep_lungs`).
- **Fix:** In `Receipts`, if `grant` is `starter` and `StarterPack.bought == true`, skip granting, record `PurchaseId`, and return `PurchaseGranted`. Build a `passId -> key` reverse map from `Products.passes` at module init.

## 6. [Minor] `AutoDelve` state during `Rebirth` is unspecified
- **Where:** `docs/gdd/04-economy-progression.md` (Rebirth), `design_draft.md` (#15 `Economy.luau`).
- **Issue:** Rebirth requires `serverX <= 0`, which can be true while `AutoDelve` is `"on"` in the hub. Nothing specifies turning `AutoDelve` off on Rebirth, so the client could immediately auto-walk into a fresh Rebirth.
- **Fix:** Have `Economy.rebirth` call `Lane.setAutoDelve(player, "off")`.

## 7. [Minor] Server UTC clock source is unstandardized
- **Where:** `docs/gdd/04-economy-progression.md` (Login streak), `docs/gdd/08-liveops-events.md` (Daily shop), `design_draft.md` (#23).
- **Issue:** Client `DailyShop` uses `floor(GetServerTimeNow() / 86400)`, while server UTC checks do not specify `os.time()` vs `Workspace:GetServerTimeNow()`.
- **Fix:** Use `Workspace:GetServerTimeNow()` for all server and client UTC day/timer checks.

## 8. [Minor] Dash Ultimate start column on fractional `serverX`
- **Where:** `docs/gdd/02-combat-math.md` (Ultimates), `design_draft.md` (#13 `applyDash`).
- **Issue:** `applyDash` stops at `x = j - 1` of the first surviving column `j` ("never behind where it started"), without stating `startCol`.
- **Fix:** Specify `startCol = math.floor(serverX) + 1`, stopping at `math.max(serverX, j - 1)` on survivor `j`, else `math.min(serverX + moveM, bossWallX)`.
