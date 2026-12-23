# Audit of prompt p01: unified game-math engine

**Verdict:** the formulas mostly exist and the core server wiring works, but the prompt is not finished: 90 requirements, 32 DONE, 39 PARTIAL, 15 MISSING, 4 STUDIO-ONLY.

Audited at commit 4b3118d. No code changed. Ran: `econ_sim.py --test` (ok), `--parity` (no diff), 10/20/60 min-a-day sims (10 seeds, 10 h), `rojo build`, `selene src`, legacy-call grep. Studio was not opened. Model-routing instructions ("Sonnet/Haiku", "never spawn Opus") and "read these files first" are process rules that the repo cannot prove, so they are not counted.

File names without a folder: `Formulas`/`SummonOdds` in src/shared; `Economy.json`, `Config/Pets.luau` in src/shared/Config; `Lane`/`Combat`/`Economy.luau`, `SelfTest` in src/server; `Pets.luau:NN`/`Summon.luau` in src/server/Features; `Fx`/`Hud`/`LaneView`/`Camera`/`Input`/`MathUtil`/`Theme`/`Ftue` in src/client; `PetsView`/`CombatFx` in src/client/Features; `econ_sim.py` in tools; numbered .md files in docs/gdd.

| # | Requirement (short) | Status | Evidence | Gap / what to do |
|---|---|---|---|---|
| | **Global rules** | | | |
| 1 | All numeric constants in Economy.json | PARTIAL | Economy.json:1-31; PetsView.luau:31-32; Theme.luau:212-216; Camera.luau:21; econ_sim.py:89 | Math constants are there. Feel constants (pet spring, coyote, hitstop, camera rate) and sim margin 1.2 are not. Theme is allowed for UI by CLAUDE.md; decide, or amend the rule |
| 2 | Luau and Python read the same Economy.json | DONE | Formulas.luau:2; econ_sim.py:9 | - |
| 3 | Parity.json assertions cover the math and pass | PARTIAL | econ_sim.py:277-298; Formulas.luau:390-404; Lane.luau:2199-2218 | No parity for petStat/petBuffs, armor, crit, multi-strike, softCap, expectedPulls, coupon. Regenerating gave no diff; Luau side needs Studio |
| 4 | 8 GrassChopper guardrails never broken | PARTIAL | 00-master.md:51-60; econ_sim.py:311-312 | Guardrail 7 target is offline/active median <= 0.25 at 60 min/day; this run gave 0.50. Guardrail 6 (weak-point Slam) cannot be done: no client fires Slam (row 21). Only the Auto half of 7 is asserted |
| 5 | May 2026 paid random items compliance | PARTIAL | Summon.luau:154,170-171; PetsView.luau:190-192; Pets.luau:105-121 | Pet odds text is always computed at luck 1, the server rolls at the player's luck. Pet buy has no restricted check (Gems reach players partly via the VIP pass). Show live odds; get a policy call |
| | **1. Pets** | | | |
| 6 | 6 archetypes (ferocity, greed, slayer, endurance, fortune, haste), type fixed across rarities | DONE | Economy.json:7-14; Config/Pets.luau:12-19 | - |
| 7 | Rarity scales Rare to Secret | PARTIAL | Economy.json:79; Formulas.luau:196-201 | 5 tiers, but named C/B/A/S/SS, not Rare..Secret |
| 8 | Unbounded scale 1, 1.8, 3.2, 6, 12 | DONE | Economy.json:3 | - |
| 9 | Bounded scale 1, 1.5, 2.2, 3, 4.2 | DONE | Economy.json:4 | - |
| 10 | Awakening stars +20% each | PARTIAL | Formulas.luau:207; Pets.luau:69,121 | Formula reads entry.stars; nothing ever gives a pet stars |
| 11 | Shiny x1.25 | PARTIAL | Formulas.luau:207; Pets.luau:69,121 | Formula reads entry.shiny; pets can never roll Shiny |
| 12 | petStackEffective: linear to T, log tail, C1 | DONE | Formulas.luau:215-221; econ_sim.py:202-203 | - |
| 13 | Stacking rewards 2-3 identical pets vs diversifying | PARTIAL | Economy.json:71,15-18; Formulas.luau:224-240 | Only 2 pets can be equipped, so 3 is impossible. T=1.0 means tiers below SS never diminish for dmg/amber |
| 14 | petBuffs from owned EquippedPets UIDs on server, deduplicated | DONE | Pets.luau:60-74 | - |
| 15 | Buckets fed: PetDmg, PetAmber, BossMult, SporeCap, HazardResist, BaseLuck, SwingSpeed, CritChance | DONE | Lane.luau:416,1148,1253,1346,1427-1432,1857; Summon.luau:167 | DailyShop.luau:30-40 luck estimate omits pet luck (only greys a potion) |
| 16 | ArmorPen bucket fed to combat | PARTIAL | Economy.json:10; Formulas.luau:224-240 | Computed and shown in the pet UI ("armor pierce") but no code consumes it. Players buy a stat that does nothing |
| | **2. Damage** | | | |
| 17 | Multiplicative buckets: blade, tier, hero, pet, rebirth, combo, boss, field, crit | PARTIAL | Formulas.luau:80-93; Lane.luau:1346,1519 | All present except an elemental part of BossOrElem and Variance. Ultimates/Slam never crit |
| 18 | Server Variance Uniform(0.94, 1.06) | MISSING | (none) | Add to config and roll in onCutBatch; sim uses mean 1 |
| 19 | ArmorMult = K/(K+max(0, armor-pen)) | PARTIAL | Formulas.luau:243-245; Economy.json:19 | armorMult is only called by selfTest |
| 20 | Target armor: 0 in zone 1, scaling zone 2+, bosses, zone 3+ | MISSING | (none; Economy.json zones have no armor) | Add per-zone/boss armor and call armoredDamage |
| 21 | Slam on open weak point applies armor pen (Slam reachable) | MISSING | Combat.luau:55,177; Lane.luau:1346-1353; Ftue.luau:179 | No pen. Worse: no file in src/client fires the Slam remote, so the 3x weak point and the "jump again to slam" hint do nothing |
| 22 | Damage floor >= 1 | PARTIAL | Formulas.luau:247-249 | Only inside armoredDamage, which nothing calls |
| 23 | Overcrit tier = floor(c) + hit; CritMult = 1 + tier*(M-1); c > 1 allowed | DONE | Formulas.luau:251-257; Lane.luau:222-229 | Note: max c in game is far below 1, so tiers 2-3 never appear |
| 24 | PRD for the fractional part, n resets on hit | DONE | Formulas.luau:262-299; Lane.luau:222-229 | - |
| 25 | critTier in LaneDelta | DONE | Lane.luau:1224-1237,1369-1388 | - |
| 26 | Damage text yellow/orange/red by tier | DONE | Theme.luau:420-425; Fx.luau:70-72,539 | - |
| 27 | Hitstop escalates with tier | MISSING | CombatFx.luau:368-370; Fx.luau:469-479 | Same stop for every crit tier |
| 28 | Swing rate capped at f_cap (e.g. 5/s) | PARTIAL | Lane.luau:1430-1431,1470 | No f_cap constant; cap = current Swing-level rate (max level = 5/s) |
| 29 | Excess converts to echo hits (linear DPS) | DONE | Formulas.luau:301-309; Lane.luau:1470,1510-1517 | - |
| 30 | Overkill carry (e.g. 0.60) to next living column in cut width, stop at boss | DONE | Formulas.luau:311-313; Lane.luau:1520-1535; Economy.json:22 | Uses 0.5 (prompt's 0.60 is an example). No effect at cut width 1 |
| | **3. Delve** | | | |
| 31 | returnSporeCost discrete sum of drain/retreatSpeed | PARTIAL | Formulas.luau:315-322; Economy.json:23; Hud.luau:117 | Formula matches. retreat_speed 2.0 disagrees with real walk 8 m/s; HUD overrides it, sim/parity/diagnostics use 2.0 |
| 32 | "Safe Return" marker on Spore bar | PARTIAL | Hud.luau:112-119,263-265,470-477 | An unlabelled thin tick; nothing says what it means |
| 33 | Sim uses integral to verify optimal turn-back depth | MISSING | econ_sim.py:80-104 | Bot uses back*drain*1.2 approximation |
| 34 | Sim proves Recall is only a clutch rescue | MISSING | econ_sim.py (no recall code) | Model recall |
| 35 | Recall only < 30% Spore, 25% fee | DONE | Economy.json:232-235; Lane.luau:306-312,2044 | - |
| 36 | ComboMult = 1 + 0.5*k/(k+25) | DONE | Formulas.luau:324-326; Lane.luau:1473,1519 | - |
| 37 | Combo decays after 3.5 s | DONE | Lane.luau:1815-1818 | - |
| 38 | Combo resets on hazard hit and hub return | DONE | Lane.luau:588,1861-1864 | - |
| 39 | SporeLoss = flatS + pctCap*SporeCap | PARTIAL | Lane.luau:238 | pctCap is hard-coded 0 and not in config: no scaling with cap |
| 40 | Multiplicative resist from pets/heroes, never immune | PARTIAL | Formulas.luau:328-334; Lane.luau:1856-1857 | Never immune. Gets one stacked pet value; heroes give no resist |
| 41 | 0.75 s server hazard i-frames | DONE | Lane.luau:232-238; Economy.json:27 | - |
| | **4. Gacha and economy** | | | |
| 42 | Truncated geometric E[N] in SummonOdds and sim | PARTIAL | Formulas.luau:344-346; econ_sim.py:251 | Lives in Formulas, never called in either language; not in SummonOdds |
| 43 | Consolidated rate p_eff = 1/E[N] | PARTIAL | Formulas.luau:348-350 | Never called; no Python version |
| 44 | Featured E[N] = E[N]/featuredShare | MISSING | (none) | Add |
| 45 | Luck elasticity audit at L = 1,2,5,10,20 | MISSING | econ_sim.py:254-272 | No audit. Manual run: Legendary 5/9.5/20.5/33.3/33.3%, Mythic .55/1.04/2.25/3.67/3.67%, Secret .01/.019/.041/.067/.067% (cap 10 makes 20 = 10) |
| 46 | Coupon collector forecast: 30 heroes, 6 pets, pulls and days, F2P vs payer | PARTIAL | Formulas.luau:352-358; econ_sim.py:252,270 | Only prints m=6. No rarity weighting, days or payer split |
| 47 | BuyMax closed-form guess + exact round3 reconcile | DONE | Formulas.luau:361-385; Economy.luau:64 | - |
| 48 | BuyMax in O(1)/O(log n) | PARTIAL | Formulas.luau:373-375 | Still sums n prices (n <= 100); harmless |
| 49 | softCap for extreme buckets | PARTIAL | Formulas.luau:336-341 | Never applied; no threshold/exp in config |
| 50 | Sim asserts Zone 5 / Rebirth 50 finite, monotonic, < 1e300 | MISSING | econ_sim.py:300-323 | Luau has a small check (Formulas.luau:469-471) where tierMult clamps to 2 zones |
| | **5. Client smoothness** | | | |
| 51 | MathUtil zero-allocation exponential damp | PARTIAL | MathUtil.luau:8-15; Camera.luau:52-57 | Exists, never called; Camera has its own equivalent |
| 52 | Critically damped spring for camera lead and pet follow | PARTIAL | MathUtil.luau:18-23; Camera.luau:131; PetsView.luau:139-141 | springStep never called. Camera uses exp damp; pets use a frame-dependent spring with zeta about 0.77 |
| 53 | Coyote time 0.10 s + jump buffer 0.12 s | DONE | Input.luau:12-13,44-47,163-172 | - |
| 54 | Slam input buffer 0.12 s | MISSING | Input.luau:110-140 (no Slam action) | See Slam row |
| 55 | Logarithmic hitstop clamp(0.025+0.015 ln r, .025, .085) | PARTIAL | MathUtil.luau:26-31; Theme.luau:215 | Never called; fixed hitstops are used |
| | **Wave 1** | | | |
| 56 | Audit existing math | DONE | docs/gdd/math-spec.md:1-44; stat-budget.md | math-spec is stale ("nothing wired", wolf pet) |
| 57 | Lock scaling, T, K, f_cap, carry, hazard, soft-cap values in config | PARTIAL | Economy.json:2-31 | f_cap, soft cap, pctCap, zone armor absent |
| 58 | Budget sheet: 30 heroes + 6 archetypes on DPS/Amber/eSpore/Luck | PARTIAL | docs/gdd/stat-budget.md | Heroes done. Pets section covers 4 old kinds by rolled pct, which no longer drives anything |
| 59 | Every archetype competitively viable | PARTIAL | Economy.json:7-14,84; stat-budget.md | Not audited for archetypes; slayer's armor pen is dead |
| 60 | Sim models pets, stacking, overcrit, multi-strike, armor, return integral | PARTIAL | econ_sim.py:65-104,197-272 | Helpers and diagnostics only; the bot that sets pacing uses none |
| 61 | Sim models Base and Dojo | PARTIAL | econ_sim.py:76-78,148 | Dojo yes; Base plots (live Amber income) not modelled |
| 62 | Sim gacha diagnostics (E[N], elasticity, coupon) | PARTIAL | econ_sim.py:254-272 | Only coupon(6) |
| 63 | --test and --parity pass | DONE | ran in this audit: 'self-test ok'; Parity.json no diff | - |
| 64 | 10/20/60 min/day sims meet pacing targets and guardrail 7 | PARTIAL | 04-economy-progression.md:39-52 | Ran (10 seeds, 10 h). 60 min/day medians: zone 2 boss 60 (doc 105), Rebirth 1 70 (120), Rebirth 5 244 (366): about 35-45% faster. Offline ratio 0.50 vs 0.25 target |
| 65 | Commit per wave | DONE | git 64311de, 3dc9ee4, 8928840 | No Wave 4 commit |
| | **Wave 2** | | | |
| 66 | Formulas pure and --!native-safe | DONE | Formulas.luau:192-385 | Only state is the prdC cache |
| 67 | SummonOdds upgraded with new math | MISSING | SummonOdds.luau:104-212 | No new helpers |
| 68 | Wire into Lane, Combat, Economy, Summon | PARTIAL | Lane.luau:1393-1541; Economy.luau:64; Summon.luau:167; Combat.luau:75 | Armor, return math on server, and Slam path not wired |
| 69 | Test 1: Parity match incl. E(P,T) at P, 2T, 4T | PARTIAL | Lane.luau:2203-2205; Formulas.luau:413-417 | Stack points ok; not every formula |
| 70 | Test 2: multi-strike expectation at 3, 5, 6.5, 11 | DONE | Formulas.luau:419-426 | Uses cap 2 |
| 71 | Test 3: PRD overcrit mean over 10k within 1% | DONE | Formulas.luau:428-439 | - |
| 72 | Test 4: resist and armor never 0 | DONE | Formulas.luau:441-443 | - |
| 73 | Test 5: BuyMax equals single buys, 10 levels | DONE | Formulas.luau:445-460; Economy.luau:196-246 | - |
| 74 | Test 6: truncated E[N] and odds sum for L = 1..25 | PARTIAL | SummonOdds.luau selfTest (luck 1,5,10,25,50) | No E[N] test; not every L |
| 75 | Test 7: return cost increasing; Rebirth 50 / Zone 5 finite | PARTIAL | Formulas.luau:462-471 | Zone 5 tierMult clamps to 2 zones |
| | **Wave 3** | | | |
| 76 | Combo counter badge | DONE | Hud.luau:122-139,479-483 | - |
| 77 | Pet effective stacked stats in Equip UI | PARTIAL | PetsView.luau:156-184,296-304 | Each row shows that pet alone; the stacked total is never shown (only used for Spore cap) |
| 78 | Multi-Strike echo sparks | MISSING | LaneView.luau:881-887 (non-crit server hits draw nothing) | Haste pet is invisible |
| 79 | Overkill multi-column cleave visuals | MISSING | (none) | Add |
| 80 | Client prediction matches server damage (Wave 3 integration) | PARTIAL | LaneView.luau:107,747-785; Lane.luau:1427 | Prediction has no pet damage bonus |
| | **Wave 4** | | | |
| 81 | rojo build exit 0 | DONE | ran: 'Built project' | - |
| 82 | selene 0 errors | DONE | ran: 0 errors, 0 warnings | - |
| 83 | No legacy wait/spawn/delay | DONE | ran grep: 0 (vendored ProfileStore excluded) | - |
| 84 | Studio SELFTEST OK, 0 console errors/warnings | STUDIO-ONLY | SelfTest.server.luau:30-55 | Play in Studio; read server and client output |
| 85 | Playtest 1/2/3 identical vs mixed pets | STUDIO-ONLY | - | Only 2 can be equipped; check readout and real effect |
| 86 | Playtest echo hits, crit colours, cleave, Safe-Return, hazards + i-frames | STUDIO-ONLY | - | Orange/Red need crit > 100%, not reachable; echo/cleave visuals missing |
| 87 | Mobile budgets <= 16.67 ms, <= 8 ms heartbeat, 0 hot-loop allocations | STUDIO-ONLY | Pets.luau:60-74; Lane.luau:1419 | MicroProfiler. petBuffs allocates tables per CutBatch |
| 88 | Fix-and-reverify until all green | PARTIAL | this audit | Guardrail 7 and pacing are not green |
| 89 | Sync GDD 02, 03, 04 | MISSING | docs/gdd/02-04 (no pet buff, overcrit, multi-strike, combo, armor text) | Sync |
| 90 | Master Math & Balance Report | MISSING | (no such doc) | Write it |

## Top 10 gaps by player impact

1. **Slam does nothing**: no client code fires the `Slam` remote, although the hint tells players to jump again. The boss weak point (3x) is unreachable.
2. **Haste pet and echo hits are invisible**: extra hits draw no number or spark; overkill cleave has no visual.
3. **Damage prediction ignores pet damage**: with a Ferocity pet, numbers and column health on screen lag the server.
4. **Pacing is 35-45% faster than the doc**: Rebirth 5 at a median 244 min against 366, so content runs out sooner; offline Dojo income is double its target.
5. **Slayer's "armor pierce" does nothing**: there is no armor anywhere, so the UI sells a dead stat.
6. **Pet odds shown are not the odds rolled**: the text always uses luck 1; lucky players see wrong numbers (also a compliance risk).
7. **No stacked pet total in the pet window**: players cannot see what two pets give together or why the second one gives less.
8. **Safe-Return tick has no label**: the main turn-back cue reads as a stray line.
9. **Crits feel the same at every tier and hits lack weight scaling**: logarithmic hitstop is written but unused; no damage variance.
10. **Camera and pet follow not using the spring**: pets wobble and behave differently at low frame rates.
