# 14 · Naming system

> **Author override 2026-12-23:** heroes are full-size anime-parody units (recognizable archetypes, spinoff names, config-driven). See [docs/designs/anime-roster.md](../designs/anime-roster.md). Any original-character, no-anime or chibi rule below is superseded.


Decided 2026-12-18 from [the Roblox naming survey](../research/naming/roblox-survey.md) of 22 top games and [the fantasy naming systems research](../research/naming/fantasy-systems.md).

## The rule: two registers, plain words for money

The game uses two naming registers, so every name tells the player which world it belongs to:

| Register | Used for | Pattern | Sound |
|---|---|---|---|
| **Heroes** (anime) | heroes, Ultimates, the Dojo | Japanese given name + English compound epithet; Ultimates are [Element] + [Action], 2 words | sharp: `k, r, s, h`, short CV syllables (Ke-n-ta, Ka-i-da) |
| **The jungle** (botanical) | zones, bosses, hazards, events, items found in the lane | one-word English plant compound or plant noun + plain title | earthy: `r, th, m, v`, words like root, thorn, spore, bloom, briar, moss, sap |

Currencies and system words stay plain or keep a single owned word. Top Roblox games pair one owned word for the core fantasy with plain words for everything a player must understand in 2 seconds (survey: Beli + Fragments, Knobs + Gold, Pollen + Honey).

## Hard rules

1. HUD labels are 1–2 words and at most 12 characters, so they fit a phone pill badge.
2. Names have no apostrophes, no hyphens inside names (Mega-Pod is the one grandfathered system word), and no three-consonant clusters a child cannot say.
3. Two things on screen together never start with the same sound (a zone and its boss, or two heroes of the same rarity).
4. No franchise terms: no Domain Expansion, Monarch, Beli, Haki, Bankai, Stand or Nen, and no anime character or move name. Every new name is searched on Google and on the Anime Vanguards, APL and Blox Fruits wikis before it ships (03).
5. Code keys never change (`coins`, `gems`, `crystals`, `spore`). Players see display strings from one table, `src/shared/Config/Strings.luau`, so a rename is one line.

## Names (display strings)

