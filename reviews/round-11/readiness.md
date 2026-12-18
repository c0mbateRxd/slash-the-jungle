# Implementation Readiness Review (Round 11)

## Contradictions Between Files

1. **Major — `SelfTest` pass-key parity fails (`design_draft.md` §20, `tools/economy.json`, `05-monetization.md`)**
   - `SelfTest.server.luau` asserts `Economy.json.passes` has the same keys as `Products.luau.passes`. `Economy.json` defines 5 passes (`vip`, `coins2x`, `lucky`, `extra_slot`, `deep_lungs`), omitting `skip_anim` (the 6th pass in `05` and `Products.luau`).
   - **Fix:** Add `"skip_anim": {}` to `Economy.json.passes`.

2. **Major — Ultimate `dash` stop position (`02-combat-math.md` §Ultimates vs §Server checks)**
   - §Ultimates says `dash` stops at the first surviving column or a boss wall; §Server checks says `dash` moves `serverX` by `min(dash distance, distance to the boss wall)` at once. If a column survives at 4 m ahead, the second rule teleports `serverX` 6 m past a living column.
   - **Fix:** Set `serverX = math.min(stoppedX, bossWallX)` where `stoppedX` is `firstSurvivorIndex - 1` (or `serverX + move_m` if all die).

3. **Minor — `Events.luau` default vs `Economy.json` (`design_draft.md` §5, `09-tech-architecture.md`)**
   - `Events.luau` hardcodes `megapodIntervalS = 900`, duplicating `Economy.json.megapod.interval_s` (`900`).
   - **Fix:** Read `Economy.megapod.interval_s` as the default in `Events.luau`.

## Blockers & Major Readiness Gaps

4. **Major — Zone-skipping exploit in `CutBatch` (`02-combat-math.md` §Server checks, `design_draft.md` §13)**
   - At a living Zone 1 boss (`recentMaxX = 100`, `ZoneCleared = 0`), `recentMaxX + reach_slack_m (3 m)` accepts `CutBatch` indices `101..103` (Zone 2 columns). "Stopping before a boss" only stops `[index, index + width - 1]` if `index` starts before the boss.
   - **Fix:** Drop any column `index > 100 * (ZoneCleared + 1)` when `ZoneCleared < #zones`.

5. **Major — `Rebirth` lacks a hub-only server check (`09-tech-architecture.md` §Networking, `design_draft.md` §15)**
   - `Rebirth` checks only cost and `ZoneCleared >= 2`. Sending `Rebirth` while `inLane` or `inMegaPod` resets `ZoneCleared` and `BestDepth` while the player stands at `x > 0`.
   - **Fix:** Reject `Rebirth` unless `Lane.getServerX(player) <= 0` and not `inMegaPod`.

6. **Major — Missing hero visual & ID specs (`03-heroes-summons.md` §Launch roster, `design_draft.md` §5)**
   - `Heroes.luau` requires `{id, name, rarity, template, palette, hair}` for 8 heroes, but no file specifies the hex `palette`, `hair` shapes, or 5 of the 8 `id` strings (`Economy.json` names only `ryo_thunderstep`, `hayate_tidecutter`, `rootking_eon`).
   - **Fix:** Add a table in `03` with exact snake_case `id`s, primary/accent hexes, and hair tuft counts (within the ≤ 20 parts/hero budget).

7. **Major — Unspecified Ultimate range bounds and `Slam`+boss overlap (`02-combat-math.md` §Ultimates & §Bosses)**
   - Builder must guess: (a) how `slash` (12 m) and `projectile` (20 m) map `serverX` to column indices, whether they stop at a living boss wall, and whether they hit the boss when `100 * zone <= serverX + range_m`; (b) whether `Slam` near a boss hits both columns within 1 m and the boss, or the boss only.
   - **Fix:** Specify column range `floor(serverX) + 1 .. min(bossColCap, floor(serverX + range_m))`, hit the boss if `100 * zone <= serverX + range_m` (stopping there), and state `Slam` hits columns within 1 m plus the boss if it passes the boss rule.

8. **Major — `OfferRules` schema & `AutoDelve`/Mega-Pod conflict (`06-ux-hud-offers.md` §Offers, `01-core-loop.md`)**
   - `06` does not suppress `lungs` when `Passes.deep_lungs` is owned or `coins2x` when `Passes.coins2x` is owned, and `OfferRules.canShow(trigger, ctx)` lacks a defined `ctx` table schema. **Fix:** Define `ctx = {inLane, lastNonShopOfferUtc, banksNoAfford, coins2xShownSession, ownedPasses}` and require `not owned`.
   - `01` does not say what happens if a player with `AutoDelve = on` enters the Mega-Pod portal at `x = -10 m` (`Autopilot` would keep holding Move right). **Fix:** Force `autoDelve = "off"` on Mega-Pod entry.

## Remaining Decisions Left to the Builder (Minor)

9. **Auto-Delve retreat Spore formula (`01` §Auto-Delve):** "1.2× what the walk home needs" has no formula in `02`. Specify `(serverX / walk_mps) * SporeDrain(serverX) * 1.2` (matching `econ_sim.py`).
10. **FTUE Step 8 server trigger (`06` §FTUE, `09` §Networking):** "second summon done" is ambiguous after the 45 s scripted Epic. Specify: server sets `FtueStep = 8` on the second total summon/free-summon (`Summon` or `Claim {what="free_summon"}`) while `FtueStep == 7`.
11. **`buyMax` speed cap (`design_draft.md` §6):** State `Formulas.buyMax` caps `speed` at `min(buy_max_cap, speed_max - L)` (`20 - L`).
12. **`Autopilot` hanging-thorn check (`design_draft.md` §21 vs `01`):** `design_draft.md` omits "never jumps under hanging thorns". Specify reading `Economy.hazards` (`hanging_start_m = 109`, `hanging_spacing_m = 18`, `hanging_half_width_m = 1`).
13. **`summon_roll` telemetry scope (`10` §Telemetry):** Clarify that fixed grants (FTUE Epic, Starter Pack, login day 7, daily shop slot 4) fire `SummonResult` without logging `summon_roll`.
14. **`Skip Summon Animation` vs `skipBelow` (`06` §Settings):** State that owning `skip_anim` overrides `Settings.skipBelow` to skip rarities 1–5 while keeping the slider max at `3`.
