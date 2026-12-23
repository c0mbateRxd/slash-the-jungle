# Prompt audit p03: Genshin-style terrain, map and art overhaul

**Verdict:** the overhaul in `docs/review/prompts/p03.md` is only partly in the game: of 106 requirements, 25 DONE, 42 PARTIAL, 10 MISSING, 29 STUDIO-ONLY. The repo dresses the lane with matte Parts, 3 backdrop layers and per-zone lighting. It has no sculpted terrain, material variants or floating islands, and several lighting numbers are outside the prompt's ranges.

Method: read the code on branch `conductor/misc-audit-p03`. Ran `rojo build` (ok), `selene src` (0 errors, 0 warnings), a legacy `wait/spawn/delay` grep (no matches) and `python tools/econ_sim.py --test` (ok). Studio was not opened, so anything saved only in the place is STUDIO-ONLY.

Paths: `World` = `src/client/World.luau`, `ZL` = `src/client/ZoneLighting.luau`, `Zones` = `src/shared/Config/Zones.luau`, `Theme` = `src/client/Theme.luau`, `LaneView` = `src/client/LaneView.luau`, `Ship` = `docs/ship-readiness.md`.

One conflict needs an owner decision: `docs/gdd/16-map-world.md:99` rules "Parts only" for the ground, and the prompt asks for Terrain plus MaterialVariants.

