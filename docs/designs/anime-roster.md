# Anime roster blueprint (T6 Step A, 2026-12-23), for owner approval

Author override (2026-12-23): heroes become full-size anime-parody units in the style of top Roblox anime games: recognizable archetype silhouettes with spinoff names and small tweaks. This supersedes the original-character and chibi locks in GDD 00 (Locked Decision #1), 03, 11, 12, 14 and LESSONS once approved.

## Rules that keep it renamable and save-safe
- **Internal ids, rarity and Ultimate template stay as they are.** Player saves key on the id (`kenta_windstep` etc.). Only the display layer changes: `name`, `epithet`, `palette`, look keys in `src/shared/Config/Heroes.luau`, and Ultimate titles in `src/shared/Config/Strings.luau`. A rename or reskin is one config line.
- **Look is data:** each hero gets a `look` table (hair style, outfit pieces, weapon, aura, face decal id), read by one rig builder. No per-hero code.
- **Full-size proportions:** standard R15-like proportions at the player's scale (about 5 studs tall), not chibi. Non-Humanoid rig: `AnimationController` + `Animator` + `Motor6D` (no Humanoid on followers). Parts only, no Blender; MeshParts only from official Roblox or Creator Store sources the research sheet clears.

## Roster
| # | Internal id (kept) | Rarity / Ultimate template | Archetype silhouette | Spinoff name | Small tweaks (palette, look) | Weapon / aura | Ultimate title |
|---|---|---|---|---|---|---|---|
| 1 | kenta_windstep | Rare / slash | demon-hunter boy: checkered haori, scar, hanafuda earrings | **Ember Breather** | haori checks in jungle green/black, ember-red hair tips | black katana, water-flow trail | Flowing Ember Arc |
| 2 | mira_sparkfist | Rare / field | rubber pirate captain: straw hat, open red vest, shorts | **Elastic Captain** | vest is leaf-green, hat band orange | bare fists, stretch-blur ring | Rubber Gatling Storm |
| 3 | yuki_frostbow | Rare / projectile | orange ninja: spiky blond hair, orange-black tracksuit, headband | **Spiral Ninja** | headband leaf symbol becomes a vine knot | spinning blue energy sphere | Spiral Sphere |
| 4 | ryo_thunderstep | Epic / dash | thunder swordsman: yellow triangle haori, gold hair | **Thunderclap Boy** | haori triangles in amber, sleepy eyes | sheathed katana, lightning trail | Thunderclap Flash |
| 5 | shin_mirrorkin | Epic / field | masked copy ninja: silver hair, face mask, one eye covered, green vest | **Copy Shinobi** | vest moss-green, mask navy | lightning hand, chirping sparks | Thousand Birds Field |
| 6 | hayate_tidecutter | Legendary / slash | three-sword pirate hunter: green hair, white shirt, sash | **Three-Blade Hunter** | sash deep green, earrings gold | 3 katanas (one in mouth), green slash arcs | Three-Blade Tornado |
| 7 | kaida_emberfang | Legendary / projectile | fire-fist pirate: orange cowboy hat, bead necklace, shirtless | **Fire Fist Rogue** | hat brim ember-red, bead colours jungle | fire fist, flame aura | Blazing Fist |
| 8 | juro_galeblade | Legendary / dash | cursed vessel: pink undercut, high-collar dark uniform, red hood | **The Vessel** | hood ochre, uniform charcoal | fists, black-flash sparks | Divergent Rush |
| 9 | sora_stillhour | Mythic / field | strongest sorcerer: white spiky hair, black blindfold, dark uniform | **Honored One** | blindfold with a faint blue rim, uniform navy | none, blue/red void orbs, infinity shimmer | Infinite Void |
| 10 | mirelle_starweaver | Mythic / slash | shadow monarch: black long coat, dark hair, purple eyes | **Shadow Monarch** | coat trim violet, glowing purple eyes | twin daggers, purple shadow aura | Arise Cleave |
| 11 | rootking_eon | Secret / dash | king of curses: pink spiky hair, face markings, white kimono | **Curse King** | kimono with vine-red sash, 4 eye marks | none, crimson slash aura, shrine arcs | Malevolent Shrine |

## Rig blueprint (one builder, data-driven)
- **Body:** 15 parts (R15 layout: head, upper/lower torso, 2x upper/lower arm, hand, 2x upper/lower leg, foot), skin/outfit colours from the palette; `Motor6D` joints at R15 offsets so Roblox R15 animations can drive it later.
- **Hair:** 4 to 8 WedgeParts/Parts per style (spiky, undercut, long, hat, blindfold-spiky), attached to the head with welds.
- **Outfit pieces:** haori/coat as thin wedge panels on the torso and arms; hats and blindfolds as separate parts.
- **Face:** a `Decal` on the head front (official free anime-eye decals; ids picked in Step B and verified to load).
- **Weapon:** 1 to 4 parts welded to the right hand; Neon edge for the rarity glow.
- **Aura:** one pooled `ParticleEmitter` per rig, enabled only for Legendary+ and only while attacking or posing in the reveal.
- **Budget per unit:** under 35 parts, `CastShadow` off except the root shadow disc, no Humanoid. Squad of 4 plus 12 proxies = at most about 560 parts, parked rigs skipped by the update loop as now.

## Note on risk (one line, as requested: no push-back)
Roblox processes DMCA notices from rights holders (anime-specific cases: the research sheet checks and cites them); keeping every name, palette and face id in config, as above, keeps any one unit a one-line change.

## Needs your approval
1. The 11 spinoff names and archetypes above (swap any row).
2. Full-size R15 proportions for all heroes (replaces the chibi rig).
