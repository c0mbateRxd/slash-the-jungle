# Rootbound Heroes: 2.5D Anime-Hero Delve Incremental for Roblox

* **Author:** c0mbateRxd
* **Date:** 2026-12-18
* **Status:** Round 2 draft, for Goldfish review round 2. Round 1 (7 lenses, all picked Concept A) is in git history (commit "Brief: round 1 Goldfish findings"); its decisions are kept in §9.
* **Evidence files:** `docs/research/market-2026-12.md`, `luau-tech-2026-12.md`, `anime-ip-2026-12.md`, `economy-2026-12.md`, `luck-numbers-2026-12.md`, `anime-pixel-legends-2026-12.md`, `launch-2026-12.md`. Simulator: `tools/econ_sim.py` (all pacing numbers in §5 come from 20 simulated players).
* **Rule for this document:** every number is either sourced to an evidence file, produced by the simulator, or labelled **[TARGET]** (our goal) or **[TUNE]** (a starting value to change after playtests).

## Overview

Rootbound Heroes is a phone-first Roblox game shown from the side. You control your own avatar in a lane of living, regrowing jungle, cutting deeper for bigger payouts while a Spore meter runs down. A squad of up to 3 anime-style heroes follows you and fights with you. Coins (K → M → B → T → Qa) buy upgrades. Gems summon heroes at odds as rare as 1 in 10,000, and hero variants as rare as 1 in a billion. Rebirth resets the run for a permanent multiplier. Heroes that are not in the squad train in a Dojo and earn coins while you are offline. Every 15 minutes the server escorts a giant Mega-Pod together.

## 1. What the new research changed

