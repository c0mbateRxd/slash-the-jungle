# 14 · Naming system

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
3. Two things on screen together never start with the same sound (a zone and its boss, or two heroes in one banner).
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
| Buttons | **Slam**, **Recall**, **Ultimate** | 1 word each, kept |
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
| 4–5 (reserved) | **Mosswreck**, **Emberbark** | Heartroot Tyrant, Heartroot Ancient |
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
