# Round 15 Review — Zoom-Out (Skeptical Architect)

Numbers checked against `tools/economy.json`, `tools/econ_sim.py`, and `docs/research/sim-v8-results.txt` (milestones `24 s`, `17.0 min`, `103.7 min`, `362.2 min`, offline share `0.21`, and `BossHP` / `Rebirth` / `SummonOdds` formulas match). Below are the remaining blockers, contradictions, YAGNI leaks, and unmade builder decisions.

## 1. [Blocker] `dash` Ultimate can teleport the player back to the hub (`x = 0`)
- **Files:** `docs/gdd/02-combat-math.md` (Ultimates), `design_draft.md` (13. `Lane.luau`)
- **Problem:** `dash` moves `serverX` to the front edge (`x = j - 1`) of the first surviving column `j`. If a player casts `dash` at `serverX = 0.5 m` and column 1 (`j = 1`) survives, `x = 1 - 1 = 0`, which triggers `x <= 0` auto-bank and ends the delve mid-Ultimate.
- **Fix:** Clamp `applyDash` in `Lane.luau` and `02` to `math.max(serverX, targetX)` so a forward dash never moves `serverX` backward into `x <= 0`.

## 2. [Major] Boss weak point flashes open when `weakStartUtc == 0`
- **Files:** `docs/gdd/09-tech-architecture.md` (Networking: `State`), `design_draft.md` (22. `LaneView.luau`)
- **Problem:** `09` defines `weakStartUtc = 0` when idle, and says the client shows the weak point while `(GetServerTimeNow() - weakStartUtc) % 8 < 2.5`. At Unix epoch `~1.79e9`, `now % 8 < 2.5` is true 31% of the time, so an unhit boss will pulse its weak point.
- **Fix:** State `weakStartUtc > 0 and (GetServerTimeNow() - weakStartUtc) % 8 < 2.5` in `09` and `design_draft.md`.

## 3. [Major] YAGNI / Contradiction: Undocumented Autopilot thorn-stopping logic
- **Files:** `docs/gdd/01-core-loop.md` (Auto-Delve), `design_draft.md` (21. `Autopilot.luau`)
- **Problem:** `01` says Autopilot simply never jumps under hanging thorns. `design_draft.md` item 21 adds bespoke pathing not in `01` or `economy.json`: "if that point falls in a hanging-thorn window it stops 1.5 m before the thorn and jumps there".
- **Fix:** Remove the 1.5 m stop-and-jump logic from `design_draft.md` item 21; keep `01`'s simpler rule (suppress jump when a hanging thorn lies in `[x - 1 m, x + 4 m]`).

## 4. [Major] Contradiction: `LiveOps/Schedule` poll interval (5 min vs 10 min)
- **Files:** `docs/gdd/08-liveops-events.md`, `tools/economy.json` (`liveops_poll_s`), `design_draft.md` (CUJ 6), `docs/gdd/11-risks-alternatives.md` (Round 12)
- **Problem:** `08` and `economy.json` specify a **10 min** (`600 s`) poll and **15 min** write-ahead lead. `design_draft.md` CUJ 6 still says "within 5 min if written later than 10 min before it", and `11` line 121 says "5-min poll" / "≥ 10 min".
- **Fix:** Update `design_draft.md` CUJ 6 and `11` to `10 min` poll / `15 min` lead.

## 5. [Major] Contradiction: Stale `carry` remote & missing Mega-Pod drop rules
- **Files:** `docs/gdd/01-core-loop.md`, `docs/gdd/09-tech-architecture.md` (Mega-Pod rules), `design_draft.md` (18. `MegaPod.luau`)
- **Problem:** `design_draft.md` item 18 still says "`cut`/`carry` validated", even though `carry` was removed in Round 13 (`11` line 132). Conversely, `09` Mega-Pod rules omit `backward_drop_m` (`1.5 m`) and `grief_regrab_s` (`5 s`) from `01` and `economy.json`.
- **Fix:** Remove `carry` from `design_draft.md` item 18; add `backward_drop_m` (`1.5 m` from carrier's minimum `x` while carrying) and `grief_regrab_s` (`5 s` re-grab block) to `09`.

## 6. [Major] Builder decisions left open in `06`, `09`, and `design_draft.md`
- **`skipBelow` range (`06` vs `09`):** `09` validates `skipBelow` as `1–6`, while `06` lists rarities `1–5` and says the Skip pass ignores `skipBelow`. **Fix:** Clamp `skipBelow` to `1–5` in `09`.
- **`notesSeen` validation (`09`):** `09` says every `UpdateSetting` key is range-checked, but gives no bound for `notesSeen`. **Fix:** Require integer `0 <= notesSeen <= currentNotesVersion`.
- **`OfferRules.canShow` contract (`06` vs `design_draft.md` 8b):** `06` says `canShow(trigger, ctx)` decides `coins2x` and client gates, leaving unclear which `trigger` strings it accepts. **Fix:** Specify exact handling for `"coins2x"` (checks `banksNoAfford >= 3`, `not coins2xShown`, `not ownedPasses.coins2x`, `not inLane`, `not cardOpen`) and `"starter"` / `"lungs"` / `"crystals"` (checks `not inLane`, `not cardOpen`, and `not ownedPasses.deep_lungs` for `"lungs"`).
- **Auto-equip on hero grant (`06` FTUE 8 vs `design_draft.md` 16):** `06` says any new hero joins an empty squad slot automatically, but `design_draft.md` `Summon.addHero` omits it. **Fix:** Add `if #Squad < squadLimit` auto-equip to `addHero` in `design_draft.md` item 16.

## 7. [Minor] `MarkHeroSeen` signature & Upgrades panel collapse memory
- **`MarkHeroSeen`:** `09` takes `{heroIds}` (up to 10); `design_draft.md` item 15 says `markHeroSeen(player, heroId)` (singular). **Fix:** Change `design_draft.md` to `heroIds` (array, max `10`).
- **Upgrades auto-open (`06`):** "stays collapsed if the player collapses it twice" does not state the scope. **Fix:** State "twice in the current session" (kept in `Hud`, reset on rejoin).
