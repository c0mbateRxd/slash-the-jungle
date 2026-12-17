# Roblox RNG, big numbers, and rebirth (research, 2026-12-18)

## RNG and luck games

Sol's RNG sorts auras by odds: Basic 1 in 1 to 999, Epic 1,000 to 9,999, Unique 10,000 to 99,998, Legendary 99,999 to 999,998, Mythic 999,999 to 9,999,999, Exalted 10M to 99,999,998, Glorious 99,999,999 to 999,999,998, Transcendent 999,999,999 to 7.5B, Dimensional 7.5B to 12.5B. Rarest permanent aura: Tree House, 1 in 3.8B (https://rbxscoop.com/sols-rng/auras).

Any roll rarer than 1 in 99,999,998 is a "global": chat shows "[GLOBAL]: [username] HAS FOUND [aura], CHANCE OF 1 IN 1,999,999,999!" to every player (https://sol-rng.fandom.com/wiki/Opening_Animations; threshold from https://sol-rng.fandom.com/f/p/4400000000000081868).

Luck stacking in Sol's RNG: Final Luck = (((1 + Basic Luck) x Bonus Roll Multiplier) + Special Luck) x VIP Multiplier. Gear fills Basic Luck, potions and biome buffs add into Special Luck (Regular, Lucky, Divine potions stack additively with each other), every 10th roll is a 2x bonus (6x with the Gravitational Gauntlet), and VIP applies x1.2, or x1.3 when VIP and VIP+ are both owned. A few auras (Memory, Oblivion, Neferkhaf) have fixed odds luck cannot change (https://sols-rng.wiki/guides/luck-formula; https://solrng.wiki/en/potions/luck-potion; https://rbxscoop.com/sols-rng/auras).

Pet Simulator 99's huge-chance gamepass increases huge chance by 6250% (https://pet-simulator.fandom.com/wiki/Gamepasses_(Pet_Simulator_99)). Pet Simulator X boost values from a wiki forum post: Ultra Lucky 20x, Lucky 5x, Lucky gamepass 2.5x, server luck boost 3x, mastery 1.33x, Server Event Ultra Lucky 25x. UNVERIFIED: forum post, no dev source (https://pet-simulator.fandom.com/f/p/4400000000000316034).

Bee Swarm Simulator's Royal Jelly makes a Mythic bee at 0.004% (1 in 25,000), a gifted bee at 0.4%, and a mutation at 0.02% (https://bee-swarm-simulator.wiki/items/bee-swarm-simulator-royal-jelly; https://bloxdex.gg/games/bee-swarm-simulator/wiki/royal-jelly).

Anime Vanguards summons pull Legendary at 4%, Mythic/Exclusive at 0.5%, Vanguard at 0.0075%. Its mythic traits have per-unit pity counters: Monarch 1500 rerolls, Ethereal 858, Deadeye 400, Solar 300 (https://wiki.vanguards.gg/Summon; https://animevanguards.fandom.com/wiki/Traits).

Grow a Garden growth mutations: Silver about 3% (x5), Gold about 1% (x20), Rainbow about 0.1% (x50), and mutations stack additively, so Shocked x100 plus Frozen x10 gives x109. Secret sits above Divine as a pet rarity tier (https://growagarden.fandom.com/wiki/Crop_Mutations; https://growagarden2.fandom.com/wiki/Pets).

Pity: one source claims Sol's RNG nudges odds after roughly 5,000 rolls without a Legendary. UNVERIFIED, credited to community data only (https://solrng.wiki/en/auras/legendary-auras). Confirmed pity exists elsewhere, for example a guaranteed Mythic after 225 rolls (https://roblox-ink-games.fandom.com/wiki/Powers).

Rarity is displayed as comma-grouped "1 in N" text in Sol's RNG chat and aura list, for example 1 in 1,999,999,999 (https://sol-rng.fandom.com/wiki/Opening_Animations; https://rbxscoop.com/sols-rng/auras).

## Big numbers in simulators

Suffix ladder used on Roblox: "", K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, De, Ud, Dd, Td, Qad, Qid, Sxd (https://devforum.roblox.com/t/number-formatter-%E2%80%93-utility-function/4248948). Some games swap Qa/Qi for Qd/Qn (https://untitledbuttonsimulator.miraheze.org/wiki/Suffix_List).

Luau numbers are IEEE-754 doubles: integers stay exact only to 2^53 and the hard cap is 1.79e308 (https://devforum.roblox.com/t/intvalues-passing-the-max-number-limit/590656). Past that, games load modules: InfiniteMath (https://devforum.roblox.com/t/infinitemath-go-above-103081e308/2182434), EternityNum (https://devforum.roblox.com/t/numbers-past-179e308-extended-number-module-open-source/1548983), QubitNum (https://devforum.roblox.com/t/qubitnum-go-above-1e308/3774271).

Known precision bugs: a value "resets to a very low number when value increases high enough" (https://devforum.roblox.com/t/value-resets-to-a-very-low-number-when-value-increases-high-enough/3596268), and saving EternityNum values to leaderboards needs integer scaling, which loses some precision (https://devforum.roblox.com/t/eternitynum-leaderboard/3920229/3).

Pace: Sell Lemons reached $1 trillion in about 20 minutes of play (https://nigelstump.com/reviews/sell-lemons-roblox). A Pet Simulator 99 guide puts areas 25 to 40, billions to trillions, at 1 to 3 hours each. UNVERIFIED: one guide, no community consensus (https://easyinfohub.com/how-many-areas-are-there-in-pet-simulator-99).

## Rebirth and prestige

Treasure Hunt Simulator rebirths cost 500K, then 1M, 1.914M, 4.5M by the 5th, 14M by the 10th, 78.584M by the 30th, 172M by the 50th, and each rebirth adds 0.5x, so 48 rebirths give x25 (https://rblx-treasure-hunt-simulator.fandom.com/wiki/Rebirths).

Pet Simulator 99 caps at 9 rebirths (Update 79). Rebirths gate at areas 25, 50, 75, 99 and further shrines, each granting +75% pet strength plus 10,000 to 500,000 Diamonds; Rebirth 6 adds Charged Eggs at 20x cost and Golden Eggs at 50x cost (https://petsimulatorwiki.com/wiki/rebirth-pet-simulator-99; https://igameplay.net/pet-simulator-99-rebirth-guide).

Super rebirth layers: Magnet Simulator pays 1 Super Token per 50,000 rebirths, and its upgrade costs rise 0, 1, 2, 4, 6, 10, 16, 25, 40, 64 (about x1.6 per level) for a rebirth token multiplier reaching 11 at level 25 (https://magnet-simulator.fandom.com/wiki/Super_Rebirth). Pull a Sword allows one super rebirth every 10 levels. UNVERIFIED: guide site only (https://pullasword-wiki.wiki/guides/rebirth).
