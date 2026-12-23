# Prompt audit p08: asset curation and visual cohesion

**Verdict:** Not done: the code covers part of the grounding and depth work, but the asset audit, material unification and cohesion report never happened. 99 requirements: 27 DONE, 18 PARTIAL, 27 MISSING, 27 STUDIO-ONLY.

Audited on 2026-12-23 from the repo only; Studio was not opened. Checks run for this audit: `rojo build` ok, `selene src` 0 errors and 0 warnings, legacy `wait`/`spawn`/`delay` grep 0 matches, `econ_sim.py --test` ok, `--parity` ok with no file change, `rojo --version` 7.8.1.

Paths: `World`, `Theme`, `ZoneLighting`, `LaneView`, `HeroRig`, `PerfProbe` are in `src/client/`; `ContactShadows`, `PetsView`, `BasePlotsView` are in `src/client/Features/`; `HeroMorph` is in `src/server/Features/`; `Zones` is `src/shared/Config/Zones.luau`.

| # | Requirement (short) | Status | Evidence | Gap / what to do |
|---|---|---|---|---|
| **Execution mode** | | | | |
| 1 | Read CLAUDE.md, GDD, art and optimization docs, `src/`, open place first | STUDIO-ONLY | | A run-time habit; the repo cannot show it. |
| 2 | Run Waves 1 to 4 without pausing, commit after each | PARTIAL | commits c8d6757, dfc3d60 (git log) | Cohesion work landed as two worker commits; no wave-by-wave commits. |
| 3 | Opus lead as art director with a Lookdev gate and side-by-side critique | MISSING | | No critique record or gate. |
| 4 | Studio MCP writes serialized, one writer | PARTIAL | `.conductor/project.md` (one task drives Studio) | Rule exists as process text only. |
| 5 | Never spawn Opus subagents | STUDIO-ONLY | | Session behaviour; not checkable here. |
| 6 | Route materials, seams, depth, zone transitions to Sonnet | PARTIAL | commits c8d6757, dfc3d60 labelled "Sonnet worker" | Seams and depth done that way; no material work happened. |
| 7 | Route pack hunting, asset audit sheets, script scrubbing, texture checks, doc sync to Haiku | MISSING | | No asset audit sheet or scrub log. |
| 8 | Edit `.luau` only in `src/` | DONE | `default.project.json:190-201` | |
| 9 | Studio MCP only for assets, materials, lighting, seams, tests, captures | PARTIAL | `docs/process/studio-ops.md:11-18`, `CLAUDE.md:3` | Scripts are protected; the rest of the allowed list is not written down. |
| **Zero regressions** | | | | |
| 10 | Keep core gameplay | STUDIO-ONLY | static checks above | Play one delve and bank. |
| 11 | Keep playable anime heroes | DONE | `HeroMorph:277-288` | |
| 12 | Keep Base plots | DONE | `BasePlotsView:100-108` | |
| 13 | Keep 6 pets | DONE | `src/shared/Config/Pets.luau:12-19` | |
| 14 | Keep anti-cheat | DONE | `src/server/Security/RemoteGuard.luau:146` | |
| 15 | Zero foreign scripts (`script_grep` = 0) | STUDIO-ONLY | | Run `script_grep` over Workspace and ReplicatedStorage.Assets. |
| 16 | No hot-loop `Instance.new`/`Destroy` | DONE | `src/client/Pools.luau:9-18`, `LaneView:170-200`, `ContactShadows:50` | |
| 17 | Mobile frame time ≤ 16.67 ms | PARTIAL | `docs/ship-readiness.md:32,41`; `src/shared/Config/Economy.json:596` | Desktop p95 17.8 and p99 18.2 ms; phone unverified; the in-game probe budgets 20 ms. |
| 18 | ≤ 300 lane draw calls | STUDIO-ONLY | target only, `docs/gdd/12-art-style.md:37` | Read SceneDrawcallCount in a lane run. |
| 19 | ≤ 200k triangles | STUDIO-ONLY | target only, `docs/gdd/12-art-style.md:38` | Read the triangle count in a lane run. |
| 20 | ≤ 800 MB memory | STUDIO-ONLY | `PerfProbe:140` reports memory | No 800 MB limit is checked; read it on a phone. |
| **Law 1: benchmark** | | | | |
| 21 | Lineup with 1 exemplar hero, tree, rock, terrain patch under game light | MISSING | | Build it. |
| 22 | Judge every asset against that exemplar only | MISSING | | No exemplar chosen. |
| 23 | Delete the lineup before Wave 4 ends | STUDIO-ONLY | | None recorded; search Workspace for leftovers. |
| **Law 2: one family** | | | | |
| 24 | Assets from the same stylized creator families | STUDIO-ONLY | | Compare `Assets.Heroes`, `Pets`, `Trees`, `Bosses`, `Weapons`, `VFX`. |
| 25 | Reject photorealistic, over-dense, blocky or mismatched meshes | STUDIO-ONLY | boss box art replaced: `LaneView:566-585` | Other assets need an eye check. |
| **Law 3: matte** | | | | |
| 26 | Organic world assets matte (terrain, leaves, bark, stone, wood, cloth) | PARTIAL | `World:207-217,1218-1232`; `default.project.json:52-93` | World dressing is matte. The three Map skirts stay `SmoothPlastic` and their front face (z = 10) is ahead of the grass (z = 8). |
| 27 | Strip glossy plastic on every asset | PARTIAL | `World:212-216`; `HeroRig:229`; `LaneView:208` | `matte()` covers only tree and bush meshes. Squad rigs and hazard pieces are `SmoothPlastic`; pets, morph parts and boss are untouched. |
| 28 | Remove heavy photoreal NormalMaps | MISSING | no `SurfaceAppearance` handling in `src/` | Inspect each MeshPart in the place. |
| 29 | Metallic shine only on true metal | STUDIO-ONLY | | Check weapons, armour trim, pet meshes. |
| **Law 4: texel density** | | | | |
| 30 | MaterialVariant override for Grass, LeafyGrass, Rock, Slate, WoodPlanks, Ground | MISSING | none in `src/` or `default.project.json` | Check MaterialService in the place in case one was made by hand. |
| 31 | TerrainDetail Top/Side/Bottom family | MISSING | | World is Parts, not Terrain, so this matters only if terrain is added. |
| 32 | Locked StudsPerTile per material class | MISSING | | Set with the variants. |
| 33 | `Organic` for terrain/stone/moss, `Regular` for planks/bricks | MISSING | | Set with the variants. |
| 34 | Textures ≤ 256 px small props and VFX | STUDIO-ONLY | | No texture audit. |
| 35 | Textures ≤ 512 px medium props and terrain | STUDIO-ONLY | | Same. |
| 36 | Textures ≤ 1024 px hero and large structures | STUDIO-ONLY | | Same. |
| **Law 5: palette** | | | | |
| 37 | Reject textures with baked black directional shadows | STUDIO-ONLY | | Eye check in the lineup. |
| 38 | Tint off-tone meshes with `SurfaceAppearance.Color` or shared variants | MISSING | only boss `MeshPart.Color` when untextured, `LaneView:612-616` | |
| 39 | Every prop, tree, rock, structure, pet, hero in the zone's colour family | PARTIAL | `Zones:13-24,52-62,90-100`; `World:220-232,452-465` | Part art uses zone tones. Tree and bush meshes keep their own colour (`bush()` ignores its `color` argument), so Thornmarsh gets Rootwild foliage when templates load. |
| 40 | Rojo ≥ 7.4.4 | DONE | `.conductor/project.md:1`; `rojo --version` 7.8.1 | |
| **Law 6: three depths** | | | | |
| 41 | Foreground: crisp silhouettes, top contrast, accent glow | DONE | `LaneView:448-453` neon tips; `Zones:49` | Confirm by capture. |
| 42 | Midground: warm matte, medium contrast | DONE | `World:652-658,767-872`; `Theme:119-120` | |
| 43 | Background: lower saturation | DONE | `World:53,304-321` | |
| 44 | Background: softer contrast, tinted toward `Atmosphere.Color` | DONE | `World:290-321`; `Theme:117` | |
| 45 | Parallax cliffs pushed toward atmosphere | PARTIAL | `World:694,720-723` | End cliffs do not scroll; `CliffRock` has no haze, mounds only 0.08. |
| 46 | Distant ruins and floating islands | MISSING | | None exist. |
| 47 | Skybox horizon band aligned with atmosphere | PARTIAL | `ZoneLighting:170` | Only ensures a default `Sky`; no skybox chosen or tinted. |
| 48 | Backgrounds melt into sky with no hard cutoff | STUDIO-ONLY | `World:542-551` hedge rows | Capture the horizon at several zooms. |
| **Law 7: grounding** | | | | |
| 49 | Sink trunks, rocks, pillars, arches, props 0.5 to 1 stud | PARTIAL | `Theme:124`; `World:450,559,759,786,859` | Bank hut body and door sit flush at y = 0 (`World:839,850`). |
| 50 | Skirts at every base | PARTIAL | `World:603-605,655-657` | Only lane trees and some rocks. None on hut, lamps, portal, gate pillars, signs, posts, cliff trees or far stretch. |
| 51 | 2 to 3 instances per skirt | DONE | `Theme:126`; `World:433` (2) | |
| 52 | Grass tufts and pebbles | DONE | `World:437-439` | |
| 53 | Moss patches and root collars | MISSING | | Only tuft and pebble. |
| 54 | Skirts tinted to terrain albedo | DONE | `World:432,440`; `Theme:130` | |
| 55 | Contact shadow under playable heroes | DONE | `ContactShadows:87-96` | |
| 56 | Contact shadow under Base-plot heroes | DONE | `BasePlotsView:107` | |
| 57 | Contact shadow under following pets | DONE | `PetsView:120-121` | |
| 58 | Shadows subtle and soft decals | PARTIAL | `ContactShadows:28-42`; `Theme:190-199` | Hard-edged 60% transparent cylinder, not a soft decal; the Dojo mat covers it (`ContactShadows:21`). Squad companions get none. |
| 59 | Props, doors, trunks, weapons to scale with a 5 to 6 stud hero | STUDIO-ONLY | `Theme:132` door 7 studs, `World:1215` | Stand the hero by each asset. |
| **Wave 1** | | | | |
| 60 | Baseline captures, phone and desktop: Hub, plots, Zone 1, Zone 2, Deep Marsh, background, heroes, pets | MISSING | no capture files in repo | |
| 61 | 6-point scorecard for every asset (style/poly, matte/normal, texel, colour, scale/ground, scripts) | MISSING | | |
| 62 | Outlier list marked RE-TINT, RE-MATERIAL, RESCALE/GROUND, REPLACE | MISSING | | |
| 63 | Commit Wave 1 | MISSING | git log | |
| **Wave 2** | | | | |
| 64 | Configure MaterialService overrides with locked scale and pattern | MISSING | | Same as 30 to 33. |
| 65 | Source replacements for rejected outliers from the same family | MISSING | | No outlier list to work from. |
| 66 | Strip all scripts and remotes from inserted assets | STUDIO-ONLY | `HeroMorph:164-168` drops joints and nested parts only | Run `script_grep`. |
| 67 | Verify each replacement in the lineup | MISSING | | |
| 68 | Unify mesh scale to the playable hero | STUDIO-ONLY | `World:454` scales trees only | Check pets and boss. |
| 69 | `CollisionFidelity` Box/Hull on foliage and small props | STUDIO-ONLY | `World:208-210` turns collision off | Set the property in the place; scripts cannot. |
| 70 | `CastShadow = false` on foliage and small props | DONE | `World:170,211`; `LaneView:175,192`; `PetsView:72` | |
| 71 | Commit Wave 2 | MISSING | git log | |
| **Wave 3** | | | | |
| 72 | Map-wide grounding pass | PARTIAL | `World:429-444,597-658` | See 49 and 50. |
| 73 | Skirts tagged for Low Graphics culling | DONE | `World:441,949-964` | |
| 74 | Hub `Atmosphere` Color, Density, Offset, Haze, Glare | DONE | `ZoneLighting:75-81,155`; `Zones:29-33` | |
| 75 | `LightingStyle = Soft` | STUDIO-ONLY | nothing in `src/` or project sets it | Check Lighting in the place. |
| 76 | Lavender-blue `OutdoorAmbient` | PARTIAL | `Zones:27,65,103` | Only Zone 2 is lavender-blue; Hub is tan `#C0B49C`, Zone 1 green `#A2C49A`. |
| 77 | ColorCorrection and Bloom tuned | DONE | `ZoneLighting:82-87,157-162`; `Zones:35-37` | `Theme:144-152,178-185` holds some unread values. |
| 78 | Seamless Hub to Zone 1 to Zone 2 transitions | DONE | `ZoneLighting:105-117,185-189`; `World:265-279` | |
| 79 | 150 m Deep Marsh fused into the same look | PARTIAL | `World:20,728-731`; `ZoneLighting:46-51` | It is a sign inside Zone 2; no look of its own. |
| 80 | Delete lineup after all assets pass | STUDIO-ONLY | | Same as 23. |
| 81 | Commit Wave 3 | PARTIAL | commit c8d6757 | Not labelled or gated as a wave. |
| **Wave 4** | | | | |
| 82 | `rojo build` exit 0 | DONE | run for this audit; `default.project.json:1` | |
| 83 | `selene src` 0 errors | DONE | run for this audit; `selene.toml:1` | |
| 84 | Legacy `wait`/`spawn`/`delay` grep 0 | DONE | run for this audit over `src/` (ProfileStore excluded) | |
| 85 | Studio `script_grep` backdoor scan 0 | STUDIO-ONLY | | Same as 15. |
| 86 | `econ_sim.py --test` passes | DONE | run for this audit; `tools/econ_sim.py:1` | |
| 87 | `econ_sim.py --parity` passes | DONE | run for this audit; `src/shared/Config/Parity.json:1` | |
| 88 | Playtest: `SELFTEST OK` | STUDIO-ONLY | claimed `docs/ship-readiness.md:23`, not re-run | |
| 89 | Playtest: 0 console errors or warnings | STUDIO-ONLY | claimed `docs/ship-readiness.md:24`, not re-run | |
| 90 | 0 failed texture or mesh loads | STUDIO-ONLY | | Check Output in a playtest. |
| 91 | Perf budgets verified | STUDIO-ONLY | | Same as 17 to 20. |
| 92 | Final captures: Hub and plots, hero and pet close-up, 25 m, 100 m boss, 120 m, 150 m, horizon; phone and desktop | MISSING | no capture files in repo | |
| 93 | Adversarial "asset flip" test, fix and re-run until clean | PARTIAL | `Zones:35` cites one screenshot critique | One saturation fix, no full pass. |
| 94 | Sync docs | MISSING | `docs/ship-readiness.md:28-36` has no cohesion entry | |
| 95 | Commit Wave 4 | MISSING | git log | |
| 96 | Cohesion and Asset Blending Report: replaced/re-tinted list | MISSING | | |
| 97 | Report: locked MaterialVariant, StudsPerTile, palette table | MISSING | | |
| 98 | Report: screenshot critique notes | MISSING | | |
| 99 | Report: verified mobile perf readings | MISSING | | |

