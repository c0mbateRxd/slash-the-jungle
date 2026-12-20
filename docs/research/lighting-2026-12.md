# Lighting research for Slash the Jungle (December 2026)

This document covers Roblox lighting, post-processing, zone transitions, neon readability, and backdrop framing for Slash the Jungle, a 2.5D side-view delve-and-retreat game targeting 60 FPS on low-end Android phones (such as the Samsung Galaxy A06 at a 705x338 landscape viewport) with `StreamingEnabled = false`, `Lighting.LightingStyle = Soft`, and `PrioritizeLightingQuality = false`.

## 1. Lighting.Technology, LightingStyle, and PrioritizeLightingQuality on low-end mobile

Roblox replaced the legacy `Lighting.Technology` enum (`Voxel`, `ShadowMap`, `Future`) with Unified Lighting, controlled by `Lighting.LightingStyle` and `Lighting.PrioritizeLightingQuality` ([Lighting.Technology docs](https://create.roblox.com/docs/reference/engine/classes/Lighting/Technology), [Unified Lighting DevForum announcement](https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512)). Neither property can be changed by scripts at runtime ([Unified Lighting DevForum announcement](https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512)).

- `LightingStyle = Realistic` (`PrioritizeLightingQuality = true`) maps to legacy `Future` lighting with pixel-accurate local light shadows and specular highlights ([LightingStyle enum](https://create.roblox.com/docs/reference/engine/enums/LightingStyle), [Lighting docs](https://create.roblox.com/docs/environment/lighting)).
- `LightingStyle = Soft` with `PrioritizeLightingQuality = true` maps to legacy `ShadowMap`, using shadow maps for softer diffused shadows ([Unified Lighting DevForum announcement](https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512)).
- `LightingStyle = Soft` with `PrioritizeLightingQuality = false` maps to legacy `Voxel`, where the engine drops lighting and shadow fidelity first on constrained devices to protect frame rate and draw distance ([Lighting docs](https://create.roblox.com/docs/environment/lighting), [Unified Lighting DevForum announcement](https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512)).

How this applies to Slash the Jungle: Keep `LightingStyle = Soft` and `PrioritizeLightingQuality = false`. Our art style uses saturated, toy-like low-poly `Part`s and `Neon` rather than PBR metals, and our target is 60 FPS on a Galaxy A06. `Soft` + `PrioritizeLightingQuality = false` avoids `Future` pixel-light overhead while keeping draw distance intact across the 100 m (400 stud) zones so distant boss arenas and backdrop layers do not pop out under low-end scaling. Because `GlobalShadows` uses a 4x4x4 stud voxel grid under Voxel-tier fallback ([GlobalShadows docs](https://create.roblox.com/docs/reference/engine/classes/Lighting/GlobalShadows)), do not rely on crisp real-time shadows from 7-stud hanging thorns to telegraph danger; use color contrast and silhouette against the backdrop instead.

## 2. Atmosphere, ColorCorrectionEffect, and BloomEffect cost on phones

Post-processing and atmospheric passes have very different costs on tile-based mobile GPUs, where memory bandwidth is the main bottleneck ([ARM mobile post-processing guide](https://developer.arm.com/community/arm-community-blogs/b/mobile-graphics-and-gaming-blog/posts/post-processing-effects-on-mobile-optimization-and-alternatives)):

- `ColorCorrectionEffect`: Very low cost. It is a single screen-space math pass adjusting `Brightness`, `Contrast`, `Saturation`, and `TintColor` ([ColorCorrectionEffect docs](https://create.roblox.com/docs/reference/engine/classes/ColorCorrectionEffect)). Safe to run continuously on low-end Android at 705x338.
- `Atmosphere`: Low to moderate cost. It computes aerial scattering (`Density`, `Offset`, `Color`, `Decay`, `Glare`, `Haze`) and replaces legacy `Lighting.FogEnd` ([Atmosphere docs](https://create.roblox.com/docs/environment/atmosphere), [Atmosphere class](https://create.roblox.com/docs/reference/engine/classes/Atmosphere)). High `Density` stacked with transparent particles can cause overdraw on budget phones, so keep particle counts low in zones with thicker haze like Thornmarsh and Sporehollow.
- `BloomEffect`: Moderate to high cost on mobile because it downsamples, blurs, and blends full-screen render targets ([BloomEffect docs](https://create.roblox.com/docs/reference/engine/classes/BloomEffect), [ARM mobile post-processing guide](https://developer.arm.com/community/arm-community-blogs/b/mobile-graphics-and-gaming-blog/posts/post-processing-effects-on-mobile-optimization-and-alternatives)). Furthermore, Roblox's automatic graphics quality scaler disables `BloomEffect` and `BlurEffect` below graphics quality level 6 ([Post-processing effects DevForum](https://devforum.roblox.com/t/post-processing-effects/25023), [Mobile neon doesn't glow DevForum](https://devforum.roblox.com/t/in-mobile-neon-part-doesnt-glow/2333429)).

How this applies to Slash the Jungle: Rely on `ColorCorrectionEffect` and `Atmosphere` as the primary mood tools on phones, because both are cheap and `ColorCorrectionEffect` stays active even when automatic graphics scaling turns off `BloomEffect` on a Galaxy A06. Keep a mild `BloomEffect` for higher-tier devices, but never depend on bloom halo alone to make neon vine tips or hazards readable.

## 3. Per-zone lighting changes driven by player x without hitches

Because `Lighting` is a single global service, per-zone lighting for up to 12 players in different zones must run strictly on the client in a `LocalScript` ([Lighting docs](https://create.roblox.com/docs/environment/lighting), [Choppy rendering when tweening Lighting DevForum](https://devforum.roblox.com/t/choppy-rendering-when-tweening-properties-of-lighting-and-other-lighting-instances/4525441)).

DevForum reports show that tweening `Lighting.ClockTime` or `Atmosphere.Haze` every frame can cause choppy rendering and frame-time spikes, and firing overlapping `TweenService` tweens when a player crosses a boundary causes property fighting ([Choppy rendering when tweening Lighting DevForum](https://devforum.roblox.com/t/choppy-rendering-when-tweening-properties-of-lighting-and-other-lighting-instances/4525441)).

How this applies to Slash the Jungle:
1. Drive zone detection from the local player's `HumanoidRootPart.Position.X` in a throttled check (for example every 0.2 s) or smooth `x`-based interpolation rather than `.Touched` parts on zone borders, since the lane is strictly 1-D along `+x` (`PlaneConstraint` at `z = 0`).
2. Keep `Lighting.ClockTime` fixed per session (do not tween `ClockTime` across zones) and keep `Atmosphere.Haze` static or stepped cleanly instead of tweening it every frame ([Choppy rendering when tweening Lighting DevForum](https://devforum.roblox.com/t/choppy-rendering-when-tweening-properties-of-lighting-and-other-lighting-instances/4525441)).
3. Tween or lerp only cheap properties on zone change (`Lighting.Ambient`, `Lighting.OutdoorAmbient`, `Lighting.ColorShift_Top`, `ColorCorrectionEffect.TintColor`, `ColorCorrectionEffect.Saturation`, `Atmosphere.Color`, `Atmosphere.Decay`, `Atmosphere.Density`), and always cancel the previous active tween before starting a new one when the player retreats back toward the hub (`x = -15..0 m`) or crosses a 100 m boundary.

## 4. Neon vine tips, hazards, and glow/bloom limits

In Roblox, `Neon` glow comes from `BloomEffect` reacting to pixel brightness: `Threshold` sets the brightness cutoff (at `1`, only pure white blooms; at `0`, everything blooms), `Size` sets blur radius in pixels, and `Intensity` sets additive strength ([BloomEffect docs](https://create.roblox.com/docs/reference/engine/classes/BloomEffect), [Adjustable glow effect DevForum](https://devforum.roblox.com/t/adjustable-glow-effect-for-neon/59089/6)). A `Neon` part's glow scales with its `Color3` Value (brightness in HSV) and drops with `Transparency` ([How to create this neon effect DevForum](https://devforum.roblox.com/t/how-to-create-this-neon-effect/2623444)).

On low-end mobile (quality levels 1 to 5), `BloomEffect` is disabled by the engine, so `Neon` parts render as flat unlit color blocks without a halo ([Post-processing effects DevForum](https://devforum.roblox.com/t/post-processing-effects/25023), [Mobile neon doesn't glow DevForum](https://devforum.roblox.com/t/in-mobile-neon-part-doesnt-glow/2333429)).

How this applies to Slash the Jungle:
- Keep `BloomEffect.Threshold` around `0.95` to `1.1`, `Intensity` around `0.35` to `0.5`, and `Size` around `16` to `24`. A low threshold causes bright sky or Emberbark fire accents to wash out the 705x338 phone screen.
- For 3-Part vine clusters (~7 studs tall) with neon tips, use high-saturation, medium-high Value colors (HSV Value `0.85` to `0.95`, avoiding pure white `1,1,1`) so tips remain distinct unlit shapes even when bloom is off on the Galaxy A06.
- Separate hazard colors from zone palettes. Rolling thorn waves on the ground and hanging thorns at 7 studs (where jump height is 7.2 studs, leaving only 0.2 studs of clearance) need immediate contrast against every zone:
  - Rootwild (warm green/brown): bright magenta-red or crimson hazards (`Color3.fromRGB(255, 55, 85)`); cyan-lime vine tips.
  - Thornmarsh (muted olive/teal swamp): hot orange-amber hazards (`Color3.fromRGB(255, 130, 30)`); bright mint vine tips.
  - Sporehollow (purple fungal cave): toxic yellow-green or bright gold hazards (`Color3.fromRGB(255, 225, 45)`); electric cyan vine tips.
  - Mosswreck (cool grey stone and moss): coral-red hazards (`Color3.fromRGB(255, 70, 70)`); bright lime vine tips.
  - Emberbark (orange-red burning forest): electric cyan or ice-blue hazards (`Color3.fromRGB(60, 225, 255)`) so thorns do not blend into firelight, with bright gold-white vine tips. [UNVERIFIED: exact RGB values are design recommendations for palette separation, not engine-measured]

## 5. Day-night cycle: no for this game

In Roblox simulators and side-view action games, a continuous day-night cycle shifts `ClockTime`, shadow angles, `OutdoorAmbient`, and sky brightness over time ([Lighting docs](https://create.roblox.com/docs/environment/lighting)). While atmospheric for open-world survival or cozy farming games, a real-time cycle harms readability here:
- Changing `ClockTime` continuously risks frame-time hitches on mobile ([Choppy rendering when tweening Lighting DevForum](https://devforum.roblox.com/t/choppy-rendering-when-tweening-properties-of-lighting-and-other-lighting-instances/4525441)).
- Nighttime lighting reduces contrast on 7-stud hanging thorns (where jump clearance is 0.2 studs) and turns `Atmosphere` dark across all 5 zones, erasing the color identity that separates Rootwild from Sporehollow or Emberbark.

How this applies to Slash the Jungle: Skip a day-night cycle. Lock `Lighting.ClockTime` to a fixed daytime angle (such as `14` or `15`) and let each zone's client-side `ColorCorrectionEffect`, `Ambient`, and `Atmosphere` supply the mood.

## 6. What top 2025-2026 Roblox simulators use, and fixing the empty bottom skybox

Top stylized simulators (such as Pet Simulator 99 and Fisch/Grow a Garden style builds) use a fixed afternoon or late-afternoon `ClockTime` (`14:00` to `17:30`), `Brightness` around `2` to `3`, non-black `OutdoorAmbient` to keep shadows readable, `ColorCorrectionEffect` with `+0.15` to `+0.3` `Saturation` and `+0.05` to `+0.15` `Contrast`, `Atmosphere` `Density` around `0.2` to `0.35`, and restrained `BloomEffect` (`Threshold` `0.9` to `1.2`, `Intensity` `0.3` to `0.6`) ([Tips on realistic/stylized lighting DevForum](https://devforum.roblox.com/t/tips-on-realistic-lighting/1261456), [Lighting docs](https://create.roblox.com/docs/environment/lighting)).

Fixing the empty bottom sky under the thin floor strip on the phone:
Because our camera is a `Scriptable` perspective side camera (`z > 0` looking toward `z = 0`) and orthographic camera is unavailable in published games, the lower half of the 705x338 viewport looks downward past the floor edge into the lower hemisphere of the `Sky` cubemap ([Skybox docs](https://create.roblox.com/docs/environment/skybox)). A default blue skybox makes the lower half of the screen look like the track is floating in mid-air.

Two cheap fixes work together with zero meshes or Blender:
1. Solid cliff/earth skirt below `y = 0`: Extend an anchored, `CanCollide = false` backdrop wall/cliff strip downward from the lane floor (`z = 2` to `z = 12` behind the lane, plus a deep skirt at `y = -40..0` under `z = 0`), colored per zone (rich soil in Rootwild, dark peat in Thornmarsh, slate rock in Sporehollow, stone foundation in Mosswreck, charred basalt in Emberbark). At `StreamingEnabled = false`, 5 simple low-poly Part strips (one per 400-stud zone) add negligible draw cost.
2. Horizon-matched `Sky` + `Atmosphere`: Set `SkyboxDn` to a dark ground/fog tone rather than bright blue sky, or raise `Atmosphere.Density` (`0.25` to `0.35`) with `Atmosphere.Offset` (`0` to `0.25`) so distant background silhouettes fade smoothly into the zone color ([Skybox docs](https://create.roblox.com/docs/environment/skybox), [Atmosphere docs](https://create.roblox.com/docs/environment/atmosphere)). Add 2-3 layered low-poly `Part` silhouettes (trees, mushrooms, ruins, charred trunks) at `z = -20`, `-45`, and `-80` behind the `z = 0` lane so perspective camera parallax fills the upper and lower background.

## Recommendation for this game

- Keep `Lighting.LightingStyle = Soft` and `Lighting.PrioritizeLightingQuality = false`, with `Lighting.GlobalShadows = true`, `Lighting.Brightness = 2.2`, and `Lighting.ClockTime = 14.5` (fixed, no day-night cycle).
- Set `Lighting.EnvironmentDiffuseScale = 0.4` and `Lighting.EnvironmentSpecularScale = 0.1` so `Part` surfaces pick up subtle sky tint without metallic glare on low-poly plastic.
- Use one `ColorCorrectionEffect` in `Lighting` as the main mobile-safe mood driver: baseline `Saturation = 0.2`, `Contrast = 0.08`, `Brightness = 0.02`, shifting `TintColor` per zone on the client.
- Use one `BloomEffect` with `Threshold = 1.0`, `Intensity = 0.4`, `Size = 18` so `Neon` vine tips glow on higher-tier devices without washing out the 705x338 phone screen, and keep `Neon` colors at HSV Value `0.85` to `0.95` so they stay readable when mobile graphics scaling disables `BloomEffect`.
- Drive zone lighting transitions on the client by polling the local player's `X` position every `0.2` seconds (`-15..0 m` hub, then each `100 m` / `400 stud` zone) and tweening only `Ambient`, `OutdoorAmbient`, `ColorCorrectionEffect.TintColor`, `Atmosphere.Color`, `Atmosphere.Decay`, and `Atmosphere.Density` over `0.6` seconds, canceling any active tween first.
- Never tween `ClockTime` or `Atmosphere.Haze` during zone transitions to avoid mobile frame-time hitches.
- Enforce high-contrast hazard colors on rolling thorn waves and 7-stud hanging thorns (specifically electric cyan hazards in Emberbark and warm crimson/orange hazards in green/purple zones) instead of relying on shadows for jump telegraphing.
- Eliminate the empty bottom sky on the phone by adding a deep `y = -45..0` earth/cliff skirt under the lane plus 2 to 3 low-poly `Part` backdrop layers at `z = -20` to `-80` per zone, blended with `Atmosphere.Density = 0.25..0.35`.
