# 16 · Map, Camera, Lighting and Zone Art

Part of the [GDD master](00-master.md). Sources: [map-terrain-2026-12.md](../research/map-terrain-2026-12.md), [camera-2026-12.md](../research/camera-2026-12.md), [lighting-2026-12.md](../research/lighting-2026-12.md), [zone-art-2026-12.md](../research/zone-art-2026-12.md). Gameplay numbers live in `src/shared/Config/Economy.json`; zone palettes live in `src/shared/Config/Zones.luau`; camera, backdrop and lighting tunables move to `Theme.world` in `src/client/Theme.luau` (M2).

## Fixes from the Galaxy A06 baseline

On a `705x338` Galaxy A06 viewport, the current `default.project.json` map (`HubFloor` `60x2x16` at `[-30, -1, 0]`, `LaneFloor` `400x2x16` at `[200, -1, 0]`, `Transparency = 1` `HubBackWall` at `x = -60.5` studs, `HubSpawn` at `[-20, 0.1, 0]`) leaves the lower half of the screen as empty sky below a thin floor strip, has no backdrop, and hides the hub edges.

- **Ground fill below the lane:** Extrude a non-colliding earth skirt (`y = -48..0` studs **[TUNE]**, `z = -6..+10` studs **[TUNE]**, `SmoothPlastic`, `Anchored = true`, `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, `CastShadow = false`) beneath the `y = -2..0` colliding floor slab ([zone-art](../research/zone-art-2026-12.md), [BasePart API](https://create.roblox.com/docs/reference/engine/classes/BasePart)). This covers the `~41%` lower sky gap under the current `FOV = 70°` camera and the `~18%` (`4.0` studs, or `~7.5` studs on `9:16`) below `y = 0` after the M2 camera framing fix.
- **Parallax backdrop:** Place 2 to 3 opaque `SmoothPlastic` `Part` layers behind the `z = 0` lane at negative `z` (`z = -20`, `-45`, `-80` studs **[TUNE]**, `Theme.world.backdropZ`), all `CastShadow = false`, `CanCollide = false`, `CanTouch = false`, `CanQuery = false`. Add a `Sky` cubemap with a dark `SkyboxDn` for the infinite far layer ([Skybox docs](https://create.roblox.com/docs/environment/skybox)). Perspective projection gives parallax at zero script cost ([DevForum](https://devforum.roblox.com/t/parallax-effect-on-parts/398495)). Never use `ViewportFrame` backgrounds (`~71%` higher CPU/GPU time, [DevForum](https://devforum.roblox.com/t/a-comparison-of-client-memory-and-cpugpu-time-with-workspace-and-viewportframe/1900605)) or stacked transparent fog planes (mobile overdraw, [Perf docs](https://create.roblox.com/docs/performance-optimization/improve)).
- **Lane side bounds:** Keep invisible `CanCollide = true` wall `Part`s along both `z` edges (`z = ±8` studs) and past the final zone (`x = 2000` studs). Pair them with the `PlaneConstraint` at `z = 0`, the server `serverX` clamp ([02](02-combat-math.md)), and `Workspace.FallenPartsDestroyHeight = -500` plus a server `y` check as the backstop ([FallenPartsDestroyHeight docs](https://create.roblox.com/docs/reference/engine/classes/Workspace/FallenPartsDestroyHeight)).

## Hub dressing and depth markers

The hub spans `x = -15..0 m` (`-60..0` studs), with `HubSpawn` at `-5 m` (`-20` studs).

| Element | Position (`m` / `studs`) | Rule |
|---|---|---|
| Hub back wall | `-15.125 m` / `-60.5` | Replace `Transparency = 1` on `HubBackWall` with a visible jungle rock/timber wall (`SmoothPlastic`). |
| Mega-Pod portal | `-10 m` / `-40` | Glowing archway at `z = -5` with `0.5 s` touch debounce when the event is active ([09](09-tech-architecture.md)). |
| Dojo mat | `-8 m` / `-32` | Flat timber/moss pad where idle Dojo heroes stand ([01](01-core-loop.md)). |
| Leaderboard spots | `-12..-7 m` / `-48..-28` | Two `SurfaceGui` boards on the `z = -7` back wall (Deepest Depth, Top Rebirths), `CastShadow = false`; refreshed every `5 min` via `OrderedDataStore` in M4 ([01](01-core-loop.md)). |
| Bank pad | `-2..0 m` / `-8..0` | Visible wood/gold floor mat so players see where the bag banks (`x <= 0`). |
| Hub edge threshold | `0 m` / `0` | Glowing vine archway and threshold strip marking where the first vine begins ([01](01-core-loop.md)). |
| `10 m` tick posts | every `10 m` / `40` | Small `1`-Part wooden depth posts at `z = -7` (`UNVERIFIED` practice). |
| `25 m` milestone signs | every `25 m` / `100` | Larger `SurfaceGui` depth signs at `z = -7`, `CastShadow = false` (`UNVERIFIED` practice); `150 m` also carries the Zone 2 "Deep Marsh" landmark ([01](01-core-loop.md)). |

## Zone palettes, gates and neon readability

Each zone is `100 m` (`400` studs). Hub, Zone 1 and Zone 2 colours match [12](12-art-style.md) and `Config/Zones.luau`; Zones 3 to 5 come from [zone-art](../research/zone-art-2026-12.md) (**[TUNE]**, `UNVERIFIED`).

| Zone | Range (`m` / `studs`) | Ground / Skirt | Vines / Neon tip | Backdrop (near / far) | Atmosphere (Color / Decay) |
|---|---|---|---|---|---|
| Hub | `-15..0 m` / `-60..0` | `#8B5A2B` / `#5C3B24` | `#5E8C31` / `#FFC83D` | `#FF9A5A` / `#6B4C9A` | `#A8E6CF` / `#4E9A7E` |
| 1 Rootwild | `0..100 m` / `0..400` | `#3FA34D` / `#5C3B24` | `#FF8A1F` / `#FFB020` | `#1F4D2B` / `#2E6B3A` | `#A8E6CF` / `#4E9A7E` |
| 2 Thornmarsh | `100..200 m` / `400..800` | `#3C2F5C` / `#2E2A23` | `#1F7A7A` / `#E0349B` | `#4A6A8A` / `#7A93B0` | `#7EA896` / `#3B544B` |
| 3 Sporehollow | `200..300 m` / `800..1200` | `#4A3266` / `#241736` | `#6A359C` / `#FF3EF2` | `#33204D` / `#1C1030` | `#5A2D82` / `#23113D` |
| 4 Mosswreck | `300..400 m` / `1200..1600` | `#6F7D6A` / `#3E453D` | `#3B6E4C` / `#38F2FF` | `#4E594F` / `#323C3B` | `#9EC2B8` / `#546E6E` |
| 5 Emberbark | `400..500 m` / `1600..2000` | `#332524` / `#1C1212` | `#591D16` / `#FF6A00` | `#42201C` / `#261110` | `#B83B1D` / `#3D140E` |

- **100 m gates:** Place a 6 to 8 `Part` **[TARGET]** boss archway at `x = 400, 800, 1200, 1600` and `2000` studs (`y = 0..26` studs **[TUNE]**, opening `y = 0..22` studs **[TUNE]** so `7.2`-stud jumps clear cleanly, `Neon` threshold strip in the next zone's accent). Only the boss archway and hub archway cast shadows ([15](15-optimization.md)). At `x = 2000` studs, a physical "coming soon" barrier closes the lane out of heavy `Atmosphere` fog.
- **Neon readability:** Roblox disables `BloomEffect` below graphics quality 6 ([DevForum](https://devforum.roblox.com/t/post-processing-effects/25023)), rendering `Neon` as flat unlit blocks on low-end phones. Keep `Neon` vine tips at HSV Value `0.85..0.95` (never pure white) so tips remain distinct without bloom.
- **Hazard contrast:** Rolling thorn waves (`2.5` studs high) and hanging thorns (`7` studs high, `0.2` studs below the `7.2`-stud jump peak) use high-contrast colours against each zone (`#FF3755` crimson in Rootwild, `#FF821E` amber in Thornmarsh, `#FFE12D` gold in Sporehollow, `#FF4646` coral in Mosswreck, `#3CE1FF` electric cyan in Emberbark so thorns never blend into orange firelight; `UNVERIFIED`).

## Client lighting (zero-hitch)

Studio sets `Lighting.LightingStyle = Soft` and `Lighting.PrioritizeLightingQuality = false` by hand, never from a script ([15](15-optimization.md), [Unified Lighting](https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512)). Lock `ClockTime = 14.5`, `Brightness = 2.2`, `GlobalShadows = true`, `EnvironmentDiffuseScale = 0.4`, `EnvironmentSpecularScale = 0.1` (all **ASSUMED** starting values, **[TUNE]**) with no day-night cycle ([Lighting docs](https://create.roblox.com/docs/environment/lighting)).

- **Atmosphere:** Use one `Atmosphere` (`StartDistance = 30` **[TUNE]**, `Theme.world.atmoStartStuds`), keeping the `z = 0` lane crisp while softening `z = -45..-80` silhouettes ([StartDistance announcement](https://devforum.roblox.com/t/atmosphere-fog-can-now-start-away-from-the-camera/5025106)). Set `Density = 0.25..0.35`, `Offset = 0..0.25` (**[TUNE]**), and static `Haze`.
- **Post-processing:** Use one `ColorCorrectionEffect` (`Saturation = 0.2`, `Contrast = 0.08`, `Brightness = 0.02`, **[TUNE]** `Theme.world.ccBase`) as the main mobile mood tool, plus one `BloomEffect` (`Threshold = 1.0`, `Intensity = 0.4`, `Size = 18`, **[TUNE]** `Theme.world.bloom`).
- **X-driven tweening:** A client `LocalScript` polls `HumanoidRootPart.Position.X` every `0.2 s` (`Theme.world.zonePollS`), cancels any active tween, and tweens `Lighting.Ambient`, `Lighting.OutdoorAmbient`, `ColorCorrectionEffect.TintColor`, `Atmosphere.Color`, `Atmosphere.Decay` and `Atmosphere.Density` over `0.6 s` (`Theme.world.zoneTweenS`). Never tween `ClockTime` or `Atmosphere.Haze` ([DevForum](https://devforum.roblox.com/t/choppy-rendering-when-tweening-properties-of-lighting-and-other-lighting-instances/4525441)).

## Camera framing (perspective only)

Orthographic projection is Studio-only Beta and cannot ship in published places ([DevForum](https://devforum.roblox.com/t/be-part-of-what%E2%80%99s-next-for-2d-on-roblox/5022211)). Use `CameraType = Enum.CameraType.Scriptable` in perspective projection at `BindToRenderStep("SideCamera", Enum.RenderPriority.Camera.Value + 1)` with exponential smoothing `1 - math.exp(-rate * math.min(dt, 0.05))` ([BindToRenderStep docs](https://create.roblox.com/docs/reference/engine/classes/RunService/BindToRenderStep)).

- **Distance, FOV and lead:** `Economy.json` `camera.depth_studs` starts at `24` studs and `camera.lead_studs` at `6` studs (**[TUNE]**; `camera-2026-12.md` notes `36` / `10` as a wider alternative if needed). Visible vertical span is `H = 2 * D * tan(FOV / 2)` ([FieldOfView docs](https://create.roblox.com/docs/reference/engine/classes/Camera/FieldOfView)): at `D = 24` and `FOV = 70°` (default), `H = 33.6` studs; lowering `FOV` to `50°` **[TUNE]** (`Theme.world.cameraFovDeg`) gives `H = 22.4` studs (`5.6 m`) vertically and `46.7` studs (`11.7 m`) horizontally on `705x338` (`aspect = 2.086`, showing `~29.3` studs ahead with `+6` lead). Avoid `FOV = 1` far-camera hacks that trigger low-graphics culling ([DevForum](https://devforum.roblox.com/t/part-flickering-with-my-custom-camera/2002674)).
- **Floor position and jump deadzone:** Aim `focusY = groundY + (0.5 - floorBottomFrac) * H` (`Theme.world.floorBottomFrac = 0.18` **[TUNE]**, so about `7.2` studs at `H = 22.4`) instead of `rootPosition.Y`, placing `y = 0` at `~18%` from the bottom of the screen so the `y = -48..0` ground skirt fills the lower strip (`~4.0` studs below `y = 0` when grounded). Hold `targetY` steady during normal `7.2`-stud jumps and pan up only when `rootPosition.Y > 11` studs (`Theme.world.jumpDeadzoneY`: standing root `3` (`standing_root_y_studs`) + jump `7.2` + `0.8` margin, so a normal jump peaking at `10.2` never pans).
- **Aspect ratios:** Under `Enum.FieldOfViewMode.Vertical`, narrow screens shrink horizontal view (`4:3` landscape has `aspect = 1.333 >= 1.25`, so it keeps `D = 24` and shows `29.9` studs). When `aspect < 1.25` (such as `3:4` portrait iPad or `9:16` portrait phone), scale `effectiveDepth = depth_studs * math.clamp(1.25 / aspect, 1, 1.85)` (`Theme.world.narrowAspectRef`, `Theme.world.narrowAspectMaxScale`). That yields `D = 40.0` (`28.0` studs wide, `~20.0` ahead) at `3:4`, and `D = 44.4` (`~23.3` studs wide, `~17.6` ahead; `~19.9` wide on `338x705` portrait) at `9:16` (`UNVERIFIED`). If portrait playtests show `~17.6` studs ahead is too tight for thorn waves, raise `narrowAspectMaxScale` or test `Enum.FieldOfViewMode.MaxAxis`.

## Tunables (Config keys)

| Key | Location | Starting value | Tag |
|---|---|---|---|
| `camera.depth_studs` | `Economy.json` | `24` | **[TUNE]** |
| `camera.lead_studs` | `Economy.json` | `6` | **[TUNE]** |
| `Theme.world.cameraFovDeg` | `Theme.luau` (M2) | `50` | **[TUNE]** |
| `Theme.world.floorBottomFrac` | `Theme.luau` (M2) | `0.18` | **[TUNE]** |
| `Theme.world.jumpDeadzoneY` | `Theme.luau` (M2) | `11` | **[TUNE]** |
| `Theme.world.narrowAspectRef` | `Theme.luau` (M2) | `1.25` | **[TUNE]** |
| `Theme.world.narrowAspectMaxScale` | `Theme.luau` (M2) | `1.85` | **[TUNE]** |
| `Theme.world.backdropZ` | `Theme.luau` (M2) | `{-20, -45, -80}` | **[TUNE]** |
| `Theme.world.atmoStartStuds` | `Theme.luau` (M2) | `30` | **[TUNE]** |
| `Theme.world.zonePollS` | `Theme.luau` (M2) | `0.2` | **[TUNE]** |
| `Theme.world.zoneTweenS` | `Theme.luau` (M2) | `0.6` | **[TUNE]** |

## Mobile budgets and build order

All scene work stays inside the [15 · Optimization](15-optimization.md) budgets: `<= 300` draw calls in the lane (`<= 150` UI **[TARGET]**), `<= 500` Parts in the lane **[TARGET]**, `<= 200,000` triangles on screen ([12](12-art-style.md) **[TARGET]**), `<= 800 MB` client memory **[TARGET]**, `<= 16.7 ms` (`60 FPS`) on the Galaxy A06 **[TARGET]**.

- **Static set-dressing cap:** Keep static backdrop, skirt and gate dressing at `<= 100` `Part`s across Zones 1 to 5 (about `20` per zone) **[TARGET]**. Lane budget math (`<= 500`, [15](15-optimization.md)): `100` dressing + `120` pooled vine `Part`s + up to `240` hero-rig `Part`s (`12` lead-hero proxies x `<= 20` Parts, [12](12-art-style.md); squad followers of other players hidden by `Settings.hideOtherHeroes` / `lowGfx`) = `460`, leaving `~40` for the boss and Mega-Pod. If that is too tight, merge backdrop silhouettes into fewer, larger `Part`s before cutting rigs.
- **Texture and material reuse:** Use `SmoothPlastic` and `Neon` with identical asset IDs so Roblox batches repeated backdrop silhouettes into single draw calls ([Perf docs](https://create.roblox.com/docs/performance-optimization/improve)). Keep any `SurfaceGui` textures `<= 512x512` ([15](15-optimization.md)).
- **Vertical 9:16 clip framing:** Keep boss gates (`y = 0..22` studs) and `7.2`-stud jump arcs inside the center `60%` band so Shorts/TikTok overlays at the top and bottom `20%` do not cover the action (`UNVERIFIED`).

| Milestone | Map, camera, lighting and zone-art deliverables |
|---|---|
| **M1** | `HubFloor`, `LaneFloor`, `PlaneConstraint` (`z = 0`), `Camera.luau` (`depth_studs = 24`, `lead_studs = 6`), Studio `LightingStyle = Soft` + `PrioritizeLightingQuality = false`. |
| **M2** | Ground skirt (`y = -48..0`), 2 to 3 `-z` parallax layers, visible hub back wall and `x = 0` archway, bank pad, Dojo mat, `10 m` and `25 m` markers (`150 m` Deep Marsh landmark), `Camera.luau` FOV/floor-framing/aspect fix, Zones 1 to 2 palettes, `100 m` and `200 m` gates, client `x`-driven lighting tween. |
| **M3** | Zone 3 (Sporehollow) palette, ceiling blocks, `300 m` gate, hub leaderboard board frames, `12`-player mobile budget check on phone. |
| **M4** | `OrderedDataStore` `5 min` refresh wired into the two hub leaderboards ([01](01-core-loop.md)). |
| **M5** | Zones 4 to 5 (Mosswreck, Emberbark) palettes and `400 m` / `500 m` gates, Mega-Pod portal dressing at `x = -10 m`, `500 m` end barrier + heavy fog. |

## Overrides (research vs GDD)

| Topic | Research proposal | GDD rule kept | Reason |
|---|---|---|---|
| Backdrop `z` sign | `zone-art-2026-12.md` puts layers at `z = +18..+90` | Negative `z` (`-20..-80`) | `Camera.luau` sits at `+z` looking toward `z = 0`; `+18..+90` would be behind the camera. |
| Zones 1 to 2 hexes | `zone-art-2026-12.md` uses `#4BA83B` / `#3E593C` | [12](12-art-style.md) & `Zones.luau` (`#3FA34D` / `#3C2F5C`) | Keeps existing art spec and `Zones.luau` consistent. |
| Ground tech | `map-terrain-2026-12.md` suggests `Terrain` + `SetMaterialSlot` | `Part`s only ([12](12-art-style.md), [15](15-optimization.md)) | No Terrain voxel memory; `Part`s batch cleanly under `<= 500` lane parts. |
| Budgets | `map-terrain-2026-12.md` uses `500` draws / `10k` place parts | `<= 300` lane draws / `<= 500` lane parts ([15](15-optimization.md)) | Tighter GDD 15 targets protect the `2 GB` Galaxy A06. |
| Camera framing | `camera-2026-12.md` recommends FOV `40` / depth `36` / lead `10` | `Economy.json` depth `24` / lead `6` kept; FOV `50` **[TUNE]** | Keeps the M1 camera that passed Studio tests; FOV `50` at depth `24` gives a similar `22.4`-stud vertical span. `36` / `10` stays the fallback if playtests show too little lane ahead. |
| Zone trigger | `map-terrain-2026-12.md` fires a server `RemoteEvent` | Client polls `HumanoidRootPart.Position.X` ([lighting](../research/lighting-2026-12.md)) | Zero network traffic and instant response for 12 independent players. |
