# Web econ research, 2026-12-18

## Idle-game math

The genre's basic pair of formulas: `cost_next = cost_base × (rate_growth)^owned` and `production_total = (production_base × owned) × multipliers` [1]. AdVenture Capitalist's Lemonade Stand uses base cost 3.738 (the first one is free), rate 1.07, production 1.67/sec, with a stacking ×2 at 25 and 50 owned [1]. Cookie Clicker prices each building with `Price = Base cost × 1.15^(M-F)`, roughly doubling every 5 buildings [2]. Bulk buying in closed form: `cost = b * r^k(r^n-1)/(r-1)`, and `max = floor(log_r(c(r-1)/(b(r^k))+1))` [1].

Clicker Heroes monster HP for levels 1-140: `⌈10×(Level-1+1.55^(Level-1))×[isBoss×10]⌉`; for levels 141-500: `⌈10×(139+1.55^139×1.145^(Level-140))×[isBoss×10]⌉` [3]. Hero levels cost 7% more each and give ×4 damage every 25 levels from level 200 [4]. Damage stacks as `attack = base × level × M_milestone × M_upgrades × M_global × ...`, and a critical hit lands as `crit = click × (1 + Bhaal%/100) × m_crit` [5]. Pet Simulator 99 scales Huge pets off your best pet: `X × (1 + Y + Z)`, where Z is +0.3 Golden, +0.9 Rainbow and +1 Shiny [6].

Prestige formulas from Pecorella's Part III [7]: AdVenture Capitalist `p = 150·√(c_L/10^15)`; Cookie Clicker `p = ∛(c_L/10^12)`; Realm Grinder `p = (√(1+8·c_M/10^12) − 1)/2`; Egg, Inc. `Δp = (c_R/10^6)^0.14`. Doubling your prestige currency takes about 4× the previous earnings with the square-root formulas and about 8× with Cookie Clicker's cube root [7]. For a first prestige, the AdVenture Capitalist wiki targets 50-150 angels, "achieved in a day or two with reasonably efficient play" [8]. First-reset timing for Cookie Clicker and Clicker Heroes: UNVERIFIED. Zone or breakable HP scaling in Pet Simulator 99 and Anime Vanguards: UNVERIFIED, no published formula found.

## Roblox monetization benchmarks

Roblox's average bookings per DAU: $12.34, $12.86, $12.68 and $15.38 through 2025 Q1 to Q4, then $13.12, $12.66 and $12.29 for 2026 Q1 to Q3 [9][10]. Q2 2026 by region: US & Canada $38.63, Europe $13.35, APAC $4.90, rest of world $4.88 [10].

The Q3 2026 filing reports 138 million DAUs, about 1.8 million daily unique paying users (roughly 1.3% a day) and $9.98 of bookings per daily payer [11]. The 2025 10-K reports 1.8 million payers among 127 million average DAUs, about 1.4% [12]. Newzoo puts DAU conversion at 1.25% with $0.14 of daily bookings per user [13].

GameAnalytics ARPPU [14][15]: 2025 daily payer percentiles run $0.72 at the median, $3.00 at the 75th, $9.91 at the 90th and $20.65 at the 95th. Their 2026 report (538 games above 1M MAU, Aug 2025 to Jul 2026) puts the median payer at $0.81 for the period; per-game revenue per payer runs $0.70 at the median, $1.25 at the 75th and $4.80 at the 95th, and 3.80% of tracked players paid anything.

Pass and product prices [16]: across 21,300 passes the modal price is 99 Robux, the median 199, VIP passes a median 299, and two of three prices end in 9. Pet Simulator 99 sells ten passes from Auto Farm at 175 to Huge Hunter at 3,250 (all ten cost 9,050), with VIP at 400. Starter packs: Sol's RNG 49, Anime Last Stand 499. Grow a Garden's Season Pass Premium is 749. Anime Vanguards lists VIP 299, Extra Unit Storage 149, Display All Units 599, Cosmetic Recolor 799 and Shiny Hunter 1,299 [17]. Grow a Garden itself has no pass on sale (Roblox API check, 2026-11-14); its Robux shop sells a 79-Robux seed restock and seeds from 7 to 79 Robux [18].

## Payouts and revenue share

Selling your own pass or developer product, you keep 70% of the Robux spent and Roblox takes a 30% marketplace fee. Selling someone else's pass in your game pays you a 10% affiliate fee while the original creator gets 60% [19].

Engagement-based payouts (Premium payouts) were deprecated on 2025-07-24 [21]. Creator Rewards replaced them: 5 Robux a day when an Active Spender (at least $9.99 spent in 60 days) plays 10+ minutes in one of the first three experiences they launch that day, plus 35% of a referred new or returning player's first $100 of purchases in 60 days, which needs 100+ average DAU and an ID-verified account; rewards are held for 60 days [20][22].

## Analytics benchmarks

Creator Analytics publishes payer conversion, ARPPU and ARPDAU as 50th to 90th percentile ranges against similar games (its worked example shows a D1 retention range of 12.11% to 18.73%) [23]. Numeric conversion and ARPPU benchmark values: UNVERIFIED, the docs do not publish them. The analytics docs also state that the top 15% of active payers account for roughly 50% of revenue [24].

## Sources

[1] https://www.kongregate.com/pages/the-math-of-idle-games-part-i
[2] https://cookieclicker.fandom.com/wiki/Buildings
[3] https://clickerheroes.fandom.com/wiki/Formulas
[4] https://teemo.dev/game-design/clicker-heroes/systems
[5] https://teemo.dev/game-design/clicker-heroes/systems/damage-and-skills
[6] https://petsimulatorwiki.com/wiki/huge-pets-pet-simulator-99
[7] https://www.kongregate.com/en/pages/the-math-of-idle-games-part-iii
[8] https://adventure-capitalist.fandom.com/wiki/Angel/Hard_Reset
[9] https://s27.q4cdn.com/984876518/files/content_files/Q3_26-Supplemental-Materials.pdf
[10] https://s27.q4cdn.com/984876518/files/doc_financials/2026/q2/Roblox-Q2-2026-Investor-Relations-Data-Sheet.pdf
[11] https://www.sec.gov/Archives/edgar/data/1315098/000162828026068253/rblx-20260930.htm
[12] https://www.sec.gov/Archives/edgar/data/1315098/000131509826000024/rblx-20251231.htm
[13] https://newzoo.com/articles/roblox-strategic-growth-platform
[14] https://www.gameanalytics.com/reports/2025-roblox-report
[15] https://www.gameanalytics.com/reports/2026-roblox-report
[16] https://bloxfa.st/guides/roblox-gamepass-prices
[17] https://bloxed.gg/games/anime-vanguards/passes
[18] https://earnaldo.com/blog/grow-a-garden-free-robux-guide
[19] https://create.roblox.com/docs/monetize-experiences
[20] https://create.roblox.com/docs/creator-rewards
[21] https://create.roblox.com/docs/production/monetization/engagement-based-payouts
[22] https://devforum.roblox.com/t/introducing-creator-rewards-earn-more-by-growing-the-community/3777628
[23] https://create.roblox.com/docs/production/analytics/analytics-dashboard
[24] https://create.roblox.com/docs/production/analytics/get-started
