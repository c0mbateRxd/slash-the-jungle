# Zone 1 boss: live server vs simulator (2026-12-23)

## Result

The live boss rule and the simulator's agree. The account in the playtest is far weaker than the bot that kills the boss. No combat code or design number was changed.

The task assumed the bot kills with "far fewer upgrades". It is the other way round: in `econ_sim.py` (seeds 1-3) the bot kills with blade 45-48, lungs 35-36, speed 20 and a squad bonus of 0.5-1.2. Those levels cost about 11M Amber. The playtest account had about 960K.

A profile of blade 33, speed 18 and no squad gives 0.293% of boss HP per second, which matches the observed 0.3%. This is a fit: the account's real levels and squad were not recorded.

## Term by term

Profile: blade 40, lungs 30, speed 20, no squad, no pets, no passes, zone 0 cleared.

| Term | Sim (`delve`, `dps`) | Live (`Lane`, `Formulas`) | Value |
|---|---|---|---|
| Boss HP | `boss_cols * hp(100)` | `bossHp(1)` = `80 * columnHp(101)` | 29.09M both |
| Blade damage | `30 * 1.148^L` | `bladeBase(L)` | 7,495 both |
| Squad, rebirth, boss tier | multiplied in | same, in `swingDamage` | x1 both |
| Crit | mean 1.05 | PRD roll, same long-run mean | 1.05 both |
| Swings per second | `2.5 * (1 + 0.05 * speed)` | same, also the token bucket refill rate | 5 both |
| Cut width on boss | applied | applied in `damageBoss` for swings and Ultimates | 6 both |
| Combo | none | resets 3.5 s after the last kill, so x1 during a long fight | x1 both |
| Multi-strike | none | only with pet haste; one hit per token otherwise | 1 hit both |
| Armor | none | none on the boss | n/a |
| Pet `bossMult`, damage | none | 1 and 0 without pets; pets only raise them | x1 both |
| Slam | none | 3x, or 9x once per open window, no width | extra damage live |
| Drain at 100 m | `(1 + d/40) * drain_mult` | same; no boss-area multiplier | 3.5/s both |
| Spore cap | `25 + 4 * lungs` | same | 145 both |
| Damage per second | 236,106 | 236,106 | 0.81%/s |
| Time to kill | 123 s | 123 s | |
| Spore time at the wall, walk not counted | 41 s | 41 s | cannot kill in either |

## Where live differs from the sim

- The client swings once per `Heartbeat` after the interval has passed and restarts the timer from that frame, so it loses part of a frame each swing. By calculation this is a few percent at 60 fps and about 10% at 30 fps (`LaneView.onHeartbeat`). Not measured, not changed.
- Columns 98-100 regrow every 20 s and each takes one swing from the boss.
- Thorn waves cost 4 s of Spore per hit on the way in. The sim has no hazards.
- The sim keeps 1.2x the walk home in reserve before it fights. Live does not require this, so here the sim is stricter.

None of these comes close to the 12x damage gap between the fitted profile (85K/s) and the bot (about 1.05M/s).

## The "Slams do ~3% each" observation

It does not fit the code. A Slam is 3x one swing with no cut width. At blade 33 with no squad that is 0.03% (closed) or 0.09% (weak point open). A 3% Slam would mean swings of 6% each at width 6, which contradicts 0.3% per second. It was probably 0.03%; check this in the next playtest.

## Guard

`Parity.json` now has `bossDps` for two profiles, written by the sim, and `Formulas.selfTest` compares the live formulas with it. It catches drift in damage, crit mean, swing rate or cut width. It does not run `Lane.damageBoss`. No assert could have caught this report, because the two sides already matched.

## Open for the owner

- Whether a 960K account should be able to kill the zone 1 boss is a pacing decision. If yes, change `boss_cols` or the costs and rerun the sim.
- `docs/gdd/00-master.md` says the zone 1 boss falls at 17.0 min (sim v10). The current sim says 9.2 min (median of 20 seeds) and offline income 0.47x active, against 0.24x in the same line. The GDD numbers are out of date.