| System | Name | Why |
|---|---|---|
| Soft currency (code `coins`) | **Amber** | Owned and botanical: hardened tree sap, gold-coloured like the coin pop. 2 syllables. Clip-friendly ("0 to 1 Trillion Amber"). Replaces generic "Coins" in the UI only. |
| Earned premium currency | **Gems** | Plain: summons are understood instantly |
| Paid premium currency | **Crystals** | Plain; a distinct icon from Gems (the survey flags the overlap with Anime Defenders' Trait Crystals, which is acceptable) |
| Breath meter | **Spore** | Owned, 1 syllable, kept |
| Trait reroll item | **Trait Scroll** | Plain, kept |
| Offline income | **Dojo** | Hero register (heroes train while you are away), kept |
| Prestige | **Rebirth** | Universal on Roblox; an owned word here would cost comprehension |
| Damage step per boss | **Blade Tier** | Kept |
| Buttons and moves | **Skill** (button that fires the lead hero's **Ultimate**), **Recall**; **Slam** is Jump again in the air (06) | 1 word each, kept |
| Upgrades | **Blade**, **Lungs**, **Swing** | 1 word each; "Swing Speed" shortens to Swing on the card title |
| Rarities | Rare, Epic, Legendary, Mythic, Secret, later **Rootgod** | The standard ladder players read at a glance; Rootgod is the owned top tier, like Brainrot God and LastStandian |
| Traits | Keen, Sharp, Fierce, Titan, Ancient, **Rootborn** | Kept; Rootborn is the owned top |
| Shiny | **Shiny** | Universal |
| Server event | **Mega-Pod** | Kept (grandfathered hyphen) |
| Weather event | **Blood Bloom** | Kept; future events follow [colour or mood] + [plant event noun]: Spore Tide, Golden Canopy |
| Event token | **Petals** | Plain plant noun for event shops |

### Zones and bosses (jungle register)

Zones are one-word compounds of [plant word][terrain word]. Bosses are the Heartroot line: one jungle heart that grows older and angrier each zone, so players always know which enemy is the boss.

| Zone | Name | Boss |
|---|---|---|
| 1 | Rootwild | Heartroot |
| 2 | Thornmarsh | Heartroot Elder |
| 3 (week 1) | **Sporehollow** (dark, darkness past 200 m) | **Heartroot Warden** |
| 4–5 (reserved) | **Mosswreck**, **Emberbark** | Heartroot Tyrant, Heartroot Prime |
| 150 m landmark | **Deep Marsh** | none |

Hazards: **Thorn Wave**, **Hanging Thorn**, **Gem Pod** (the aerial pods), **Regrowth**.

### Heroes and Ultimates (hero register)

Each Ultimate name is [Element] + [Action], at most 12 characters, and matches the template in 02.

| Hero | Ultimate |
|---|---|
| Kenta Windstep | Gale Arc |
| Mira Sparkfist | Spark Quake |
| Yuki Frostbow | Frost Lance |
| Ryo Thunderstep | Volt Dash |
| Shin Mirrorkin | Mirror Swarm |
| Hayate Tidecutter | Tide Dragon |
| Kaida Emberfang | Ember Volley |
| Juro Galeblade | Cyclone Rush |
| Sora Stillhour | Time Halt |
| Mirelle Starweaver | Star Fall |
| Rootking Eon | Eon Cleave |

New heroes follow the same pattern: a Japanese given name, an [element][body part or weapon or verb] epithet, and an [Element] + [Action] Ultimate. Rootking Eon is the one jungle-register hero: the jungle's own god, the Secret.

## Naming recipes

Use the recipe for the thing being named. Every result must also pass the checklist below.

| Thing | Recipe | Length | Good | Bad (why) |
|---|---|---|---|---|
| Hero given name | Japanese given name, 2–3 syllables, open syllables (ka, mi, ro, yu); a different first sound from every hero of the same rarity | ≤ 7 letters | Kenta, Kaida, Juro | Kentarou (too long), Kira (Death Note lead) |
| Hero epithet | [element or image word] + [body part, weapon or motion], written as one word | ≤ 11 letters | Windstep, Emberfang, Tidecutter | Shadowblade (generic, used in many games), Flame-Fist (hyphen) |
| Ultimate | [Element] + [Action], 2 English words, each word 1–2 syllables | ≤ 12 characters | Volt Dash, Star Fall | Thunderous Lightning Strike (3 words, too long), Rasengan (franchise) |
| Zone | [plant word] + [terrain word], written as one word | ≤ 12 letters | Thornmarsh, Sporehollow | Jungle 3 (no identity), Mycelial Rhizosphere (unreadable) |
| Boss | Heartroot + [age or rank title] | ≤ 16 characters | Heartroot Warden | Radix Tyrant (breaks the Heartroot line) |
| Hazard | [plant word] + [plain noun for what it does] | ≤ 13 characters | Thorn Wave, Hanging Thorn | Doom Spikes (not botanical) |
| Event | [colour or mood] + [plant event noun] | ≤ 12 characters | Blood Bloom, Spore Tide | Summer Event (generic), Bloomageddon (wordplay that ages fast) |
| Event token | a plain plural plant noun | 1 word | Petals, Seeds | Bloom Tokens (two words where one does) |
| Upgrade | the one noun it improves | 1 word | Blade, Lungs, Swing | Edge Sharpness Lv (3 words) |
| Trait | an adjective that grows in strength along the ladder; the top tier is owned | 1 word | Keen → Rootborn | Ultra Mega (no ladder) |
| Rarity above Secret | Root + [rank noun], one word | ≤ 8 letters | Rootgod | Divine (used by PS99 and Sol's RNG) |
| Game pass or product | [what it gives] in plain words, using the display currency name; at most one owned word | ≤ 14 characters | Keep Loot, Deep Lungs, Lucky Summoner, 2× Amber (code key `coins2x`) | Mega Ultra Boost (says nothing) |
| Cosmetic, title or badge | [jungle or hero word] + [rank or object] | ≤ 16 characters | Thorn Crown, Deep Delver | xX_Slayer_Xx (unreadable in a feed) |

## Word bank

Use these roots first. Add a word only after checking it against the five hard rules, then add it here so the bank stays the single list.

| Register | Words |
|---|---|
| Jungle: plant | root, thorn, spore, bloom, briar, moss, vine, sap, amber, bark, fern, petal, seed, husk, bramble, heart |
| Jungle: terrain | wild, marsh, hollow, wreck, deep, canopy, tangle, mire, glade, sink |
| Jungle: age or rank | Elder, Warden, Tyrant, Prime |
| Hero: element | wind, gale, spark, volt, thunder, frost, tide, ember, star, mirror, time, cyclone |
| Hero: body, weapon or motion | step, fist, bow, fang, blade, cutter, weaver, kin, hour |
| Hero: Ultimate action | Arc, Quake, Lance, Dash, Swarm, Dragon, Volley, Rush, Halt, Fall, Cleave |

## Banned words

Never use these anywhere a player can see them.

| Banned | Reason |
|---|---|
| Roblox, Robux, Blox, Bux | Roblox brand terms (survey: banned in new game and group names) |
| Domain Expansion, Bankai, Haki, Nen, Stand, Chakra, Rasengan, Monarch, Beli, Sharingan | franchise terms (Jujutsu Kaisen, Bleach, One Piece, Hunter x Hunter, JoJo, Naruto, Solo Leveling) |
| any anime character's full name, any copied move name | AFS X and Anime Adventures were removed after copyright claims in Dec 2023 (11) |
| Divine, Celestial, Exotic, Transcendent, Prismatic as a rarity | already owned by PS99, ALS, Sol's RNG and Grow a Garden |
| Free, Robux in item names; "guaranteed" on random items | misleading under Roblox's paid random item rules (03 odds display) |

## Checklist before a name ships

1. It follows the recipe for its kind and fits its length limit.
2. Say it out loud once: a 10-year-old can read it on the first try.
3. It has a different first sound from anything shown next to it (hard rule 3).
4. It is not on the banned list and contains no franchise word.
5. A Google search and a search on the Anime Vanguards, APL and Blox Fruits wikis find no game, character or move with the same name.
6. It is added to `Config/Strings.luau`. The code key is snake_case and never changes, even when the display name does.
7. It is added to the word bank, if it introduces a new root.
