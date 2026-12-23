# 12 · Art Style

> **Author override 2026-12-23:** heroes are full-size anime-parody units (recognizable archetypes, spinoff names, config-driven). See [docs/designs/anime-roster.md](../designs/anime-roster.md). Any original-character, no-anime or chibi rule below is superseded.


Part of the [GDD master](00-master.md). Source: `docs/research/art-2026-12.md`. No Blender (GAME_BRIEF rule): everything is Parts, Studio tools and Creator Store assets.

## Direction: bright toy jungle, anime heroes

- **World:** saturated, toy-like, low-poly jungle seen from the side, the readable style of Grow a Garden and Steal a Brainrot. Big shapes, few materials, strong silhouettes against a darker background layer so the lane reads at phone size.
- **Heroes:** anime archetypes as **part-built chibis**: a large sphere or rounded-block head (about 2.5 studs), short block torso and limbs, decal faces, hair from part tufts. Rig: minimal R6-style skeleton with `Motor6D` joints and an `AnimationController` + `Animator` (3 shared clips made in the Studio Animation Editor: Idle, Run, Slash; if a clip id is 0, `Fx` falls back to a Motor6D `C0` tween bob) (`HumanoidRootPart`, `Torso`, `Head`, 4 limbs, joined by Motor6D; no Humanoid; `Assets.HeroRig`, or a code-built 7-Part rig if it is missing); `Fx` places each rig on the ground by its root CFrame. One rig, recoloured and re-haired per hero, so 11 heroes cost one rig's work (round 2 decision; research: low triangle count, and parts that share materials instance into shared draw calls).
- **Effects:** cel-style VFX like Anime Vanguards: lightning, wind arcs, water dragons from `ParticleEmitter`, `Beam` and `Trail`, one effect set per Ultimate template (slash, projectile, dash, field).
- **Bosses:** the one place a generated mesh is allowed: Cube 3D (`generate_mesh`) produces a `MeshPart` of up to 10,000 triangles by default; we cap it at 4,000 **[TARGET]**, with weak points as separate glowing Parts.

## Palette by zone

Hex values are starting points **[TUNE]**; they go into `Config/Zones.luau`.

| Zone | Ground and vines | Accent | Background |
|---|---|---|---|
| Hub | warm wood `#8B5A2B` and moss `#5E8C31` | gold `#FFC83D` | sunset sky `#FF9A5A → #6B4C9A` |
| 1 Rootwild | leaf green ground `#3FA34D`, bright grass vines `#8BD13A` (2026-12-23 polish: orange vines read as sticks), orange flowers `#FF8A1F` | yellow-orange `#FFB020` (warm palettes beat cool ones in the thumbnail A/B test) | dark green layers `#1F4D2B`, `#2E6B3A` |
| 2 Thornmarsh | purple-teal marsh `#3C2F5C`, `#1F7A7A` | magenta thorns `#E0349B` | fog-blue layers `#4A6A8A`, `#7A93B0` |

Each pooled vine column is a 3-Part cluster (stem, angled leaf or thorn, neon tip) that tilts and pops leaf chunks on a hit; behind the lane sit 2–3 parallax layers (canopy silhouettes, distant glowing roots, drifting spores) that scroll slower than the lane. Vines get brighter neon tips the deeper they are, so depth is visible without reading the number. Rarity colours and shapes come from [06](06-ux-hud-offers.md).

## Thumbnails and icon

- Patterns that won in a 47-thumbnail A/B test (r/robloxgamedev) and DevForum staff advice: an exaggerated face reaction, warm saturated colours, a bright subject on a dark background, **little or no text** (heavy text read as clickbait).
- 4 thumbnails, 1920 × 1080, tested with Roblox thumbnail personalization for **at least a week** each round (staff advice, to smooth weekday/weekend swings). Two show a Secret summon reveal; two show the giant slash through a vine wall ([10](10-launch-analytics.md)).
- Icon 512 × 512: one hero's face mid-slash. Roblox has no icon A/B test, so the icon follows the winning thumbnail.

## Performance budget (mobile)

| Item | Budget | Basis |
|---|---|---|
| Draw calls in the lane | ≤ 300 **[TARGET]** | Roblox mobile guidance: under 1,000 draw calls; we leave room for 12 players in the hub |
| Triangles on screen | ≤ 200,000 **[TARGET]** | Roblox: under 1,000,000 overall, 50k–500k in tight scenes |
| A hero | ≤ 20 Parts, shared materials, `CastShadow = false` on small parts | part rigs instance well; each distinct mesh or texture adds draw calls |
| Damage numbers | 24 pooled BillboardGuis, `MaxDistance` 60 studs | hundreds of BillboardGuis drop mobile FPS; research advises 50–100 studs |
| Catalog accessories on heroes | not used | up to ~4,000 triangles each and they break instancing |

Low graphics mode ([06](06-ux-hud-offers.md)) removes particles, other players' heroes and shadows.

Every 5th Blade level makes the blade's glow longer and brighter (8 steps across levels 1–40, with cut width), and the damage numbers grow 4% per level up to +40%, so the first upgrade at 24 s is visible without changing its value.