| Question | Evidence | Decision |
|---|---|---|
| Is a 2D side-view anime-hero game what is winning now? | **Anime Pixel Legends** (created 5 Nov 2026): 2D side view, 4 heroes on the left and enemies on the right, Auto and 2× speed, peak **1,535,041 concurrent on 11 Dec 2026**, 213M visits by 17 Dec. | Yes. Our side view is the most-played format of the moment. We differ by letting the player **control** the lead character: APL's top complaint is "AFK slop". |
| Do renamed copies of anime characters get taken down? | Anime Adventures and Anime Fighting Simulator X went private in Dec 2023 (MHA assets, Gamefam). Anime Rangers X disappeared Apr 2025 (DMCA claimed by one dev, denied by the co-owner). Roblox acts only on a rights-holder notice and terminates repeat infringers. Anime Vanguards reportedly made $12M+ in 2025 and renamed "Luffo" to "Elastic Pirate" in Dec 2025. Originals that lasted: World // Zero (455M visits), Deepwoken (400M+), Blade Ball (6.6B). | **Archetype heroes** (§3). Familiar anime tropes and attack styles, with original names, faces, outfits and lore. Never a renamed character, never a named signature technique. This is the closest form the author's request can take within the limits this project will build. |
| Loot box rules | Roblox, 26 May 2026: show every outcome's odds before purchase, summing to 100%; no outcome may be "nothing"; pity and luck effects must be disclosed numerically and update the displayed odds live; check `PolicyService.ArePaidRandomItemsRestricted`. Restricted markets named: AU, BE, NL, UK, BR. UK under-18s are blocked (Aug 2024), and all Australian users (Sep 2024). | Two gem currencies: **Gems** (earned only) and **Crystals** (bought). Restricted players cannot buy Crystals, but can still summon with Gems. The summon screen shows live odds with luck and pity applied. |
| How do Roblox players pay? | Platform: ~1.3% of DAU pay on a given day (Q3 2026: 1.8M payers / 138M DAU). GameAnalytics 2026 (538 games, 1M+ MAU): revenue per payer $0.70 median, $1.25 p75, $4.80 p95; 3.8% of players paid anything. The top 15% of payers make ~50% of revenue (Roblox docs). | We need both: a cheap first purchase (starter pack 49 R$, as Sol's RNG does) to turn players into payers, and repeatable products for the top 15%. |
| Price points | Of 21,300 passes: modal price 99, median 199, VIP median 299; 2 of 3 prices end in 9. APL passes: 2× Drops 399, VIP 199, 2× Speed 149, Bigger Bag 149, Skip Summon Animation 99. AV: VIP 299, Shiny Hunter 1,299. PS99: 10 passes from 175 to 3,250. | Prices in §6 are taken from these ranges. |
| What does Roblox's recommendation system reward (15 Jun 2026 change)? | It ranks on play-through rate, **first-play bounce rate** (bands under 60 s and 61–180 s), **play days per user**, and **playtime per user capped at 60 min a day**, each for D1, D2–7 and D8–28. Next tier: co-play days, spend days, Robux per user. Ads do not affect ranking. | §4 and §7 design against these signals directly. More than 60 min a day of AFK time does not help ranking. Returning on more days and playing with friends does. |
| How did 2025–26 hits break out? | Grow a Garden: Saturday updates, Discord stage of 10k–20k, TikTok/Shorts clips. Steal a Brainrot: weekly updates + weekend Admin Abuse. Chop a Tree and Grow an Egg: Christmas update on 30 Nov, then 1,159 → 114,053 peak by 12 Dec. APL: 100,000 R$ TikTok/YouTube creator contest, codes released at player-count milestones, near-daily patches (10 updates in 30 days). | §8 launch plan. |
| Why do new sims die in months 1–2? | Same icon, UI and loop as hundreds of others. Ads with no retention (20k–25k R$ spent → 10 CCU). An unbalanced economy that can't be fixed once saved (D1 10%). D7 at 0%. The median 2026 breakout kept 26% of its players after 30 days. | Simulator first (§5); economy values live in config with a save-schema version; first-session goal of 10 minutes to the first boss. |

## 2. Core loop (unchanged from round 1 except heroes replace Sprouts)

1. **Delve (2–5 min):** walk right in your own lane; auto-swing cuts vines (columns of HP). The coin value of each column grows with depth. The Spore meter drains faster with depth.
2. **Retreat:** vines you cut regrow after 20 s **[TUNE]** with 25% HP and pay 2× coins. Recall takes a 2.5 s stand-still channel (cancelled if hit), or costs 25% of the unbanked bag.
3. **Bank:** automatic on reaching the hub (x ≤ 0), with a "+12.4M banked" popup.
4. **Spend:** upgrade cards (Buy / Buy Max), summon heroes, equip your squad.
5. **Boss:** the Heartroot sits at the end of each zone (100 m). The fight uses the same Spore meter.
6. **Rebirth:** after the zone 2 boss, pay the Rebirth cost to reset coins, upgrades and zones; heroes are kept.

Jumping has three uses: jump over ground thorn waves, hit aerial gem pods (only reachable in the air), and **press Jump again in the air to slam** (wide area damage; it is the boss's weak-point attack).

## 3. Hero layer (new)

**What heroes do.**
- Up to **3 heroes follow you** in the lane (a 4th slot is a pass, matching APL's 4-hero squad). Each auto-attacks the vines in front of it with its archetype effect, and adds its rarity bonus to your damage.
- The **Skill button fires your lead hero's Ultimate**, charged by cutting. That is still one combat button.
- Heroes **not in the squad train in the Dojo** (it replaces the round-1 Grove), earning coins per second by rarity; offline earnings are capped at 8 h **[TUNE]**.
- Duplicate heroes **Awaken** (+1 star, +25% bonus each, max 5 stars), which gives duplicates a use.

**Rarity and odds (base, per summon of 50 Gems).** Modelled on Anime Vanguards (Rare 75.5 / Epic 20 / Legendary 4 / Mythic 0.5 / top 0.005–0.0075%) and APL (Secret 0.002% normal, 0.1% on the paid row).

| Rarity | Base chance | 1 in | Damage bonus to squad | Dojo coins/s (× zone base) | Pity |
|---|---|---|---|---|---|
| Rare | 74.44% | 1.3 | +10% | 1× | |
| Epic | 20% | 5 | +30% | 3× | |
| Legendary | 5% | 20 | +80% | 10× | guaranteed by pull 50 (AV: 50) |
| Mythic | 0.55% | 182 | +200% | 40× | guaranteed by pull 400 (AV: 400) |
| Secret | 0.01% | 10,000 | +600% | 200× | none (matches AV and APL); server announcement |

**Variants and traits (the "1 in millions" layer).** Each summoned hero independently rolls:
- **Shiny**, 1 in 100: ×1.5 bonus and a sparkle trail. PS99 adds +0.3 to +1 for Golden/Rainbow/Shiny.
- **Trait**, rolled with Trait Scrolls (earned from bosses and Mega-Pods; packs can be bought): Swift 40%, Sharp 30%, Lucky 20%, Titan 9%, Ancient 0.9%, **Rootborn 0.1% (1 in 1,000, pity at 1,500 rerolls; Monarch in AV is 0.1% with pity 1,500)**.
- A **Shiny Secret with Rootborn** is 1 in 10,000 × 100 × 1,000 = **1 in 1,000,000,000**. Anything rarer than 1 in 1,000,000 posts a global message on every server: "[GLOBAL] Player found SHINY Rootking Eon, 1 IN 1,000,000,000!" (Sol's RNG does this above 1 in 99,999,998).

**Luck formula** (structure copied from Sol's RNG, published on its wiki):
`FinalLuck = (1 + BaseLuck) × PassLuck × ServerLuck × VIP`
with BaseLuck from Rebirths (+5% each) and potions (+50% / +100%), PassLuck ×2 (Lucky Summoner), ServerLuck ×2 (a server boost or the Mega-Pod reward), VIP ×1.2 (Sol's RNG uses ×1.2).
Luck multiplies the chances of Legendary and above; Rare absorbs the difference. The displayed odds update live (policy requirement). Cap: FinalLuck ≤ 20 **[TUNE]**, so Secret never exceeds 0.2%.

**Archetype roster at launch (12 heroes; original names, checked by search before shipping).**
| Rarity | Hero | Archetype (the trope players recognise) | Ultimate |
|---|---|---|---|
| Rare | Kenta Windstep | calm wandering swordsman | 3-hit wind slash |
| Rare | Mira Sparkfist | cheerful brawler | ground pound |
| Rare | Taro Leafguard | stubborn shield kid | taunts vines; +damage taken by targets |
| Rare | Yuki Frostbow | quiet ice archer | piercing ice arrow |
| Epic | Ryo Thunderstep | lightning-fast rival | dash through 10 m |
| Epic | Akane Emberfan | proud fire-fan noble | flame tornado |
| Epic | Shin Mirrorkin | prankster with clone swarm | 5 clones cut for 4 s |
| Legendary | Hayate Tidecutter | disciplined water swordsman | dragon-shaped water slash |
| Legendary | Kuro Hollowmask | masked lone rival | shadow lunge with lifesteal on Spore |
| Mythic | Sora Stillhour | sleepy genius | 5 s field where vines regrow 0× and take 2× damage |
| Mythic | Raiga Stormcrown | arrogant thunder prince | lightning chain across the screen |
| Secret | Rootking Eon | the forest's own god (our lore) | the whole lane is cut for one pass |

**How heroes look.** Two options for round 2 to judge: (a) **pixel-art sprites on billboards**, the APL look, needing about 12 sprite sheets; or (b) **chibi rigs built from Roblox Parts**, with Neon trails and particle auras. The author has no art pipeline; Blender is banned.

## 4. Discovery-signal design (Roblox ranking, June 2026)

| Signal | Mechanism |
|---|---|
| First-play bounce < 60 s | Spawn facing the vines, auto-swing on, first coins in 1 s, first upgrade in **18 s (sim median)**, first free summon (a guaranteed Epic) at 45 s. No text walls. |
| First-play bounce 61–180 s | The first Spore warning teaches the retreat at 1:30. The first bank popup and a second summon come before 3:00. |
| Playtime per user (capped 60 min/day) | The first boss at **10 min (sim median)**. A daily quest set of about 45 min **[TUNE]** ends with a chest. |
| Play days per user (D2–7, D8–28) | Dojo offline cap 8 h → about 3 returns a day. Login streak (day 7 = Legendary hero). Free summon every 4 h. Saturday updates. |
| Co-play days | Mega-Pod event every 15 min; **+10% coins per friend in the server, up to +30%**; invite reward (Epic hero). |
| Spend days | Daily shop with one rotating discounted offer; starter pack. |

## 5. Economy and math (all formulas → `src/shared/Config/Economy.luau`)

Display values are the simulated values × 10 (a cosmetic scale, so the first 1K comes inside the first minute). Costs are stored rounded to 3 significant digits, so the number shown is exactly the number charged; this fixes the GrassChopper "exact amount fails" bug. Numbers are Luau doubles (exact to 2^53 ≈ 9Qa, cap 1.79e308). Above 9Qa, cost comparisons stay exact because costs carry 3 significant digits. A BigNum module is needed only past ~1e300, which the V1 curve does not reach.

| Quantity | Formula | Basis |
|---|---|---|
| Vine column HP at depth d (m) | `6 × 1.105^d` | tuned by simulator; exponential HP as in Clicker Heroes (1.55^level, then 1.145) |
| Coins per column | `15 × 1.10^d × (1 + d/25)` | tuned; depth bonus = risk-reward |
| Blade damage, level L | `2 × 1.135^L`; cut width `1 + floor(L/5)`, max 6 | tuned; every 5th level visibly widens (fixes the zone-2 grind) |
| Blade cost | `round3(120 × 1.19^L)` | genre range 1.07–1.15 (AdCap, Cookie Clicker); steeper because damage is multiplicative |
| Spore capacity | `25 + 8 × Lungs` seconds; drain `1 + d/40` per second | tuned |
| Lungs cost | `round3(200 × 1.33^L)` | tuned |
| Swing speed | `2 × (1 + 0.05 × L)` swings/s, max L = 20; cost `round3(500 × 1.35^L)` | tuned |
| Hit damage | `Blade × (1 + Σ squad bonus) × Shiny/Trait × (1 + 0.5 × Rebirths) × Crit(5%: ×2)` | additive squad bonus as PS99 (`X × (1+Y+Z)`) |
| Boss HP | 80 columns at the boss depth; fight budget = remaining Spore | tuned |
| Rebirth cost | `2e11 × 8^n` coins (display scale), after the zone 2 boss | Treasure Hunt Simulator: cost ×1.9–2.3 per rebirth, +0.5× each; ours is steeper per step because there are fewer steps |
| Rebirth reward | +0.5× coins and damage per rebirth (additive), +5% luck; heroes kept | Treasure Hunt +0.5×; PS99 +75% per rebirth |
| Gems | 4/min of active play, 150 per first boss kill (25 after a Rebirth), 300 daily, quests | tuned to ~5 summons/hour |

**Simulated pacing (20 simulated players, greedy bot, no purchases):**
| Milestone | p10 | median | p90 |
|---|---|---|---|
| First upgrade | 18 s | 18 s | 18 s |
| Zone 1 boss | 6.7 min | 10.1 min | 12.2 min |
| Hold 1B (display) | ~22 min | ~31 min | ~41 min |
| Zone 2 boss = first Rebirth | 86 min | 145 min | 185 min |
| Rebirth 2 | 118 min | 195 min | 242 min |
| Hold 1T | 143 min | 249 min | 307 min |
| Rebirth 5 | 207 min | 338 min | 402 min |
| Hold 1Qa | 277 min | 443 min | 541 min |

The p10–p90 spread is hero luck: a lucky Mythic early cuts the time to the zone 2 boss by about 40%. That spread is the summon system doing its job. It also sets the size of the 2× Coins pass effect, which the simulator can test next.

**Known gaps in the simulator:** it does not model jumping, aerial pods, Dojo income, Mega-Pods or purchases. V1 content runs about 6–8 h to Rebirth 5. At 60 min a day (the ranking cap), that is about one week. The first Saturday update must land by day 7.

## 6. Monetization

**Passes (launch: 6).**
| Pass | R$ | Effect | Comparable |
|---|---|---|---|
| VIP | 299 | luck ×1.2, +25% Gems, 500 Gems a day, chat tag | AV VIP 299; APL VIP 199 (+25% gems, 500/day); Sol's VIP ×1.2 |
| 2× Coins | 399 | ×2 coins | APL 2× Drops 399 |
| Lucky Summoner | 449 | luck ×2 | PS99 Huge Hunter; AV Shiny Hunter 1,299 |
| +1 Squad Slot | 299 | 4th hero follows you | APL fields 4 heroes; AV Extra Unit Storage 149 |
| Deep Lungs | 199 | +50% Spore | APL Bigger Bag 149 |
| Skip Summon Animation | 99 | instant summons | APL 99 |

All six together cost 1,744 R$. APL's seven cost 1,243; PS99's ten cost 9,050.

**Developer products.**
| Product | R$ | Notes |
|---|---|---|
| Starter Pack (one time) | 49 | guaranteed Legendary hero + 500 Crystals; Sol's RNG starter is 49 |
| Crystals 300 / 900 / 2,000 / 4,500 / 10,000 | 79 / 199 / 399 / 799 / 1,599 | APL: 300 paid gems = 79 R$, 900 = 199 R$ |
| Luck Potion (+50% / +100%, 15 min) | 99 / 199 | AV luck potions 99 / 199 |
| Server Luck ×2, 15 min, buyer named | 199 | PSX server boosts |
| Keep Loot | 29 | free by rewarded video once the game has 2,000+ monthly visitors |
| Trait Scrolls 10 / 50 | 99 / 399 | the AV trait reroll model |

**Revenue model (with sources and the one assumption marked).**
- Gross spend per DAU per day = daily payer rate × daily spend per payer. With the platform's 1.3% and GameAnalytics' p75 per-game payer value of $1.25: **$0.016 per DAU per day**.
- The creator keeps 70% of Robux (Roblox docs). DevEx pays $0.0038 per earned Robux. **Assumption, not yet sourced:** players pay about $0.0125 per Robux (Roblox's base packs). Net to the creator ≈ gross × 0.7 × 0.0038 / 0.0125 = **gross × 0.213 ≈ $0.0034 per DAU per day**.

| DAU | Net per day | Net per 30 days |
|---|---|---|
| 5,000 | $17 | $510 |
| 50,000 | $170 | $5,100 |
| 500,000 | $1,700 | $51,000 |

- Upside levers: US/Canada bookings per DAU are 3× Europe and 8× APAC (Q2 2026). Managed Pricing showed a median 4% lift. Creator Rewards pay 5 R$ a day per Active Spender who plays 10+ minutes.

## 7. Server events and live ops

| Event | Frequency | Source pattern |
|---|---|---|
| Mega-Pod escort (shared lane, group reward: summon tokens + 15 min ×2 server luck) | every 15 min | round 1; GAG weather timers |
| Blood Bloom weather (×3 Shiny chance for 5 min) | every hour | GAG weather mutations (Gold 1% ×20, Rainbow 0.1% ×50) |
| Admin Abuse hour (the developer spawns Secret-odds boosts) | Saturdays, 30 min before the update | Steal a Brainrot, GAG |
| Codes at player-count milestones | 1K, 10K, 50K, 100K concurrent | APL |
| Weekly update | Saturday 20:00 UTC; daily hotfixes in the first 4 weeks | GAG, SAB, APL |

## 8. Launch plan

1. Soft launch with **ads at $0.011 per play** (Roblox Nov 2025 benchmark for retention campaigns): $110 buys about 10,000 plays. Read D1, bounce under 60 s, and the `ftue_step` funnel. Since ads do not affect ranking, this is measurement, not growth.
2. Thumbnail personalization: 4 thumbnails, a Secret pull on 2 of them. Roblox scores each on qualified play-through.
3. When D1 ≥ 12% **[TARGET]**: open a creator contest of 10,000 R$ **[TUNE]** (APL ran 100,000 R$), a Discord, and a Christmas/seasonal update (the Chop a Tree pattern).
4. When D1 < 12%: fix the first 3 minutes before spending more.

## 9. Round 1 decisions kept

One lane per player and a shared hub; per-player vine HP on the server and visual pools on the client; `StreamingEnabled = false`; cut requests batched at most 5 a second; slam = Jump in the air; ProfileStore with a 50-ID purchase cache and a 10 s save wait; `DataSchema` with `SchemaVersion`; telemetry from M1; ZoneConfig plus 6 event options; no trading in M1–M5; no PvP; the LOD budgeter above 16.6 ms frame time or more than 6 nearby players; 12-player servers.

## 10. Open questions for round 2

1. Hero visuals: pixel sprites (APL) or Part-built chibi rigs?
2. Is 12 heroes at launch enough? APL has 90+. The Saturday plan adds 2–3 heroes a week.
3. Should Auto-Delve (the bot plays the run for you) be free after the zone 1 boss, as APL's Auto is? It raises AFK time, which the 60-min ranking cap ignores, but it keeps players online for Mega-Pods.
4. Selene in worker checks (still undecided by the author).
5. Is "Rootbound Heroes" the title? Thumbnail tests decide.

## Goals vs. Non-Goals

* **In scope (V1):** zones 1–2 with the Heartroot boss, the 12-hero roster with summons, pity, Shiny and traits, Dojo offline earnings, Rebirth, the Mega-Pod event, Blood Bloom weather, 6 passes and 10 products with paid-random-items compliance, telemetry, and the discovery-signal features in §4.
* **Out of scope (V1):** renamed copies of real anime characters or named techniques; PvP or stealing; trading; an auction house (APL has one; it needs trading); shared delve lanes; Blender assets; frameworks.

## Alternatives Weighed

- **Renamed anime characters (the Anime Vanguards / APL / Jujutsu Shenanigans approach):** rejected. Copying specific characters is a line this project will not cross, and the documented takedowns (Anime Adventures, AFS X, Anime Rangers X) put a solo developer's whole income at risk. Archetype heroes keep the trope appeal.
- **Sprouts as the collection (round 1):** replaced by heroes. Anime collections lead the 2026 charts (APL 1.5M concurrent), and one collection system means one set of menus.
- **Pure AFK auto-battler like APL:** rejected as the main mode. "AFK slop" is APL's top complaint, and ranking caps playtime at 60 min a day. Auto-Delve is an open question (§10.3).
- **Multiplicative Rebirth (×2–×3 each):** rejected by the simulator: with no cost, it let the bot rebirth every 2 minutes. Additive +0.5 with a cost ×8 each gives Rebirths 1–5 over about 2.4–5.6 h.
- Round 1 rejections stand: Concepts B and C, the free Recall, the thumbstick slam, the old PlayerModule input, Rokit and StyLua.

## Key Decisions & Staging for Next Steps

1. Run Goldfish round 2 on this document plus `tools/econ_sim.py`.
2. Resolve §10, then write the final GDD (`docs/designs/rootbound-heroes-gdd.md`) and update `conductor/*`, `CLAUDE.md`, the tracks, and `design_draft.md`.
