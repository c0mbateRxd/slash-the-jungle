# Round 13 Review — Codebase Details & Observability (Mode: BRAINSTORM)

## 1. [Blocker] `warn()` is unverified for 3 AM Error Reports (`10-launch-analytics.md` §Telemetry, `09-tech-architecture.md`, `design_draft.md` #19)
**Issue**: `10-launch-analytics.md` relies on `warn()` lines (with `sessionId`, `JobId`, `placeVersion`, reason) for 3 AM triage and `liveops_fetch_fail` alerts, but explicitly marks it `**UNVERIFIED** that warn lines are included` in Roblox's Creator Dashboard Error Report. Roblox Error Reports aggregate uncaught errors and `error()` calls, not `warn()`. If `warn()` is excluded, production outages (`liveops_fetch_fail` 3× in a row, `Receipts` timeouts, `ProfileStore` lock failures) are invisible at 3 AM.
**Fix**: For critical server failures (`liveops_fetch_fail >= 3`, `PolicyService` error, `Receipts` timeout/error, `ProfileStore` lock fail), emit via `task.spawn(error, msg)` (non-blocking error-level output) in addition to `warn()`, and verify capture in Creator Dashboard during M1.

## 2. [Major] Missing `OfferRules.luau` 5-minute gap spec (`06-ux-hud-offers.md` §Offers, `11-risks-alternatives.md` Round 11, `tools/economy.json`, `design_draft.md` #8b)
**Issue**: `11-risks-alternatives.md` (Round 11) states `OfferRules.luau` "now name[s] `ctx` and which cards are exempt from the 5-min gap". However, `06-ux-hud-offers.md` defines `ctx = {inLane, cardOpen, banksNoAfford, coins2xShown, ownedPasses}` with no timestamp fields, no `300 s` constant in `economy.json` → `offers`, and no list of exempt cards. A builder cannot implement `OfferRules.canShow` without inventing these rules.
**Fix**: Add `"min_gap_s": 300` to `economy.json` → `offers`; add `lastOfferUtc` and `nowUtc` to `ctx` in `06` and `design_draft.md`; explicitly list exempt triggers (e.g., `keep_loot` on out-of-Spore, `crystals` in Summon).

## 3. [Major] Missing rate limits for 10 remotes (`09-tech-architecture.md` §Networking, `tools/economy.json` → `limits`, `design_draft.md` NFRs)
**Issue**: `design_draft.md` states "every remote validates types, ownership and rate (`economy.json` → `limits`)", but `09-tech-architecture.md` has no rate limit for `BuyUpgrade`, `SetSquad`, `UpdateSetting`, `Claim`, `AutoDelve`, `Rebirth`, `KeepLoot`, `Recall`, `Ultimate`, or `CollectPod`, and `economy.json` → `limits` omits them. Unthrottled `BuyUpgrade`, `SetSquad`, or `UpdateSetting` calls can flood `PlayerData.pushState` and `State` replication.
**Fix**: Add to `economy.json` → `limits` and `09`: `upgrade_per_s: 5`, `setting_per_s: 4`, `squad_per_s: 2`, and `action_per_s: 4` (for `Claim`, `AutoDelve`, `Rebirth`, `KeepLoot`, `Recall`, `Ultimate`, `CollectPod`).

## 4. [Major] Silent revenue loss on `PolicyService` / `UserOwnsGamePassAsync` outages (`09-tech-architecture.md` §Data, `10-launch-analytics.md` §Telemetry)
**Issue**: `09` fails closed on `PolicyService:GetPolicyInfoForPlayerAsync` (hiding Crystal packs and Trait Scrolls for the session) and logs only `warn()`. There is no aggregated telemetry event or alert threshold, so a Roblox `PolicyService` outage silently zeroes Crystal/Scroll revenue with no 3 AM alert.
**Fix**: Add custom event `api_fail` (`value = 1`, `service = "policy" | "gamepass"`) to `10-launch-analytics.md` (16 of 100 allowed event names) and alert if `policy` failures exceed `1%` of `session_start`.

## 5. [Minor] Stale simulator number in `11-risks-alternatives.md` (Round 3)
**Issue**: `11-risks-alternatives.md` cites "the boss at ~13.5 min" for zone 1, whereas `docs/research/sim-v8-results.txt` and `04-economy-progression.md` report `17.0 min` median (`13.3 min` p10).
**Fix**: Update `~13.5 min` to `17.0 min` (median in sim v8).

## 6. [Minor] Unspecified builder edge cases (`02`, `06`, `10`, `design_draft.md`)
- **`Summon` ↔ `Economy` daily shop slot 3** (`design_draft.md` #16, `08`): `Summon.luau` only specifies `summon(player, currency, count)`. Add `Summon.rollShopSummon(player)` so `Economy.buyDailyShop` (slot 3, 45 Gems) can trigger a single roll with current luck/pity and log `summon_roll.currency = "shop"`.
- **Field Ultimate across hub return** (`02-combat-math.md`): State whether `fieldUntil` (5 s) is cleared on `onHubReturn` or persists if the player re-enters the lane within 5 s.
- **Deep Lungs streak on Rebirth/rejoin** (`06-ux-hud-offers.md`): State whether the 3-run out-of-Spore streak is session-only and whether Rebirth resets it (currently only bank/Recall are named).
- **`SelfTest` hero-ID parity** (`design_draft.md` #20): Assert `Economy.ftue_epic_id` (`ryo_thunderstep`) and `Economy.login.day7_first_week` (`hayate_tidecutter`) exist in `Heroes.luau`.
- **`megapod_join` participant definition** (`10-launch-analytics.md`): Clarify whether `megapod_join` logs for every player who enters the Mega-Pod portal or only those who meet the reward threshold (≥ 1 cut or ≥ 5 s carry).
