# 03 · Heroes, Summons, Luck and Traits

> **Author override 2026-12-23:** heroes are full-size anime-parody units (recognizable archetypes, spinoff names, config-driven). See [docs/designs/anime-roster.md](../designs/anime-roster.md). Any original-character, no-anime or chibi rule below is superseded.


Part of the [GDD master](00-master.md). Odds and pity values live in `tools/economy.json` (`odds`, `pity_*`, `luck_cap`). `SummonOdds.luau` computes both the server roll and the odds the player sees, so the two cannot differ.

## IP rule (fixed, not to be reopened)

Heroes are **original archetypes**: a familiar anime trope (the calm swordsman, the hot-headed brawler, the masked rival, the sleepy genius), a colour scheme, and an attack style. No hero copies the name, face, outfit, or named technique of a real character. Every hero name is searched before shipping (Google + the Roblox wiki of the top 10 anime games) and changed if it collides with an existing name.
Why: the documented removals of Anime Adventures and Anime Fighting Simulator X (Dec 2023) and Anime Rangers X (Apr 2025); Roblox terminates repeat infringers. Originals with lasting audiences: World // Zero (455M visits), Deepwoken (400M+), Blade Ball (6.6B). Sources: `docs/research/anime-ip-2026-12.md`.

## Rarity ladder (names follow the pattern of the hits: RPG tiers plus a made-up top tier)

| Rarity | Base chance | 1 in | Squad damage bonus | Dojo factor | Pity |
|---|---|---|---|---|---|
| Rare | 74.44% | 1.34 | +10% | 1 | |
| Epic | 20% | 5 | +30% | 3 | |
| Legendary | 5% | 20 | +80% | 10 | guaranteed within 50 summons (Anime Vanguards: 50) |
| Mythic | 0.55% | 182 | +200% | 40 | guaranteed within 400 summons (AV: 400). If both pities are due on one roll, Mythic wins; a Legendary or better resets the Legendary counter, a Mythic or better resets both (as in the simulator) |
| Secret | 0.01% | 10,000 | +600% | 200 | none (AV and APL have no pity on their top tier); every Secret is announced to the server |

Saturday updates may add a tier above Secret (working name **Rootgod**); Steal a Brainrot added "Brainrot God" and "OG" the same way.

Basis: AV odds are Rare 75.5 / Epic 20 / Legendary 4 / Mythic 0.5 / Vanguard 0.0075%; APL's normal-row Secret is 0.002%. We set Secret at 0.01% (1 in 10,000), which is 1.33× easier than AV's top tier (0.0075%) and 5× easier than APL's (0.002%) and still a clip-worthy moment.

## Luck (round-2 fix: potions add, they don't multiply)

```
FinalLuck = (1 + 0.05×Rebirths + Potion + ServerBoost + EventAdd) × LuckyPass(2) × VIP(1.5, not for restricted players)     capped at 10
            Potion: +0.5 or +1.0; ServerBoost: +1.0 from the product (sold as "+100% Server Luck", not "×2") plus +0.25 from a Mega-Pod, adding up to +1.25 together; owned by `LiveOps` (`paidLuckUntil`, `megaPodLuckUntil`, sent in `State`); another product grant extends only the end time by 15 min, at most 60 min remaining; the paid boost is always +1.0, so with an active Mega-Pod reward the server bucket tops out at +1.25
weights   = base chance × FinalLuck for Legendary, Mythic and Secret; Rare and Epic keep their base chance
odds      = weights / sum(weights)      (sums to exactly 100% at every luck value; self-tested)
```