| # | Requirement (short) | Status | Evidence | Gap / what to do |
|---|---|---|---|---|
| 1 | Preserve delve-and-retreat gameplay, hero, base and pet systems | STUDIO-ONLY | | Playtest a full delve, summon, base plot and pet follow. `Ship:14` reports SELFTEST OK for an earlier build. |
| 2 | Preserve server authority | STUDIO-ONLY | | Playtest and repeat the remote fuzz. Client dressing in `World:1029-1127` sends nothing to the server. |
| 3 | Preserve economy balance | DONE | `tools/econ_sim.py --test` ok (run for this audit) | |
| 4 | No `Instance.new`/`Destroy` in hot loops | DONE | `src/client/Pools.luau:11`, `LaneView:1204`, `src/client/Features/ContactShadows.luau:71` | |
| 5 | Phone frame time ≤ 16.67 ms | STUDIO-ONLY | `Ship:32`, `Ship:41` | Desktop p95 was 17.8 ms; phone unverified. MicroProfiler on a low-end Android. |
| 6 | ≤ 300 lane draw calls | STUDIO-ONLY | | Never measured. Read draw calls in the lane (Shift+F2). |
| 7 | ≤ 200k triangles | STUDIO-ONLY | | Never measured. Check with tree and boss meshes on screen. |
| 8 | ≤ 800 MB client memory | STUDIO-ONLY | `src/client/PerfProbe.luau:141` | The probe collects memory; no figure is recorded. |
| 9 | Edit `.luau` only in `src/`; Studio MCP only for assets, terrain, lighting, tests | DONE | `default.project.json` maps `src/`; `docs/LESSONS.md:22` | |
| 10 | One locked anime colour script | PARTIAL | `Zones:4-121`, `docs/designs/style-contract.md:22` | Palettes exist. `docs/gdd/16-map-world.md:34-36` lists different hub and zone 1-2 colours. Sync the table. |
| 11 | Hub: meadow greens, golden wood/cream stone, amber, sky-blue and sunset-peach clouds | PARTIAL | `Zones:14-40` | Stone is `#A8927C` (brown-grey), not cream. Cloud colour is peach only; sky blue depends on the place's Sky. |
| 12 | Zone 1: emerald/lime foliage, terracotta stems, golden flowers, glowing depth tips | DONE | `Zones:52-61`, `LaneView:448-456` | |
| 13 | Zone 2: teal-indigo grass, violet-magenta accents, blue-purple horizon, glowing spores | PARTIAL | `Zones:82-117`, `World:118-131` | Palette matches. No bioluminescent spores: only a mist emitter. |
| 14 | A distinct 150 m Deep Marsh look | PARTIAL | `World:728-729`, `ZL:42-53` | Only a sign. No palette, terrain or lighting change at 150 m. Add a `deep` palette row and a step in `zoneKeyForX`. |
| 15 | One tonal family per material; no noise, black outlines or neon clash | STUDIO-ONLY | | Screenshot hub, 25 m, 120 m. |
| 16 | 100% matte organic surfaces | PARTIAL | `World:207-217`, `World:1219-1232`, `LaneView:208`, `LaneView:1209` | World is matte. Lane thorn pieces and vine debris are `SmoothPlastic`; give them Grass or Wood. |
| 17 | Low `EnvironmentSpecularScale` | DONE | `Theme:183`, `ZL:151` | |
| 18 | No baked grey shadows; lavender-blue `OutdoorAmbient` | PARTIAL | `Zones:27`, `Zones:65`, `Zones:103` | Hub is tan `#C0B49C`, zone 1 green `#A2C49A`; only zone 2 is lavender-blue. |
| 19 | Soft warm-lavender `Ambient` | PARTIAL | `Zones:26`, `Zones:64`, `Zones:102` | Hub brown-grey, zone 1 green, zone 2 blue-violet. |
| 20 | Controlled `Brightness`, no blown-out white | DONE | `Theme:180`, `ZL:148` | Value is 2.2. Confirm no clipping on screenshots. |
| 21 | `MaterialService` + `MaterialVariant` overrides replace default terrain materials | STUDIO-ONLY | | No repo evidence that any exist. Look in `MaterialService`. |
| 22 | Painterly textures, ≤ 512, matte, no reflection maps | STUDIO-ONLY | | Check any MaterialVariant maps. |
| 23 | Top face: painterly grass or mossy meadow | PARTIAL | `World:352-375` | Built-in `Grass` / `LeafyGrass` on Parts, no custom texture. |
| 24 | Side face: cliff rock / root-earth with a clean grass lip | PARTIAL | `World:360-367` | A thin `Ground` dirt lip; no sculpted rock or root face. |
| 25 | `TerrainDetail` on Top/Side/Bottom | MISSING | | No code or doc; `World` draws Part ground. |
| 26 | Rolling banks, stepped cliffs, hub island flanking the lane | PARTIAL | `World:660-679`, `World:684-724` | Ball hills and end cliffs made of Parts. No Terrain, stepped side banks or hub island; the meadow is flat. |
| 27 | River / pond accents | MISSING | | No water anywhere in `src/`. |
| 28 | Subtle emissive moss/rune accents in deep zones | MISSING | | No `EmissiveMaskContent`. |
| 29 | No blocky/primitive trees or sphere bushes | PARTIAL | `World:220-231`, `World:452-489` | Mesh templates are used if `Assets.Trees` exists, else pole-and-ball trees. Hills, flowers, pebbles, rocks and cliffs are always primitives. |
| 30 | Sourced stylized foliage, rocks, lanterns, arches, ruin props | PARTIAL | `World:142-161`, `World:783-832` | Only tree and bush templates are sourced. Lanterns are Part-built; no torii or ruins. |
| 31 | Alpha-card canopies with `SurfaceAppearance` | STUDIO-ONLY | | Inspect `ReplicatedStorage.Assets.Trees`: AlphaMode Transparency, Transparency 0, no dark fringes. |
| 32 | Modular kit of 4-6 Mesh IDs reused across the map | PARTIAL | `World:139`, `World:453`, `World:561-572` | Trees and bushes reuse templates; rocks and ruins do not. Count unique MeshIds in the place. |
| 33 | Variety by rotation, non-uniform scale, clusters | PARTIAL | `World:227-228`, `World:454-455` | Rotation and uniform scale only. |
| 34 | Per-zone tint of kit meshes | PARTIAL | `World:220-231`, `World:460-465` | `bush()` ignores its `color` for templates and trees are never tinted, so zone 2 foliage keeps zone 1 colours (skirts only are tinted, `World:440`). Set `SurfaceAppearance.Color` or part `Color` per zone. |
| 35 | 3-5 prop cluster: Hub Archway | MISSING | `Ship:21` (arch removed), `default.project.json` `HubThresholdStrip` | Only a floor strip. Put an arch in the back plane. |
| 36 | 3-5 prop cluster: Dojo mat | PARTIAL | `World:774-781` | A bare mat. Add 3-5 props behind it. |
| 37 | 3-5 prop cluster: Base/Farm plots | PARTIAL | `src/client/Features/BasePlotsView.luau:132-152` | Plank plot and border only. |
| 38 | 3-5 prop cluster: Leaderboards | PARTIAL | `src/server/Features/Leaderboards.luau:110-134` | A flat board, no props. |
| 39 | 3-5 prop cluster: Summon Shrine | STUDIO-ONLY | `src/shared/Config/Economy.json:642-643` | No shrine is built in code; the guide arrow looks for a named object or a fallback point. Check the hub. |
| 40 | 3-5 prop cluster: Mega-Pod Portal | PARTIAL | `World:855-870`, `src/client/Features/MegaPodView.luau:198-206` | Arch and gem, no surrounding cluster. |
| 41 | Lane movement path unobstructed | DONE | `World:2`, `World:1178`, `LaneView:1284-1287` | |
| 42 | Low Graphics hides small clutter | PARTIAL | `World:441`, `World:949-964` | Only skirts and contact shadows are tagged. Tag flowers, pebbles, lantern bars, ferns. |
| 43 | Gentle client wind sway, batched or throttled | DONE | `World:972-986`, `World:1021-1025`, `Theme:159-165` | Template trees do not sway (`World:902`). |
| 44 | Sway has zero per-frame allocations | PARTIAL | `World:1003-1024` | New CFrames every frame for backdrop, mist and up to 150 foliage parts. |
| 45 | Drifting sunlit leaf/spore motes | PARTIAL | `World:104-117`, `World:1096` | Fireflies in zone 1 only. None in hub or zone 2; no leaves. |
| 46 | No grey void or world cutoff from any angle | STUDIO-ONLY | `World:28`, `World:34` | Walk both ends and jump; capture phone and desktop. |
| 47 | Perimeter framing: cliffs, walls, giant roots, treelines | PARTIAL | `World:682-724`, `World:1112-1113` | End cliffs and treeline. No gnarled roots or stone walls. |
| 48 | Painted anime cubemap skybox | STUDIO-ONLY | `ZL:170` | Code only creates a default `Sky` if the place has none. Check `Lighting.Sky` face ids. |
| 49 | 6 skybox faces align | STUDIO-ONLY | | Look up, down and sideways for seams. |
| 50 | 2-3 staggered depth planes behind the lane | DONE | `World:50-63`, `World:509-553` | `Theme:114` `backdropZ` is unused; delete it or read it. |
| 51 | Midground ridges and ruins | PARTIAL | `World:531-540`, `World:660-665` | Ridges, no ruins. |
| 52 | Far painterly mountain peaks | DONE | `World:668-679` | |
| 53 | Floating anime islands | MISSING | | None in code. |
| 54 | Layers tinted toward the horizon haze | DONE | `World:303-321`, `Theme:117` | |
| 55 | Moving clouds, pollen and mist bands across the depth gap | PARTIAL | `World:924-937`, `World:1011-1019`, `ZL:171` | Clouds and 8 mist cards. Pollen only as zone 1 fireflies. |
| 56 | Unified Lighting, never `Lighting.Technology` | DONE | `ZL:147-151`; no `Technology` in `src/` or `default.project.json` | |
| 57 | `LightingStyle = Soft` | STUDIO-ONLY | `docs/gdd/16-map-world.md:47` | Check `Lighting.LightingStyle`. |
| 58 | `PrioritizeLightingQuality = false` | STUDIO-ONLY | `docs/gdd/16-map-world.md:47` | Check in Studio. |
| 59 | `ClockTime` 9.5-10.5 or 15.5-16.5 | PARTIAL | `Zones:34`, `Zones:72`, `Zones:110` | 14.8 / 14.5 / 15.0, all outside. `style-contract.md:22` says 15.6. |
| 60 | Clean `ExposureCompensation` | STUDIO-ONLY | | Never set in code. |
| 61 | Moderate `EnvironmentDiffuseScale` | DONE | `Theme:182`, `ZL:150` | 0.4. |
| 62 | Atmosphere `Density` 0.25-0.36 | DONE | `Zones:31`, `Zones:69`, `Zones:107` | |
| 63 | Atmosphere `Offset` 0.15-0.30 | DONE | `Theme:184`, `ZL:155` | 0.15. |
| 64 | Atmosphere `Color` matches the sky horizon | STUDIO-ONLY | `Zones:29`, `Zones:67`, `Zones:105` | Compare against the skybox. |
| 65 | Atmosphere `Decay` 0.8-1.0 | STUDIO-ONLY | `Zones:30` | `Decay` is a Color3 in Roblox, so the number does not apply. Judge the horizon by eye. |
| 66 | Subtle `Haze` | PARTIAL | `Zones:32`, `Zones:70`, `Zones:108` | 1.4 / 1.2 / 1.8. |
| 67 | `Glare` about 0.2-0.35 | PARTIAL | `Zones:33`, `Zones:71`, `Zones:109` | Hub 0.2, zone 1 0.3, zone 2 0. |
| 68 | `Saturation` +0.12 to +0.18 | PARTIAL | `Zones:35`, `Zones:73`, `Zones:111` | 0.05 / 0.08 / 0.05 (lowered on purpose after screenshots, commit 149a85b). |
| 69 | `Contrast` +0.05 to +0.10 | PARTIAL | `Zones:36`, `Zones:74`, `Zones:112`, `ZL:23`, `ZL:85` | Effective 0.13 / 0.15 / 0.17 because of the +0.05 boost. |
| 70 | Neutral/warm `TintColor` | DONE | `Zones:28`, `Zones:66`, `Zones:104` | Zone 2 is slightly cool. |
| 71 | Bloom `Threshold` 1.2-1.5 | PARTIAL | `Theme:150`, `ZL:161` | 0.9. |
| 72 | Bloom `Intensity` 0.25-0.45, `Size` 18-24 | DONE | `Zones:37`, `Zones:113`, `Theme:152`, `ZL:162` | 0.25-0.3, size 18. `Theme:151` intensity is unused. |
| 73 | SunRays `Intensity` 0.08-0.15 | PARTIAL | `Zones:38`, `Zones:76`, `Zones:114` | 0.06 / 0.06 / 0.05. |
| 74 | SunRays `Spread` 0.6-0.8 | MISSING | `ZL:164` | Never set. |
| 75 | No `DepthOfField` in gameplay | DONE | `ZL:165-169` | |
| 76 | Client tween of Atmosphere, ColorCorrection, OutdoorAmbient across Hub, Z1, Z2 | DONE | `ZL:67-117`, `ZL:177-191` | |
| 77 | Tween also covers the 150 m Deep Marsh step | MISSING | `ZL:42-53` | Same fix as row 14. |
| 78 | Strip scripts, remotes and bloat after every `insert_asset` | STUDIO-ONLY | | Search inserted assets for Script, LocalScript, ModuleScript and remotes. |
| 79 | `script_grep` proves zero foreign scripts | STUDIO-ONLY | | Run it. No recorded result in the repo. |
| 80 | Decor anchored, no collide, touch or query | PARTIAL | `World:163-183`, `LaneView:168-181`, `BasePlotsView.luau:132-152` | Base plots keep default `CanTouch`/`CanQuery` and the plot collides. |
| 81 | Only floor, boundary walls, boss hitbox and front barrier collide | PARTIAL | `default.project.json` walls, `LaneView:1238`, `src/client/Features/MegaPodView.luau:194` | Base plots also collide. |
| 82 | `CastShadow = false` on foliage, vines, parallax, props | PARTIAL | `World:170`, `LaneView:175`, `BasePlotsView.luau:134-152` | Base plot parts still cast. |
| 83 | Shadows kept on hero silhouettes, hub arch/structures, bosses | PARTIAL | `World:170`, `src/client/HeroRig.luau:227` | Hero rigs and hub structures cast none. Check boss mesh in Studio. |
| 84 | `CollisionFidelity` Box or Hull, no Precise | STUDIO-ONLY | | Check every MeshPart in the place. |
| 85 | Textures ≤ 512, particle/beam ≤ 256 | STUDIO-ONLY | | Check uploaded asset sizes. |
| 86 | Reuse identical asset ids | DONE | `World:453`, `LaneView:573-580` | |
| 87 | ≤ 40 active ParticleEmitters | DONE | `Theme:444`, `Ship:38` | 2 measured. |
| 88 | Commit after each wave, atomic commits | PARTIAL | git log: `c8d6757`, `dfc3d60`, `b4cf74f` | Atomic commits exist, but not as the four waves. |
| 89 | Inspect map, lighting and seams by `screen_capture` first | PARTIAL | `docs/designs/style-contract.md:13` | Baseline written down; no captures saved. |
| 90 | Prune props over 4k triangles | STUDIO-ONLY | | Check mesh triangle counts. |
| 91 | Lock an Art-Direction and Zone Lighting table | PARTIAL | `docs/designs/style-contract.md:20-25`, `docs/gdd/16-map-world.md:32-39` | GDD table is stale against `Zones`. |
| 92 | Player, playable hero, base heroes, pets and vines match the new grade | STUDIO-ONLY | | Screenshot each against hub and zone 1 lighting. |
| 93 | Pooled 3-part vine clusters | PARTIAL | `Theme:480-489`, `LaneView:54` | Now 4 blades plus a tip (5 parts). Likely a later art choice; update the prompt or GDD 12. |
| 94 | Ground contact shadows | PARTIAL | `ContactShadows.luau:40`, `ZL:125`, `ZL:136` | Discs are Low-Graphics tagged and Auto means low on touch, so phones get neither discs nor sun shadows. Remove the tag. |
| 95 | Wind sway respects Low Graphics | DONE | `World:958`, `World:969-971` | |
| 96 | Wind sway respects Reduced Motion | MISSING | `World:956-1026` | No `ReducedMotionEnabled` check for sway, parallax or mist. |
| 97 | `rojo build` exit 0 | DONE | run for this audit | |
| 98 | `selene src` 0 errors | DONE | run for this audit | |
| 99 | No legacy `wait`/`spawn`/`delay` | DONE | grep of `src/` for this audit, no matches | |
| 100 | Live playtest: SELFTEST OK, 0 errors/warnings | STUDIO-ONLY | `Ship:14-15` | Passed on an earlier build. Re-run. |
| 101 | 0 failed texture or mesh loads | STUDIO-ONLY | | Read Output during a playtest. |
| 102 | Smooth movement, cutting, jumping, transitions Hub to 150 m+ | STUDIO-ONLY | | Walk it in a playtest. |
| 103 | Captures on phone and desktop: hub, plots, 25 m, 100 m boss, 120 m, 150 m, Low Graphics | MISSING | `Ship:18` mentions two P2 captures only | No saved set for these seven views. |
| 104 | Harsh art critique, fix and rerun until green | MISSING | `Ship:41` | No critique notes for this pass; phone budgets unverified. |
| 105 | Remove leftover staging models | STUDIO-ONLY | | Look through Workspace and ReplicatedStorage. |
| 106 | Report FPS, draw calls, triangles, memory, lighting settings, critique notes | PARTIAL | `Ship:28-39` | FPS, parts and emitters only. |

