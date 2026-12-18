# 04 · Economy and Progression

Part of the [GDD master](00-master.md). Single source of numbers: `tools/economy.json`. Latest results: `docs/research/sim-v10-results.txt` and, for the pass rows marked sim v11, `docs/research/sim-v11-results.txt`.

## Upgrade cards (one vertical list; Buy and Buy Max; cheapest affordable card on top (ties: Blade, Lungs, Speed))

| Card | Effect per level | Cost of the next level when L levels are owned (L starts at 0, so the first Blade level costs 90; stored at 3 significant digits) |
|---|---|---|
| Blade | damage ×1.148; every 5th level +1 cut width (max 6) | `90 × 1.226^L` |
| Lungs | +4 s Spore | `200 × 1.276^L` |
| Swing Speed | +5% swings/s (max 20 levels) | `500 × 1.35^L` |

Buy Max adds the `round3` price of each next level until the next one is unaffordable (at most 100 levels per press), so the total is exactly the sum of single buys, in one server request. (The closed-form sum from Kongregate's "Math of Idle Games" was dropped in round 6: it skips the rounding and would charge a different total.) A maxed card (Swing Speed 20) stays at the bottom showing MAX.

## Currencies

| Currency | Earned from | Spent on |
|---|---|---|
| Coins (K…Qa) | cutting, banking, Dojo, regrown columns (50% coins for 25% HP) | upgrade cards, Rebirth |
| Gems | 4/min of active play (paid per 60 s of active time, `playtime_gems_tick_s`), 150 per first-ever kill of a zone's boss (zone > `MaxZoneEverCleared`; 25 for later kills, as in the simulator), 300 daily, 50 at the first bank, aerial pods, Mega-Pods, duplicate overflow (10–500), VIP +25% and 150/day | summons (50), daily shop (08) |
| Free summons | the scripted FTUE Epic at 45 s is Ryo Thunderstep (`ftue_epic_id`), granted by the server at 45 s of play in the player's first session (the 45 s count restarts each session until granted) (once per account, `FtueEpicGranted`, whatever the FTUE step; a player who leaves earlier gets it at 45 s of the next session) and placed straight into the squad's lead slot (the others move down one slot and the squad is trimmed to its limit) with a small top-bar toast; its full reveal plays at the first bank (or, if the player banked before 45 s, at the next hub return or join; `FtueEpicRevealed` records that it played), so nothing interrupts the delve. 1 free summon every 4 h; the first is ready at once (`LastFreeSummonUtc` = 0) for FTUE step 8 (the first real summon). The simulator assumes 2 claimed a day | |
| Login streak | days 1–6: 300 Gems each; day 7: 300 Gems plus Hayate Tidecutter the first week (a duplicate adds a star like any grant), or 1,000 Gems in total on day 7 from week 2 on; days are UTC calendar days; a missed day restarts at day 1 (day index = floor(UTC seconds / 86400); the streak goes up only when today's index is the last claim's index + 1), and after day 7 the next day is day 1 again (day 7 pays Hayate once per account, `LoginDay7HeroClaimed`, then 1,000 Gems; the simulator pays 300 Gems every day, so it underpays later day 7s, which is conservative). VIP's 150 Gems are added to the same daily claim (a VIP bought after today's claim starts paying the next day) | |
| Codes | Gems from codes listed in `LiveOps/Schedule` (player-count codes, 08); one use per account | |
| Crystals (paid) | Robux packs, the starter pack | summons (50); same odds and pity as Gems |
| Trait Scrolls | 5 per first-time boss kill, Mega-Pods, packs | trait rolls |

## Rebirth

