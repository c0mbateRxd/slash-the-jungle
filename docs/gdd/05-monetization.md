# 05 · Monetization

Part of the [GDD master](00-master.md). How offers are shown is in [06](06-ux-hud-offers.md). Sources: `docs/research/economy-2026-12.md`, `complaints-offers-2026-12.md`, `anime-pixel-legends-2026-12.md`.

## Principles (from what earned and what players complained about)

1. Sell **speed, luck, convenience, and flex**, never access. Every pass gates nothing; the simulator shows the effect sizes in [04](04-economy-progression.md).
2. **Nothing bought can be traded.** APL's "pay to win" backlash came from VIP passes being traded for Secret units. We have no trading in V1.
3. **The cheap first purchase matters most.** Roblox's own docs recommend a starter pack shown in the first minutes. Platform daily payer rate: ~1.3% of DAU.
4. **Repeatable products for the top 15%**, who make ~50% of revenue (Roblox analytics docs).
5. **Prices** follow the market: modal pass 99, median 199, VIP median 299; 2 in 3 prices end in 9.

## Game passes (V1: 6)

| Pass | R$ | Effect | Comparable |
|---|---|---|---|
| VIP | 299 | luck ×1.2, +25% playtime Gems (5/min instead of 4, as in the simulator), 150 Gems a day (150 a day is 1,050 Gems a week, about 3.5 Crystal packs of 79 R$, before the luck), a gold "VIP" tag before the name in chat (`TextChatService` `OnIncomingMessage`) | AV VIP 299; APL VIP 199 (+25% gems, 500/day) |
| 2× Coins | 399 | coins ×2 (sim v10: Rebirth 5 36% sooner) | APL 2× Drops 399 |
| Lucky Summoner | 449 | luck ×2 (sim v10: progress −12%; sold as "rarer heroes") | AV Shiny Hunter 1,299 |
| +1 Squad Slot | 299 | a 4th hero follows you (sim v10: Rebirth 5 5% sooner; it sells the collection, not speed) | APL fields 4 heroes |
| Deep Lungs | 199 | +50% Spore (sim v10: Rebirth 5 35% sooner, as strong as 2× Coins at half the price; the cheap entry pass on purpose) | APL Bigger Bag 149 |
| Skip Summon Animation | 99 | every summon instant, every rarity, and ×10 shows one results grid. Free players can already skip Rare and Epic reveals in Settings (06); Mythic and Secret reveals always play for them | APL 99 |

All six: 1,744 R$ (APL's seven: 1,243; PS99's ten: 9,050).

## Developer products (V1: 12)

| Product | R$ | Notes |
|---|---|---|
| Starter Pack (once; offered after the zone 1 boss; real 24 h expiry, and in the Shop for those 24 h; `StarterPack.shownUtc` is set when the card first shows, and a receipt that completes after expiry is still granted) | 49 | Kaida Emberfang (a fixed Legendary that is not the day-7 login hero, so the pack contains nothing random) + 500 Crystals (restricted players get the hero only; the card says so before purchase). Sol's RNG starter: 49 |
| Crystals 300 / 900 / 2,000 / 4,500 / 10,000 | 79 / 199 / 399 / 799 / 1,599 | bigger packs give more per Robux (price anchoring); APL: 300 = 79, 900 = 199 |
| Luck Potion +50% / +100% (15 min, additive) | 99 / 199 | AV potions 99 / 199. Each potion has its own timer; buying the same one again adds 15 min (at most 60 min remaining); both can run together. Shown greyed out when luck is already at the cap, or when that potion has more than 45 min left (another 15 min would pass the 60 min limit), so nobody wastes Robux |
| +100% Server Luck (15 min, buyer named in the server; adds 1.0 to the additive luck bucket, see 03; greyed out like the potions when more than 45 min of server luck is left) | 199 | the PSX server boost pattern; helps everyone, which adds social proof |
| Keep Loot | 29 | only on the out-of-Spore screen when the bag is not empty; a free rewarded-video option is a later update (needs 2,000 monthly visitors) |
| Trait Scrolls 10 / 50 | 99 / 399 | the AV reroll model |

Restricted markets (`ArePaidRandomItemsRestricted`): Crystal packs, Trait Scroll packs, Lucky Summoner, Luck potions and Server Luck are hidden. The Starter Pack grants only its hero, and VIP gives +25% coins instead of its luck and Gem perks (the card says so before purchase). For everyone else each luck product's card shows the top odds with and without the boost.

## Season pass (Saturday update 3, not V1)

Grow a Garden's season pass: 749 R$, 50 tiers, 49 R$ per tier skip, and a free track nearly as good as premium. We copy the structure for 4-week seasons: 499 R$ **[TUNE]**, 30 tiers, with the free track giving Gems and premium giving a season-exclusive hero skin. It builds "spend days" and "play days" (both ranking signals).

## Revenue model (round-2 fix: daily figures only)

`Net per DAU per day = daily payer rate × daily spend per payer × 0.7 (creator share) × 0.0038 (DevEx $/R$) ÷ 0.0125 ($ paid per R$, ASSUMED)`

| Scenario | Daily payer rate | Spend per daily payer | Gross / DAU / day | Net / DAU / day |
|---|---|---|---|---|
| Low (GameAnalytics 2025 median payer) | 1.3% | $0.72 | $0.0094 | $0.0020 |
| Mid (GameAnalytics 2025 p75 payer) | 1.3% | $3.00 | $0.039 | $0.0083 |
| High (Roblox platform average per daily payer, Q3 2026) | 1.3% | $9.98 | $0.130 | $0.0276 |

| DAU | Net per 30 days (low / mid / high) |
|---|---|
| 5,000 | $300 / $1,245 / $4,140 |
| 50,000 | $3,000 / $12,450 / $41,400 |
| 500,000 | $30,000 / $124,500 / $414,000 |

- **The one assumption:** $0.0125 paid per Robux (Roblox's base packs). Flagged until verified.
- Not included: Creator Rewards (5 R$ a day per active spender who plays 10+ min; 35% of a referred player's first $100), and the DevEx rate of $0.0054 for eligible US 18+ spend.
- Benchmark to beat in the soft launch: payer conversion. One developer reports 0.12% against ~1% seen elsewhere ([complaints research](../research/complaints-offers-2026-12.md)).
