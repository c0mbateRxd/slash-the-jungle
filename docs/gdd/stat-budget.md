# Stat budget: heroes and pets

Read-only audit. No code was changed. Formulas come from the code (`Formulas.heroBonus`, `Formulas.swingDamage`, `Formulas.ultimateDamage`, `SummonOdds.heroShares`, `Pets.tierOdds`). Every number comes from `src/shared/Config/Economy.json`.

## Assumptions

- **Hero at base:** not shiny, 0 stars, no trait (traitMult 1). The hero is the only squad member. The naked swing is 1: blade level, zone tier, rebirths and pets all at zero.
- **% DPS** is the total swing-damage multiplier against the naked swing, as a percent above 1: `(1 + heroBonus) × (1 + ultimate share) − 1`.
  - Slash and projectile ultimates: `mult × rarity_mult / cuts_to_charge` per cut, with mult 4.
  - Dash ultimate: mult 3, same formula.
  - Field: while active, the multiplier is `1 + rarity_mult`. It covers `5 s × 2.5 swings/s / 100 cuts = 12.5%` of swings at base speed.
- **Outlier ratios use the total multiplier** (1 + bonus), not the bonus alone. Comparing the bonus alone would flag Rare heroes for small absolute gaps.
- **% Amber** is the base-plot `amber_per_s[rarity]` as a percent of Rare (0.5/s = 100). Amber depends only on rarity in code, so heroes of one rarity are identical.
- **% effective Spore:** no hero field touches Spore in code (`sporeCap` takes only pass and pet multipliers). Heroes are 0.
- **Luck (heroes)** is the per-hero summon chance: `SummonOdds.heroShares`, the rarity share split evenly over its heroes. Shown at luck 1 and at the luck cap (10). Heroes grant no Luck stat.
- **Pets:** each tier's roll is uniform in its range, so the expected value is the midpoint. `E[pct] = Σ weight × midpoint`, with tiers A, S and SS weighted by luck. Pct is in percent points. A pet fills only its own kind column.
- **Outliers:** heroes are compared with the median of their rarity. Pets have no rarity, so they are compared with the median of the four pets, on `E[pct] per 100 coins`. Pet kinds have different units, so this is a rough value check only.

## Heroes (30)

Rarity medians of the total DPS multiplier: Rare 1.144, Epic 1.378, Legendary 1.944, Mythic 3.36, Secret 9.89.

| Hero | Rarity | Ultimate | % DPS | DPS × median | % Amber | % eff. Spore | Luck % (luck 1) | Luck % (luck 10) |
|---|---|---|---:|---:|---:|---:|---:|---:|
| kenta_windstep | Rare | slash | 14.40 | 1.00 | 100 | 0 | 9.31 | 6.20 |
| mira_sparkfist | Rare | field | 23.75 | 1.08 | 100 | 0 | 9.31 | 6.20 |
| yuki_frostbow | Rare | projectile | 14.40 | 1.00 | 100 | 0 | 9.31 | 6.20 |
| smash_kid | Rare | dash | 13.30 | 0.99 | 100 | 0 | 9.31 | 6.20 |
| rod_hunter | Rare | projectile | 14.40 | 1.00 | 100 | 0 | 9.31 | 6.20 |
| cherry_medic | Rare | field | 23.75 | 1.08 | 100 | 0 | 9.31 | 6.20 |
| leaf_brawler | Rare | dash | 13.30 | 0.99 | 100 | 0 | 9.31 | 6.20 |
| dragon_slayer | Rare | projectile | 14.40 | 1.00 | 100 | 0 | 9.31 | 6.20 |
| ryo_thunderstep | Epic | dash | 35.85 | 0.99 | 250 | 0 | 2.86 | 1.90 |
| shin_mirrorkin | Epic | field | 54.37 | 1.12 | 250 | 0 | 2.86 | 1.90 |
| half_cold | Epic | field | 54.37 | 1.12 | 250 | 0 | 2.86 | 1.90 |
| one_eye_ghoul | Epic | dash | 35.85 | 0.99 | 250 | 0 | 2.86 | 1.90 |
| grimoire_knight | Epic | slash | 37.80 | 1.00 | 250 | 0 | 2.86 | 1.90 |
| soul_reaper | Epic | slash | 37.80 | 1.00 | 250 | 0 | 2.86 | 1.90 |
| titan_boy | Epic | field | 54.37 | 1.12 | 250 | 0 | 2.86 | 1.90 |
| hayate_tidecutter | Legendary | slash | 94.40 | 1.00 | 620 | 0 | 0.833 | 5.55 |
| kaida_emberfang | Legendary | projectile | 94.40 | 1.00 | 620 | 0 | 0.833 | 5.55 |
| juro_galeblade | Legendary | dash | 90.80 | 0.98 | 620 | 0 | 0.833 | 5.55 |
| blast_rival | Legendary | projectile | 94.40 | 1.00 | 620 | 0 | 0.833 | 5.55 |
| flame_pillar | Legendary | slash | 94.40 | 1.00 | 620 | 0 | 0.833 | 5.55 |
| avenger_shinobi | Legendary | dash | 90.80 | 0.98 | 620 | 0 | 0.833 | 5.55 |
| sora_stillhour | Mythic | field | 312.50 | 1.23 | 1560 | 0 | 0.110 | 0.733 |
| mirelle_starweaver | Mythic | slash | 236.00 | 1.00 | 1560 | 0 | 0.110 | 0.733 |
| one_punch | Mythic | dash | 227.00 | 0.97 | 1560 | 0 | 0.110 | 0.733 |
| captain_blades | Mythic | slash | 236.00 | 1.00 | 1560 | 0 | 0.110 | 0.733 |
| saiyan_prince | Mythic | projectile | 236.00 | 1.00 | 1560 | 0 | 0.110 | 0.733 |
| rootking_eon | Secret | dash | 705.00 | 0.81 | 3900 | 0 | 0.0025 | 0.0167 |
| spiky_saiyan | Secret | projectile | 740.00 | 0.85 | 3900 | 0 | 0.0025 | 0.0167 |
| quake_emperor | Secret | field | 1037.50 | 1.15 | 3900 | 0 | 0.0025 | 0.0167 |
| time_vampire | Secret | field | 1037.50 | 1.15 | 3900 | 0 | 0.0025 | 0.0167 |