Structure from Sol's RNG's published formula: `(((1 + Basic) × Bonus) + Special) × VIP`, with potions in the additive Special bucket and VIP ×1.5 (Sol's RNG uses 1.2; raised in the final review because VIP was the weakest pass). At the cap (10), odds are Rare 49.6%, Epic 13.3%, Legendary 33.3%, Mythic 3.67%, Secret 0.067% (computed by `odds(10)` in the simulator). The summon screen shows these live odds plus the pity counters "Legendary in 23 · Mythic in 377", as required by Roblox's 26 May 2026 rules.

## Two currencies (paid random items compliance)

- **Gems**: earned (playtime 4/min, aerial pods, bosses, daily login, Mega-Pods, codes, duplicate overflow), plus the Starter Pack and VIP daily Gems. Roblox counts currency bought "directly or indirectly" with Robux, so for players with `ArePaidRandomItemsRestricted` no Robux product adds Gems or luck (05); for them Gems are earned only. Source: create.roblox.com/docs/production/monetization/paid-random-items.
- **Crystals**: bought with Robux. 50 Crystals = 1 summon, with the same odds and **the same pity counters** as Gems (players keep their progress whichever currency they use).
- If `PolicyService:GetPolicyInfoForPlayerAsync(player).ArePaidRandomItemsRestricted` is true, **or the call fails** (fail closed: treated as restricted for that session; `Summon` also rejects Crystals server-side): Crystal packs and paid Trait Scrolls are hidden for that player. The 49 R$ Starter Pack gives only its hero (no Crystals, no Gems), VIP gives +25% coins (`vip.restricted_coin_mult`) instead of luck and Gems, and Lucky Summoner, Luck potions and Server Luck are hidden too (05). Eligibility comes only from this API; Roblox names no country list on the page.

## Variants and traits

- **Shiny** (rolled on each summon, 1 in 100): ×1.5 on that hero's bonus, plus a sparkle trail.
- **Traits** (rolled with Trait Scrolls; a newly summoned hero has no trait; a roll replaces the trait only if the player confirms, and the screen shows both). V1 traits change **one number only**, the hero's bonus (round 3: speed and luck traits had no formula and broke the luck cap). Values in `economy.json` `traits`, **[TUNE]**:

| Trait | Chance | Hero bonus × |
|---|---|---|
| Keen | 40% | 1.10 |
| Sharp | 30% | 1.20 |
| Fierce | 20% | 1.35 |
| Titan | 9% | 1.60 |
| Ancient | 0.9% | 2.00 |
| Rootborn | 0.1% (1 in 1,000) | 3.00; pity at 1,500 rolls (one counter per account; AV's Monarch: 0.1%, pity 1,500) |

Trait Scrolls: 5 for each first-ever boss kill (simulated; tracked by `MaxZoneEverCleared`, which Rebirth never resets), 2 per Mega-Pod, and packs.
Rolling: `RollTrait {uid}` spends a scroll and stores the result in `PendingTrait` (saved, so a disconnect never loses a paid roll). The player then keeps or discards it with `ConfirmTrait {accept}`; a new roll is blocked until the pending one is resolved. `Pity.trait` counts every roll, resets on any Rootborn, and at 1,500 the roll is Rootborn (simulated in v5).

- **Shiny Secret Rootborn** = 1 in 10,000 × 100 × 1,000 = 1 in 1,000,000,000.
- **Announcements:** every Secret gets a server chat line; 1 in 1,000,000 or rarer (in V1 only a Shiny Secret) → a message to the whole server plus a screen flash for everyone (at most 1 per 10 s per server, matching the gong in [07](07-audio.md)). Rarity for announcements uses the base odds of the result (rarity × Shiny), counted only on summons, not trait rolls. **Global (every-server) messages are not in V1:** Sol's RNG uses 1 in 99,999,998, and no V1 summon is rarer than 1 in 1,000,000. When a rarer result ships, the plan is a 10 s `MemoryStoreService` lock (`GlobalAnnounce`, written with `UpdateAsync` only when empty) so the whole game publishes at most 1 MessagingService message per 10 s.

## Duplicates and storage

- Each owned hero is one entry `{uid, heroId, shiny, stars, trait}`; `uid` comes from a per-player counter `NextHeroUid`. Squad and Dojo store uids, never list positions.
- Every hero grant (summon, FTUE Epic, Starter Pack, login day 7) goes through one `addHero(heroId, shiny)` path. A duplicate (same `heroId` **and** same shiny flag) adds an **Awakening star** (+25% bonus per star, max 5). A shiny and a normal copy are separate entries. After 5 stars, a copy converts to Gems: Rare 10, Epic 25, Legendary 50, Mythic 150, Secret 500 (`dupe_overflow_gems`).
- A `heroId` this server does not know (added by a newer update) is kept in the save but ignored with 0 bonus: every reader of `Heroes.luau` (`Formulas.heroBonus`, `Combat.ultimate`, the Dojo, `LaneView`) checks `Heroes[heroId]` first and skips it (no Ultimate, no Dojo slot, a plain stand-in look).
- A new entry (not a star merge or overflow) joins the squad by itself while it has a free slot (3, or 4 with +1 Squad Slot); a Starter Pack or day-7 hero that is stronger than the weakest squad member replaces it when the squad is full. Storage holds 100 entries (no unbounded arrays in saves); at 100, a new entry converts to its overflow Gems instead (duplicates of owned entries still add stars). With merging, 11 launch heroes fill at most 22 entries; the cap matters only after many Saturday heroes.
- The **Dojo auto-fills** with the 6 strongest heroes not in the squad (highest HeroBonus first, then lowest uid, the same order the simulator uses); there is no Dojo menu. The simulator models all of this (sim v4).

## Launch roster: 11 heroes (round 2 cut from 12; zoom-out asked for 6, design review for 16–20)

Decision: 11 at launch (8 until the round-17 roster change), with 4 Ultimate templates (slash, projectile, dash, field), plus 2–3 heroes every Saturday. 11 is enough to fill every rarity and the 3-slot squad without a week-1 roster that is mostly one Mythic.

Display names of each Ultimate and every player-facing label live in [14](14-naming.md) (`Config/Strings.luau`).

| Rarity | Hero | Archetype | Ultimate template |
|---|---|---|---|
| Rare | Kenta Windstep | calm wandering swordsman | slash: 3-hit wind arc |
| Rare | Mira Sparkfist | cheerful brawler | field: ground pound |
| Rare | Yuki Frostbow | quiet ice archer | projectile: piercing arrow |
| Epic | Ryo Thunderstep | lightning-fast rival | dash: 10 m lightning dash |
| Epic | Shin Mirrorkin | prankster with clone swarm | field: 5 clones for 5 s |
| Legendary | Hayate Tidecutter | disciplined water swordsman | slash: water-dragon arc |
| Legendary | Kaida Emberfang | hot-headed fire brawler | projectile: three fireballs |
| Legendary | Juro Galeblade | calm wind ronin | dash: 10 m cyclone dash |
| Mythic | Sora Stillhour | sleepy genius | field: 5 s stop-time zone (visual), 4× damage (1 + Mythic multiplier 3) |
| Mythic | Mirelle Starweaver | star-reading sorceress | slash: falling-star arc |
| Secret | Rootking Eon | the jungle's own god | dash: cuts the whole visible lane |

Names are working names until the search check above. The roster is [3, 2, 3, 2, 1] (`roster` in economy.json): three Legendaries and two Mythics so a pity pull is not always a hero the player already owns (sim v10). The new rows reuse the 4 Ultimate templates and the shared hair models, so they cost config rows only.

## Look (round 2: 6 of 7 reviewers chose Part rigs; final choice waits for the art research)

One shared chibi rig built from Parts (head, torso, 4 limbs, a hair accessory, 7 rig parts plus a shared hair model, at most 20 parts, as in 12). Hair is one of 8 shared Part models in `ReplicatedStorage.Assets.Hair` (spiky, ponytail, hood, horns, bob, crown, braid, cap), named by key in the hero row and tinted with the palette, so a Saturday hero needs no new model. Heroes differ by palette, a hair model, and Trail/ParticleEmitter colours; Shiny swaps the particles. This keeps the art pipeline inside Studio (no Blender). The art research report may change this; see [12-art-style.md](12-art-style.md).

## Odds display (Roblox paid random items rules)

Before any roll that spends Gems, Crystals, Scrolls or a trait re-roll, the panel shows: every outcome with its percentage (each rarity, each hero as rarity share ÷ heroes in that rarity, the Shiny chance 1% or 3% in Blood Bloom, every trait tier 40/30/20/9/0.9/0.1%), and the pity counters (Legendary 50, Mythic 400, Rootborn trait 1,500). Percentages are rounded to 4 digits after the first non-zero digit (Secret 0.06660%), and when the shown values do not sum to 100% a line reads "Odds are rounded." `SummonOdds.selfTest` checks the rounding and that the trait screen and summon panel read the same tables as the server rolls.
