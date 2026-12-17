# 04 · Economy and Progression

Part of the [GDD master](00-master.md). Single source of numbers: `tools/economy.json`. Latest results: `docs/research/sim-v3-results.txt`.

## Upgrade cards (one vertical list; Buy and Buy Max; cheapest affordable card on top)

| Card | Effect per level | Cost of level L (stored at 3 significant digits) |
|---|---|---|
| Blade | damage ×1.148; every 5th level +1 cut width (max 6) | `90 × 1.226^L` |
| Lungs | +4 s Spore | `200 × 1.276^L` |
| Swing Speed | +5% swings/s (max 20 levels) | `500 × 1.35^L` |

Buy Max uses the closed-form sum from Kongregate's "Math of Idle Games": `cost = b·r^k·(r^n − 1)/(r − 1)`, so buying 50 levels is one calculation and one server request.

## Currencies

| Currency | Earned from | Spent on |
|---|---|---|
| Coins (K…Qa) | cutting, banking, Dojo, regrown columns ×2 | upgrade cards, Rebirth |
| Gems | 4/min of active play, 150 per first boss kill (25 after a Rebirth), 300 daily, 50 at the first bank, aerial pods, Mega-Pods | summons (50) |
| Crystals (paid) | Robux packs, the starter pack | summons (50); same odds and pity as Gems |
| Trait Scrolls | bosses, Mega-Pods, packs | trait rolls |

## Rebirth

Unlocked after the zone 2 boss. Cost `1.9e11 × 7^n` coins. It resets coins, upgrades, zones and Blade Tiers. It keeps heroes, Gems and passes. Reward: +0.5× coins and damage per Rebirth (additive) and +5% luck.
Basis: Treasure Hunt Simulator (+0.5× per rebirth; cost ×1.9–2.0 at first) and PS99 (+75% pet strength per rebirth, capped at 9). Our cost step is steeper because V1 has fewer steps. A free ×3 Rebirth in sim v2 let the bot rebirth every 2 minutes; this design replaced it (LESSONS.md).

## Offline Dojo

Up to 6 heroes outside the squad earn coins: `Σ dojo factor × 0.0005 × ColumnCoins(best depth)` per second, capped at 8 h **[TUNE]**. The return popup on join ("Your Dojo earned 4.2B while you were away") is the only screen shown at join (§06).
Simulator check: offline income is a median 0.28× the previous day's active income (p90 0.57). Target 0.25. Grow a Garden and PS99's Daycare prove the pull of offline progress. The cap at 8 h, not Bee Swarm's 24 h, is meant to bring players back about 3 times a day (play days are a ranking signal) **[TARGET]**.

## Simulated pacing: 30 bots, 60 min of play per day, greedy buying, no purchases

| Milestone | p10 | median | p90 |
|---|---|---|---|
| First upgrade | | 23 s | |
| Hold 1K | 2.3 min | 2.9 min | 4.0 min |
| Hold 1M | 8.3 | 12.2 | 13.4 |
| Zone 1 boss | 8.4 | 14.2 | 18.1 |
| Hold 1B | 19.6 | 30.0 | 36.7 |
| Zone 2 boss | 61.5 | 97.4 | 136.5 |
| Rebirth 1 | 74.1 | 112.2 | 146.7 |
| Rebirth 3 | 162.1 | 216.1 | 281.8 |
| Hold 1T | 114.0 | 181.5 | 235.4 |
| Rebirth 5 | 290.7 | 369.7 | 443.4 |
| Hold 1Qa | 373.2 | 486.2 | 550.1 |

At 60 min a day (the ranking cap), Rebirth 5 lands on about day 6–7. **The first Saturday update (zone 3) must ship by day 7.**

### Pass effects measured in the simulator (median minutes to Rebirth 5)

| Setup | Rebirth 5 | Change |
|---|---|---|
| No passes | 369.7 | |
| 2× Coins | 246.5 | −33% |
| Lucky Summoner ×2 | 342.4 | −7% |
| 2× Coins + Lucky + VIP (luck ×2.4) | 205.4 | −44% |

Reading: 2× Coins is a real speed-up but gates nothing (a free player gets the same content about 2 days later). Lucky Summoner barely changes progress; its value is chasing Secret heroes, so the shop text sells it as "rarer heroes", not "faster".

## What the simulator does not model yet (known gaps)

Jumping and aerial pod Gems, Auto-Delve at 50%, Mega-Pod rewards, Shiny and traits, potions and server boosts, the friend bonus, and real player skill. Each one speeds progress, so real players will be faster than the table. That is the safe side for a game whose risk is running out of content. Recheck with telemetry from the soft launch (§10).
