# Zone visual identity and mobile backdrop research

Research for *Slash the Jungle* (Roblox 2.5D side-view delve-and-retreat incremental). The game runs on low-end Android phones such as the Samsung Galaxy A06 (landscape viewport `705x338`) at 60 FPS with `StreamingEnabled = false`, `Lighting.LightingStyle = Soft`, `Lighting.PrioritizeLightingQuality = false`, a `Scriptable` perspective side camera, and a 1-D `PlaneConstraint` play lane at `z = 0` (`1 m = 4 studs`).

## 1. Solving the empty lower screen and missing backdrop

On a `705x338` landscape phone screen with a perspective `Scriptable` camera looking along `+z`, a thin floor slab at `y = 0` leaves the bottom half of the viewport showing empty skybox below the horizon. Because `StreamingEnabled` is `false` ([Roblox Performance Optimization](https://create.roblox.com/docs/performance-optimization)), every static backdrop part stays in memory for all 12 players across the `-15..500 m` (`-60..2000 studs`) track, so the fix must use large, low-part-count primitives rather than dense detail.

- **Deep ground skirt (`y = -48..0 studs`)**: Extrude the floor downward into a solid foreground cross-section (`z = -6..+10`) plus a stepped rock/root under-layer (`y = -48..-4`). In a perspective side camera, this fills the bottom 45% to 50% of the `705x338` frame and hides the lower skybox completely. [UNVERIFIED: exact 45-50% screen coverage depends on camera FOV and `z` offset]
- **Two-plane `z` backdrop (`z = +18..+28` near, `z = +55..+90` far)**: Place large `SmoothPlastic` silhouette blocks behind the `z = 0` lane. Perspective foreshortening creates natural parallax as the player runs `+x` without needing `RenderStepped` CFrame updates on background models.
- **Zero-physics static parts**: Set `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, and `CastShadow = false` on every skirt and backdrop part so the physics engine and shadow pass skip them ([BasePart API](https://create.roblox.com/docs/reference/engine/classes/BasePart), [Performance Optimization](https://create.roblox.com/docs/performance-optimization)).
- **Shared materials and colors**: Keep all backdrop geometry in `SmoothPlastic` and accent tips in `Neon` so Roblox instancing batches identical parts and keeps mobile draw calls well below the 500 to 1,000 mobile ceiling ([Performance Optimization](https://create.roblox.com/docs/performance-optimization)). Avoid stacked transparent fog planes, which cause heavy overdraw on mobile tile-based GPUs ([Performance Optimization](https://create.roblox.com/docs/performance-optimization)).
- **Fog as depth separation**: Use a single `Atmosphere` object in `Lighting` with `StartDistance` set beyond the `z = 0` lane (for example `StartDistance = 28` to `35 studs`) so the player, 3-Part vine clusters (~7 studs tall), rolling thorn waves, and hanging thorns at `7 studs` stay crisp while `z = +55..+90` far silhouettes soften into the zone color ([Atmosphere API](https://create.roblox.com/docs/reference/engine/classes/Atmosphere)).

## 2. Reference patterns from top Roblox biome games

- **Pet Simulator 99**: Separates a linear progression track into distinct biomes using glowing physical gate barriers at zone borders, then shifts ground color, props, and sky/lighting immediately upon crossing ([BIG Games Dev Blog](https://www.biggames.io/)). For *Slash the Jungle*, this maps directly to placing a boss archway at each `400-stud` (`100 m`) boundary and triggering a fast local lighting wipe when the player passes it.
- **Fisch**: Differentiates islands and trenches through strong hue and fog contrast, such as Mushgrove Swamp's muted greens, purples, and dense haze versus Roslit Bay's warm volcanic oranges against turquoise water, and Desolate Deep's dark stone paired with neon bioluminescence ([Fischipedia Locations](https://fischipedia.org/wiki/Locations)). *Slash the Jungle* can adopt this same high-contrast split between muted `SmoothPlastic` backdrops and saturated `Neon` vine tips/hazards under `LightingStyle = Soft` ([Lighting Service](https://create.roblox.com/docs/environment/lighting)).
- **Grow a Garden & Steal a Brainrot**: Both rely on toy-like, low-poly silhouettes and saturated `Neon` accents on rare or interactive objects so targets read instantly on small phone screens and vertical clips [UNVERIFIED: no official developer breakdown URL]. Applying this to *Slash the Jungle* means keeping `z > 18` backdrops lower in saturation than the `z = 0` vine clusters (`~7 studs` tall) and `7-stud` hanging thorns.

## 3. Zone-by-zone art bible (100 m / 400 studs each)

All palettes below are designed for `LightingStyle = Soft` and `PrioritizeLightingQuality = false`, where soft shading flattens midtones and `Neon` parts carry focal pop ([Lighting API](https://create.roblox.com/docs/reference/engine/classes/Lighting)). Hex values and part counts are design proposals for this project [UNVERIFIED].

### Zone 1: Rootwild (`0..100 m`, `x = 0..400 studs`)
- **Palette (Hex)**:
  - Ground top / deep skirt: `#4BA83B` / `#5C3B24`
  - Vine body / neon tip: `#2E7D32` / `#AEEA00`
  - Backdrop near (`z = +20`) / far (`z = +65`): `#2B662E` / `#1D4A3A`
  - Sky / `Atmosphere.Color` / `Atmosphere.Decay`: `#7ED4FF` / `#A8E6CF` / `#4E9A7E`
- **Set dressing (Parts)**: Broad stepped jungle tree trunks (2-Part trunk + 3-Part blocky canopy), hanging background lianas (1-Part vertical strips at `z = +22`), and root buttresses jutting from the `y = -48..0` dirt skirt. Budget: ~40 static Parts across `400 studs` (1 trunk/canopy cluster every `50 studs`).
- **9:16 TikTok/Shorts & thumbnail read**: Sunlit lime-on-emerald contrast makes the `z = 0` player and `#AEEA00` vine tips read clearly inside the center 60% safe zone of a `1080x1920` crop [UNVERIFIED]. Keep canopy overhangs above `y = 22` in the background so they frame the top without cluttering the `7.2-stud` jump arc.

### Zone 2: Thornmarsh (`100..200 m`, `x = 400..800 studs`)
- **Palette (Hex)**:
  - Ground top / deep skirt: `#3E593C` / `#2E2A23`
  - Vine body / neon tip: `#1F3B2C` / `#00E5A3`
  - Backdrop near (`z = +20`) / far (`z = +65`): `#2C3E35` / `#1E2B2A`
  - Sky / `Atmosphere.Color` / `Atmosphere.Decay`: `#6A8A7B` / `#7EA896` / `#3B544B`
- **Set dressing (Parts)**: Crooked swamp cypress knees (single tapered wedge/block), leaning deadwood pillars (2 Parts), and glowing `#00E5A3` marsh-gas orbs (`Neon` spheres, `CastShadow = false`) hovering at `z = +24`. Budget: ~42 static Parts across `400 studs`.
- **9:16 TikTok/Shorts & thumbnail read**: Teal-mint `#00E5A3` vine tips and marsh orbs cut cleanly through the desaturated olive fog. Because rolling thorn waves travel on the ground at `y = 0..2`, keeping the swamp floor dark (`#3E593C`) makes bright hazard silhouettes readable at 120px thumbnail scale [UNVERIFIED].

### Zone 3: Sporehollow (`200..300 m`, `x = 800..1200 studs`)
- **Palette (Hex)**:
  - Ground top / deep skirt: `#4A3266` / `#241736`
  - Vine body / neon tip: `#6A359C` / `#FF3EF2`
  - Backdrop near (`z = +20`) / far (`z = +65`): `#33204D` / `#1C1030`
  - Sky / `Atmosphere.Color` / `Atmosphere.Decay`: `#1A0E2E` / `#5A2D82` / `#23113D`
- **Set dressing (Parts)**: Giant segmented stalactites/stalagmites (2-Part stacked blocks/wedges), cave ceiling arch blocks at `y = +28..+45` (blocking upper sky to sell the underground cave), and 2-Part giant mushrooms (pale stem + `#FF3EF2` `Neon` cap rim). Budget: ~48 static Parts across `400 studs`.
- **9:16 TikTok/Shorts & thumbnail read**: Instant purple-and-magenta shift against the dark `#241736` cave skirt. The ceiling silhouette frames the upper 20% UI zone of Shorts/TikTok while leaving the center 60% clear for the player's `7.2-stud` jump over rolling thorns and under `7-stud` hanging spores [UNVERIFIED].

### Zone 4: Mosswreck (`300..400 m`, `x = 1200..1600 studs`)
- **Palette (Hex)**:
  - Ground top / deep skirt: `#6F7D6A` / `#3E453D`
  - Vine body / neon tip: `#3B6E4C` / `#38F2FF`
  - Backdrop near (`z = +20`) / far (`z = +65`): `#4E594F` / `#323C3B`
  - Sky / `Atmosphere.Color` / `Atmosphere.Decay`: `#8BA6A9` / `#9EC2B8` / `#546E6E`
- **Set dressing (Parts)**: Broken temple columns (2-Part stone cylinders/blocks), tilted lintels (1 Part), and mossy stone slabs embedded in the `y = -48..0` skirt, accented by `#38F2FF` cyan rune strips (`Neon`) on ruin pillars. Budget: ~45 static Parts across `400 studs`.
- **9:16 TikTok/Shorts & thumbnail read**: Geometric 90-degree ruin silhouettes contrast sharply with the organic trees of Zones 1 to 3, signaling mid-late game progression in a single frame. Cyan `#38F2FF` runes and vine tips pop against cool grey stone [UNVERIFIED].

### Zone 5: Emberbark (`400..500 m`, `x = 1600..2000 studs`)
- **Palette (Hex)**:
  - Ground top / deep skirt: `#332524` / `#1C1212`
  - Vine body / neon tip: `#591D16` / `#FF6A00`
  - Backdrop near (`z = +20`) / far (`z = +65`): `#42201C` / `#261110`
  - Sky / `Atmosphere.Color` / `Atmosphere.Decay`: `#471A14` / `#B83B1D` / `#3D140E`
- **Set dressing (Parts)**: Charred tree trunks with jagged branch stubs (3 Parts), glowing magma cracks (`Neon` `#FF6A00` thin strips) embedded in the `y = -48..0` basalt skirt, and rising ember blocks (`Neon`, static or pooled). Budget: ~46 static Parts across `400 studs`.
- **9:16 TikTok/Shorts & thumbnail read**: Charcoal `#1C1212` ground and `#FF6A00` orange `Neon` create maximum figure-ground contrast for climax boss clips and thumbnails [UNVERIFIED].

## 4. Zone boundary gates and client-side colour wipes

- **Boss gate archways (`x = 400, 800, 1200, 1600 studs`)**: Build each zone exit as a 6-to-8 Part archway spanning `z = -8..+12` and rising `y = 0..26 studs` (two thick pillars, a stepped lintel, and a `Neon` threshold strip at `x = boundary` in the incoming zone's accent color). Keeping the arch opening at `y = 0..22 studs` gives ample clearance above the `7.2-stud` jump height and `7-stud` hanging thorns while framing the zone boss right in front of the gate.
- **Per-client colour wipe**: Because up to 12 players share one server and can stand in different zones at the same time (including returning to the `-15..0 m` hub), never mutate `Lighting`, `Atmosphere`, or `ColorCorrectionEffect` on the server. Run a client script that checks the local player's `HumanoidRootPart.Position.X` against the `400-stud` thresholds and tweens `Atmosphere.Color`, `Atmosphere.Decay`, `Atmosphere.Density`, `Lighting.OutdoorAmbient`, and `ColorCorrectionEffect.TintColor` over `0.6 s` ([Atmosphere API](https://create.roblox.com/docs/reference/engine/classes/Atmosphere), [ColorCorrectionEffect API](https://create.roblox.com/docs/reference/engine/classes/ColorCorrectionEffect)).

## Recommendation for this game

1. **Close the lower viewport immediately**: Extend the `z = 0` track floor into a `y = -48..0` stepped subterranean skirt (`z = -6..+10`) so the bottom half of the `705x338` phone screen shows grounded biome cross-sections instead of empty sky.
2. **Use two `z`-depth backdrop planes**: Place near silhouettes at `z = +20` and far ridges/canopies at `z = +65`, relying on the `Scriptable` perspective camera for parallax with zero per-frame CFrame script cost.
3. **Cap static set dressing at ~45 Parts per 100 m zone**: Total ~225 static backdrop and skirt Parts across all `2000 studs` (`500 m`), keeping `StreamingEnabled = false` safe for Samsung Galaxy A06 memory and 60 FPS budgets.
4. **Strip physics and shadows from all backdrop Parts**: Set `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, and `CastShadow = false` on every skirt, backdrop, and gate arch top part ([BasePart API](https://create.roblox.com/docs/reference/engine/classes/BasePart)).
5. **Preserve figure-ground contrast on the `z = 0` lane**: Keep `z > 18` backdrops in lower-saturation `SmoothPlastic` tones and reserve `Neon` (`#AEEA00`, `#00E5A3`, `#FF3EF2`, `#38F2FF`, `#FF6A00`) for vine tips, boss gates, and sparse far accents so `7-stud` hanging thorns and ground waves read clearly.
6. **Tune a single `Atmosphere` with `StartDistance = 30`**: Keep the `z = 0` lane 100% sharp while softening `z = +65` silhouettes, avoiding stacked transparent fog parts that hurt mobile fill-rate ([Atmosphere API](https://create.roblox.com/docs/reference/engine/classes/Atmosphere), [Performance Optimization](https://create.roblox.com/docs/performance-optimization)).
7. **Tween lighting locally on `x` crossings**: Interpolate `Atmosphere` (`Color`, `Decay`, `Density`), `Lighting.OutdoorAmbient`, and `ColorCorrectionEffect.TintColor` over `0.6 s` on the client when crossing `x = 0, 400, 800, 1200, 1600` so all 12 players see their own zone mood without server conflicts.
8. **Anchor 9:16 clips on the center 60%**: Frame boss gates (`y = 0..22 studs`) and `7.2-stud` jump/slash moments in the middle band of the screen so Shorts/TikTok UI overlays at the top and bottom 20% never cover the action.
