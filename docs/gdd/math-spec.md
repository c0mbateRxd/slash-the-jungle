# Math spec: unified game-math core

Code: `Formulas.luau` (pure functions). Constants: `Economy.json` key `math` (plus `crit_mult`, `buy_max_cap`, existing pet `tiers`). Nothing here is wired into Lane, Combat, Summon or `econ_sim.py` yet. Values are starting numbers **[TUNE]**.

## Pets
- **Scales per rarity (C, B, A, S, SS).** Unbounded (ferocity, greed, slayer): [1.0, 1.8, 3.2, 6.0, 12.0]. Bounded (endurance, fortune, haste): [1.0, 1.5, 2.2, 3.0, 4.2]. Bounded stats feed caps and resists, so the top tier grows slowly.
- `petStat(archetype, rarity, stars, shiny)` = base x scale[rarity] x (1 + 0.2 x stars) x (1.25 if shiny). Rarity is a tier index 1..5 or a tier name. Returns one value per bucket the archetype feeds.
- `petStackEffective(raw, T)` = raw if raw <= T, else (3T + T ln((3raw - 2T) / T)) / 3. Value and slope both equal 1 at T (C1), then growth slows to 1/3 of linear at first and keeps falling. Stops pet stacking from breaking the curve.
- `petBuffs(list)` sums `petStat` per bucket, then applies `petStackEffective` with the bucket's T (`pet_stack_T`). `bossMult` is returned as 1 + bonus. `hazardResist` is capped at 0.99.
- Config/Pets.luau gives every pet an `archetype`: tiger ferocity, fox greed, wolf slayer, panda endurance, cat fortune, bunny haste. Wolf and bunny are new (no models yet; PetsView warns about a missing model, and `kind = "swing"` has no label in PetsView's `KIND_TEXT`).

Effective value of one pet, 0 stars, not shiny:

| Archetype (scale) | Bucket | C | B | A | S | SS |
|---|---|---|---|---|---|---|
| ferocity (unbounded) | dmg | 0.05 | 0.09 | 0.16 | 0.3 | 0.6 |
| greed (unbounded) | amber | 0.05 | 0.09 | 0.16 | 0.3 | 0.6 |
| slayer (unbounded) | bossMult | 0.06 | 0.108 | 0.192 | 0.36 | 0.72 |
| slayer (unbounded) | armorPen | 4 | 7.2 | 12.8 | 24 | 48 |
| endurance (bounded) | sporeCap | 0.03 | 0.045 | 0.066 | 0.09 | 0.126 |
| endurance (bounded) | hazardResist | 0.02 | 0.03 | 0.044 | 0.06 | 0.084 |
| fortune (bounded) | luck | 0.03 | 0.045 | 0.066 | 0.09 | 0.126 |
| haste (bounded) | swingSpeed | 0.02 | 0.03 | 0.044 | 0.06 | 0.084 |
| haste (bounded) | critChance | 0.01 | 0.015 | 0.022 | 0.03 | 0.042 |

## Combat
- `armorMult(armor, pen)` = K / (K + max(0, armor - pen)), K = 100. Always > 0. `armoredDamage` floors the result at 1.
- **Overcrit.** `critTier(c, hit)` = floor(c) + (1 if hit). `critMult(tier)` = 1 + tier x (crit_mult - 1). The hit roll uses only the fractional part of c, so the mean multiplier is 1 + c x (M - 1) for any c.
- **PRD.** `prdC(f)` finds C by bisection (60 steps, cached) so that a hit chance of min(1, n x C) on the n-th swing since the last hit gives a long-run rate of f. `prdChance(f, n)` = min(1, n x C). Streaks are shorter than with a plain roll.
- **Multi-strike.** `multiStrike(fRaw, fCap, roll)`: at or under the cap, no extra hits. Over it, swings stay at the cap and each swing lands floor(m) + (1 if roll < frac(m)) hits, m = fRaw / fCap. Expected hits per second equal fRaw, so extra speed never gets wasted.
- `overkillCarry(leftover)` = leftover x 0.5.
- `comboMult(k)` = 1 + 0.5 x k / (k + 25). Combo decays after 3.5 s (constant only).
- `hazardLoss(flat, pctCap, sporeCap, resists)` = (flat + pctCap x sporeCap) x product of (1 - r). Each r is clamped to 0.99, so a hazard never reaches zero damage. Hazard i-frame: 0.75 s (constant only).
- `softCap(x, threshold, exp)` = x up to the threshold, then threshold x (x / threshold)^exp.

## Economy
- `returnSporeCost(depth, drainMult, retreatSpeed)` = sum over i = 1..ceil(depth) of `sporeDrain(i, drainMult)` / retreatSpeed (default 2.0). Strictly increasing in depth.
- `buyMaxFast(card, L, coins)`: n = floor(log_r(1 + coins (r - 1) / (c0 r^L))), clamped to `buy_max_cap` (and the speed max), then nudged up or down against the exact round3 prices. Always equals `buyMax`; falls back to `buyMax` if the closed form overflows.

## Gacha helpers
- `expectedPulls(p, pity)` = (1 - (1 - p)^pity) / p. `consolidatedRate` = 1 / expectedPulls. `couponCollector(m)` = m x H_m. SummonOdds is untouched.

## Self-test
`Formulas.selfTest()` checks: stack continuity, slope and monotonic values at T, 2T, 4T; exact multi-strike expectation for fRaw 3, 5, 6.5, 11; a 10000-swing seeded PRD plus overcrit mean within 1% for c = 0.25 and 1.4; hazardLoss > 0 at 0.99 resists; armorMult > 0; 10 buyMaxFast cases equal buyMax; returnSporeCost rising over depth 1..500; Rebirth 50 and zone 5 values finite and under 1e300.
