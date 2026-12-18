# Round 14 Review — Implementation Readiness

**Verdict:** Not ready for a zero-decision V1 build. Core math, `economy.json`, and `sim-v8-results.txt` align, but there is 1 race-condition blocker in Mega-Pod delivery, 5 major builder-decision gaps/contradictions, and 1 minor spec gap.

---

## Findings

### 1. [Blocker] `09-tech-architecture.md` (Mega-Pod rules) & `design_draft.md` (§13, §18): Carrier delivery race at `x <= 0`
- **Problem:** `MegaPod` delivers the pod and wins the event when the carrier reaches `x <= 0.5 m` (`deliver_x_m`), while `Lane` teleports any player in the Mega-Pod lane at `x <= 0` and fires `onMegaPodLeave`, which calls `MegaPod.exitMegaPod` and clears the carrier. Because `Lane` precedes `MegaPod` in the module/Heartbeat order, a carrier stepping from `x > 0.5` to `x <= 0` in one frame triggers `onMegaPodLeave` first—dropping the pod instead of winning.
- **Fix:** In `Lane.luau`, track `isCarrier` (via `Lane.setCarrier`) and suppress the `x <= 0` `onMegaPodLeave` trigger while `isCarrier` is true, so `MegaPod`'s Heartbeat always evaluates `serverX <= 0.5` first and calls `exitMegaPod` for all participants on win.

### 2. [Major] `design_draft.md` (§22 `LaneView.luau`, `Fx.luau`) & `09-tech-architecture.md` (Folder layout): Unassigned client systems
- **Problem:** The GDD specifies squad heroes walking `2 studs` apart and playing visual attacks every `0.8 s` (`01`), `12` other-player lead-hero proxies (`09`), rolling thorn waves (`12 m/s`), hanging thorns (every `18 m` from `109 m`), aerial gem pods (every `15 m` from `10 m`), and client-sent `CollectPod {index}` (`02`). None of these are assigned to any client module in `design_draft.md` (§22 `LaneView.luau` lists only vines, bosses, and Mega-Pod parts; `Autopilot` and `Input` omit `CollectPod`).
- **Fix:** Assign squad hero rigs/proxies (`2 stud` spacing, `0.8 s` attack anim) to `Fx.luau` (or a `SquadView` submodule) and assign pod/thorn-wave/hanging-thorn pooling plus client `CollectPod` detection (`<= 1.5 m`, airborne) to `LaneView.luau`.

### 3. [Major] `04-economy-progression.md` (Currencies) vs `03-heroes-summons.md` (Variants) & `econ_sim.py` (L68): First-kill boss Gems key
- **Problem:** `04` states `150` Gems per first boss kill (`25` after a Rebirth), matching `econ_sim.py` line 68 (`rebirths == 0`). However, `03` keys `trait_scrolls_per_boss_first` (`5`) on `MaxZoneEverCleared`. If a player rebirths before clearing Zone 2 (or Zone 3 post-launch), `Rebirths > 0` would pay `25` Gems on their first-ever kill of that boss unless keyed on `MaxZoneEverCleared`.
- **Fix:** State explicitly in `04` and `Economy.luau` whether `gems_boss_first` (`150`) keys on `Rebirths == 0` (matching `econ_sim.py`) or `zone > MaxZoneEverCleared` (matching Trait Scrolls).

### 4. [Major] `02-combat-math.md` (Damage, Bosses, Server checks): Crit granularity and boss-wall overlap
- **Problem:**
  1. `Crit` (`5%` for `×2`) is inside `SwingDamage`, and `LaneDelta` returns `{index, hpFraction, dmg, crit}` per hit column. A builder must decide whether a swing hitting up to `6` columns (`width_max`) rolls Crit once per swing or once per column.
  2. At `serverX = 98.5 m`, `recentMaxX >= 97 m` passes the boss rule (`zone * 100 - 3 m`), so `CutBatch` accepts `-1` and damages Boss 1 even if columns `99` and `100` in front of the boss are still alive.
- **Fix:** Specify in `02` that Crit rolls once per swing (shared across `[index, index + width - 1]`), and that `Lane.damageBoss` rejects `-zone` while column `100 * zone` has `hp > 0` (with `LaneView` targeting living columns before `-zone`).

### 5. [Major] `06-ux-hud-offers.md` (FTUE step 8) vs `04-economy-progression.md` (Currencies): Step 8 squad equip
- **Problem:** `06` FTUE step 8 states "the new hero joins the squad", whereas `06` Tap counts says "Equip a hero into the squad: 2 taps". `04` specifies auto-equip only for the `45 s` FTUE Epic (`ryo_thunderstep`).
- **Fix:** Clarify in `06` whether step 8 auto-equips into an open squad slot (up to `3`) or requires manual `SetSquad`.

### 6. [Major] `09-tech-architecture.md` (Data, Networking): Persistence & remote validation gaps
- **Problem:**
  1. `ProfileStore` store name and key format are unspecified in `09` and `design_draft.md` (§12).
  2. `Receipts.luau` does not guard `starter` against a client calling `PromptProductPurchase` after `StarterPack.bought == true`.
  3. `UpdateSetting` validates keys (`06` + `notesSeen`) and `skipBelow <= 3`, but specifies no server-side type/range checks for `musicVol`/`sfxVol`, `lowGfx`/`shake`, or `skipBelow` (`1..5` integer).
- **Fix:** Pin store name/key (e.g., `"PlayerData_v1"`, `"player_" .. UserId`), skip grant if `StarterPack.bought` is true, and add per-key type/range clamps in `Economy.updateSetting`.

---

## Number & Parity Check
- `00-master.md`, `03-heroes-summons.md` (`odds(10)`), `04-economy-progression.md` (all 12 milestones + 5 pass variants), and `05-monetization.md` (`1,744 R$` passes, revenue math) match `tools/economy.json` and `docs/research/sim-v8-results.txt` with no arithmetic discrepancies.