## Top 10 gaps by player impact

Items 1 and 2 are read from code and geometry; confirm both with one capture.

1. **Zone 2 foliage looks like Zone 1** (39). Pass the zone colour to the bush and tree meshes in `World.bush` and `World.buildTree`.
2. **Flat plastic slabs below the lane** (26). Make `HubSkirt`, `Zone1Skirt`, `Zone2Skirt` matte in `default.project.json`.
3. **Default Roblox textures everywhere** (30 to 33). Add one stylized MaterialVariant set with fixed StudsPerTile.
4. **Mixed finishes on characters and pets** (27, 28, 38). Normalize squad rigs, hero templates, pets and boss to the same matte look and palette.
5. **Hub structures look placed on top** (49, 50). Sink the hut and add skirts to hut, lamps, portal, signs and gate pillars.
6. **Stock sky and uneven ambient** (47, 75, 76). Pick a skybox that matches the atmosphere, set Soft lighting, align OutdoorAmbient.
7. **Deep Marsh is just a sign** (79). Give 150 m its own tint or landmark.
8. **Hard round shadows** (58). Use a soft-edged decal, show it on the Dojo mat, add it to squad companions.
9. **Phone smoothness unknown** (17 to 20). Measure on a low-end phone; desktop p95 is already above 16.67 ms.
10. **Thin far background** (45, 46). Haze the end cliffs; add distant ruins or islands only if captures still look empty.

Note: the last lines of `docs/review/prompts/p08.md` (after the closing paste tag) are a leftover chat fragment, not part of the prompt, and were not counted.