Not counted above, because the repo cannot show them: the prompt's model routing (Opus lead, Sonnet/Haiku swarm, no Opus subagents, single Studio MCP writer), "read CLAUDE.md first, assume nothing", and "run non-stop".

## Top 10 gaps by player impact

1. **Phones show floating characters** (row 94). Auto low graphics hides the contact discs and turns off shadows.
2. **The ground is flat Part slabs** (rows 21-27). No sculpted banks, cliff sides, hub island or water.
3. **Primitive shapes are still everywhere** (row 29). Ball hills, flowers, rocks and cliffs; ball trees if the templates fail to load.
4. **Zone 2 and Deep Marsh look too little like new places** (rows 13, 14, 34, 77). Mesh foliage is not tinted and 150 m is only a sign.
5. **The hub feels empty** (rows 35-40). No arch, and the mat, boards and plots have no props.
6. **The sky and horizon may read plain** (rows 48, 53). No floating islands; the skybox is unconfirmed.
7. **Colour grade misses the anime punch** (rows 59, 68, 69, 71, 73). Low saturation, high contrast, weak sun rays, mid-afternoon sun.
8. **Shadows and shade are not lavender-blue** (rows 18, 19).
9. **Little ambient life** (rows 45, 55). Motes only in zone 1.
10. **Reduced Motion is ignored by the moving scenery** (row 96).