Luck columns sum to 100% in each column (checked by script). Rarity steps in base Amber are about ×2.5 each.

## Pets (4)

Expected pct at luck 1: 7.56. At luck 10: 14.14. Median of "pct per 100 coins" across the four pets: 4.41.

| Pet | Kind | Cost | E[pct] luck 1 | E[pct] luck 10 | Pct per 100 coins | × median | Flag |
|---|---|---:|---:|---:|---:|---:|---|
| Foxy Ember (fox) | Amber | 100 | 7.56 | 14.14 | 7.56 | 1.71 | **high (>1.5×)** |
| Lucky Neko (cat) | Luck | 150 | 7.56 | 14.14 | 5.04 | 1.14 | |
| Pan-Pan Breath (panda) | Spore | 200 | 7.56 | 14.14 | 3.78 | 0.86 | |
| Tora Fang (tiger) | Damage | 300 | 7.56 | 14.14 | 2.52 | 0.57 | **low (<0.67×)** |

Columns for the pet kinds: fox is Amber 7.56, cat is Luck 7.56, panda is Spore 7.56, tiger is DPS 7.56. The other columns are 0.

## Outliers and suggested changes

**Heroes: none flagged.** Total DPS multipliers sit within 0.81× to 1.23× of their rarity median. Field heroes run 8–23% above their rarity median, and the lowest dash hero runs 19% below. That is inside the 1.5× and 0.67× lines.

**Pets: two flagged.** Both are judged on the rough pct-per-coin measure above.

- **Tora Fang (tiger), 0.57×:** set `Economy.json` `pets.cost.tiger` from 300 to 170. That gives 4.45 per 100 coins, 1.01× the median.
- **Foxy Ember (fox), 1.71×:** set `pets.cost.fox` from 100 to 170. That gives 4.45 per 100 coins, 1.01× the median.

Both changes move the pets toward the median and do not touch heroes. If the design wants the damage kind priced higher, the alternative is to raise the tiger's damage roll instead of cutting its cost. The owner must choose, since pct units differ between kinds.

**Not an outlier, noted for the design:** the rarity ladder for hero bonus is 0.1, 0.3, 0.8, 2.0, 6.0 (`odds[r][3]`). That is about ×2.5–3 per step, and the total multiplier median goes 1.14, 1.38, 1.94, 3.36, 9.89. The rule only checks within rarity, so this step size is not flagged.

## Check

`docs/gdd/stat-budget.md` exists. The numbers were generated by a read-only Python script from the Economy.json values and the Heroes.luau list, using the formulas above. No code changed.
