# 01 · Core Loop and Mechanics

Part of the [GDD master](00-master.md). Numbers come from `tools/economy.json` and `tools/econ_sim.py` unless tagged **[TARGET]** or **[TUNE]**.

## The 3-minute loop

| Step | What the player does | Rule |
|---|---|---|
| 1. Delve | Holds right (stick or D) in their own lane | Auto-swing cuts the vine columns in front of them. A column's HP is `60 × 1.091^d` and its coins are `15 × 1.0745^d × (1 + d/25)` at depth `d` metres. |
| 2. Push or turn | Watches the Spore bar | Spore drains `1 + d/40` per second. Capacity is `25 + 4 × Lungs` seconds. The bar turns yellow at 50% and red at 30%. |
| 3. Retreat | Walks left | Columns cut more than 20 s ago **[TUNE]** have grown back with 25% HP and pay 2× coins. Walking speed is 8 m/s. |
| 4. Bank | Reaches the hub (x ≤ 0) | Banking is automatic: "+12.4M banked" pops up with a coin-burst sound (see [07](07-audio.md)). |
| 5. Spend | Taps Upgrades / Summon | Buy or Buy Max on one vertical card list; see [04](04-economy-progression.md). |
| 6. Boss | Reaches 100 m in the current zone | Heartroot fight. HP = 80 columns at the boss depth. The fight uses the Spore left after keeping enough for the walk home. |

Running out of Spore: the player is pulled back to the hub and loses 100% of the unbanked bag. The out-of-Spore screen offers **Keep Loot** (29 R$, or free once a day by rewarded video when the game is eligible). This screen appears anyway; it is not a pop-up added for selling.

Recall: hold Skill for 2.5 s standing still (cancelled if hit) to return with the full bag. Or tap **Recall Now** on the red-Spore warning and pay 25% of the bag. Both options sit on the existing Skill button, so no new button is added.

## Why jumping matters (fixes GrassChopper's "jump is useless")

| Use | Mechanism | Reward |
|---|---|---|
| Thorn waves | From zone 1 at 40 m, a ground wave rolls toward the player every 6–9 s **[TUNE]** | Getting hit costs 4 s of Spore |
| Aerial gem pods | Floating pods at 3–5 studs height, 1 per ~15 m | 5–15 Gems each; the main free Gem source besides playtime |
| Slam | Press Jump again in the air | Damage = 3 × swing damage over a 6-stud width; the only attack that hits the boss's glowing weak point (×3) |

## Zones (V1 ships zones 1–2)

| Zone | Depth | Hazard (from ZoneConfig) | Boss | Drop |
|---|---|---|---|---|
| 1 Rootwild | 0–100 m | thorn waves from 40 m | Heartroot | Blade Tier 2 (×7 damage) |
| 2 Thornmarsh | 100–200 m | thorn waves + hanging thorns (jump timing) | Heartroot Elder | Blade Tier 3 (×7) + Rebirth unlocked |
| 3–5 | Saturday updates | darkness, aerial crystals, boss rush | | |

The Blade Tier jump came from the simulator. Without it, zone 2 took 209 minutes (median), a GrassChopper-style grind. With ×7, the median player beats zone 2's boss at 97 min.

## Squad behaviour

Up to 3 heroes (4 with the pass) walk behind the player in a line, 2 studs apart. Each attacks the nearest column in front of the player every 0.8 s with its archetype effect, adding its rarity bonus to damage ([03](03-heroes-summons.md)). The lead hero's Ultimate charges by 1% per column cut. At 100% the Skill button glows, and tapping it fires the Ultimate.

## Auto-Delve (decided in round 2: 5 of 7 reviewers for free, 1 for a battery, 1 against)

**Decision:** unlocked free after the zone 1 boss. It walks to 80% of your best depth and returns safely, earning **50% [TUNE]** of what active play earns. It appears as a toggle in the hub's Delve panel, not as a combat button.
**Why:** APL players expect Auto, and Mega-Pod events need players online. Ranking ignores playtime past 60 min a day, so AFK time doesn't help ranking but doesn't hurt it either. Half-rate earnings keep active play the best way to progress (this answers APL's "AFK slop" complaint).
**Counter-argument kept on record:** zoom-out said Auto weakens our "active control" difference. The 50% rate is our answer. Telemetry tags every run `is_auto` so the split can be measured.

## Server event: Mega-Pod (every 15 min **[TUNE]**)

A shared lane opens in the hub for 90 s. A giant pod must be carried from 60 m to the hub (the carrier moves 30% slower, and anyone can take over carrying). Players clear the vines ahead. Reward for everyone present: 50 Gems + 15 min of ×2 server luck. Every player gets the same reward, so there is nothing to steal.