Unlocked after the zone 2 boss. Cost `round3(1.9e11 × 7^n)` coins, where n = Rebirths already done (the first costs 190B). It works only in the hub (`serverX` ≤ 0, not in the Mega-Pod lane). It is opened by the Rebirth button at the bottom of the Upgrades panel, shown once the zone 2 boss is cleared, with the cost on it. It resets coins, upgrades, zones, Blade Tiers and `PendingKeepLootBag` (`LastKeepLootBag` survives Rebirth, so a Keep Loot receipt that lands after a Rebirth still pays the bag the player bought). It keeps heroes, Gems and passes. Best depth (the deepest whole metre reached this life, `floor(serverX)`, updated live, even on a run that fails) also resets, which lowers Dojo income until the player pushes deep again; the Rebirth confirm screen says so in one line. Reward: +0.5× coins and damage per Rebirth (additive) and +5% luck. Each Rebirth also unlocks one cosmetic (`rebirth_cosmetics` in economy.json; `Fx` draws glow and trail, `LaneView` the vine skin, `Hud` the title, and the banner is a hub `BillboardGui` at x = −8 m drawn only on the player's own screen), which changes no number: Rebirth 1 a Blade glow colour, 2 a hub banner with the player's name, 3 a cutting trail, 4 a `[R4]`-style chat tag (`#C8C8D8`, after `[VIP]` `#FFC83D` when both apply; `Hud` owns `TextChatService.OnIncomingMessage`), colours for glow, trail and vine skin taken from the rarity palette in 06 (Rare to Secret), 5 a vine-skin set; later ones cycle trail colours.
Basis: Treasure Hunt Simulator (+0.5× per rebirth; cost ×1.9–2.0 at first) and PS99 (+75% pet strength per rebirth, capped at 9). Our cost step is steeper because V1 has fewer steps. A free ×3 Rebirth in sim v2 let the bot rebirth every 2 minutes; this design replaced it (LESSONS.md).

## Offline Dojo

Dojo income is credited automatically on join (only if `LastOnline` > 0, so a new profile gets none); the server then sets `LastOnline` to now, refreshes it every 60 s (Coins and `LastOnline` are in the same profile, so a crash rolls both back together and cannot pay the same hours twice), so a crash cannot pay the same offline hours twice. The 6 strongest heroes outside the squad (highest HeroBonus first) fill the Dojo automatically and earn coins: `Σ dojo factor × 0.0015 × ColumnCoins(best depth this life)` per second, capped at 8 h **[TUNE]**. The dojo factor is the base rarity factor only (1/3/10/40/200); stars, Shiny and traits do not change it. The rate rose from 0.0005 to 0.003 in sim v4 and fell to 0.0015 in sim v10 (11 heroes fill the Dojo slots better): merging duplicates left only the 5 non-squad launch heroes in the Dojo. The return popup on join ("Your Dojo earned 4.2B while you were away") is the only screen shown at join ([06](06-ux-hud-offers.md)).
Simulator check (v10): offline income is a median 0.24× the previous day's active income (p90 0.50). Target 0.25. The Dojo never pays more than half of the coins the last session banked (`dojo_cap_last_session` 0.5 × `LastSessionBanked`, the coins of the last session that banked anything, so a 30-second check-in does not zero the next payout; payouts draw down `DojoCapLeft`, so 3 joins a day share one session's cap instead of tripling it; a pooled cap was tried in round 19 and let 10-min players reach 1.19× at p90): without it a 20-min-a-day player got 0.72× and a 10-min player 1.46× (sim v10 runs at 20 and 10 min a day). Grow a Garden and PS99's Daycare prove the pull of offline progress. The cap at 8 h, not Bee Swarm's 24 h, is meant to bring players back about 3 times a day (play days are a ranking signal) **[TARGET]**.

## Simulated pacing: 30 bots, 60 min of play per day, greedy buying, no purchases

| Milestone | p10 | median | p90 |
|---|---|---|---|
| First upgrade | | 24 s | |
| Hold 1K | 3.0 min | 3.5 min | 4.0 min |
| Hold 1M | 12.1 | 12.3 | 13.4 |
| Zone 1 boss | 13.3 | 17.0 | 18.8 |
| Hold 1B | 24.9 | 32.7 | 39.0 |
| Zone 2 boss | 82.3 | 105.5 | 121.4 |
| Rebirth 1 | 95.5 | 119.7 | 134.1 |
| Rebirth 2 | 141.9 | 170.8 | 188.0 |
| Hold 1T | 138.7 | 166.4 | 186.4 |
| Rebirth 3 | 182.2 | 213.1 | 242.9 |
| Rebirth 5 | 322.4 | 366.0 | 401.8 |
| Hold 1Qa | 422.9 | 459.8 | 504.6 |

Sim v8 models session 1 as designed: no login Gems and only the FTUE free summon (v7 gave 300 Gems and 2 summons at second 0, which made every milestone 10–30% too early).

At 60 min a day (the ranking cap), Rebirth 5 lands on about day 6–7. **The first Saturday update (zone 3 rows and 2 hero rows, data only) ships on the first Saturday after soft launch, gate or no gate, no later than day 7; M5 code waits for the gate.**

### Pass effects measured in the simulator (median minutes to Rebirth 5)

| Setup | Rebirth 5 | Change |
|---|---|---|
| No passes | 366.0 | |
| 2× Amber | 234.1 | −36% |
| Lucky Summoner ×2 | 323.6 | −12% |
| Deep Lungs (Spore ×1.5) | 236.5 | −35% |
| VIP (luck ×1.5, playtime Gems +25%, 150/day; sim v11) | 316.0 | −14% |
| +1 Squad Slot | 348.9 | −5% |
| 2× Amber + Lucky + VIP (sim v11) | 191.3 | −48% |

Reading: 2× Amber is a real speed-up but gates nothing (a free player gets the same content about 2 days later). Lucky Summoner barely changes progress; its value is chasing Secret heroes, so the shop text sells it as "rarer heroes", not "faster".

## What the simulator does not model yet (known gaps)

The bot never loses a bag: it always turns back with a 1.2× Spore margin, so every time above is perfect-play. Real players lose bags, so the soft-launch read compares these times with the share of `delve_end` reason `out_of_spore`.

Jumping, Slam and aerial pod Gems, Auto-Delve at 50%, Mega-Pod rewards, potions and server boosts, the friend bonus, and real player skill. (Since v4–v5 the simulator models trait pity, VIP luck, hero identity, Awakening stars, duplicate overflow, Shiny, traits, the 45 s Epic, free summons, the day-7 Legendary and VIP Gems.) Each one speeds progress, so real players will be faster than the table. That is the safe side for a game whose risk is running out of content. Recheck with telemetry from the soft launch ([10](10-launch-analytics.md)).
