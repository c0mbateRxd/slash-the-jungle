STATUS: done

# Roblox anime-style melee VFX with built-ins only

**Confidence.** Sources confirm the property semantics and the particle caps. The numeric values in the recipes are my own starting points, not figures from any source. I did not look at how Anime Fighting Simulator, Blox Fruits or Strongest Battlegrounds build their effects. I found no teardown of them, and I read the DevForum threads only through search snippets. Tune on a real phone in playtest.

**No numeric Creator Store texture IDs.** I could not verify any, and I will not invent them. See section 3.

## 0. What the docs say

- **Squash** is a NumberSequence over lifetime. Above 0 it narrows the particle horizontally and stretches it vertically. Below 0 it widens it and flattens it. A flat, wide slash needs a negative value ([ParticleEmitter reference](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter)).
- **ZOffset** moves the particle toward or away from the camera in studs without changing its size. Use it to layer emitters.
- **LightEmission** 0 is normal blending. 1 is additive, which glows in the dark. A grayscale texture with no alpha channel needs 1, because that hides its dark regions ([Particle emitters guide](https://create.roblox.com/docs/effects/particle-emitters)).
- **FlipbookLayout** is an `Enum.ParticleFlipbookLayout`. I could not retrieve the enum values or their descriptions. Check the reference before relying on it. Only the 2D emitter page describes FlipbookSizeX/Y.
- **Emit(n)** fires a one-off burst. Keep `Enabled = false` or `Rate = 0` and call `:Emit(n)` for hits. The 2D emitter page says this. I did not confirm the 3D page.
- **Beam** draws a texture between two Attachments along a cubic Bézier:
  - P1 sits `CurveSize0` studs from Attachment0 along its +X axis.
  - P2 sits `CurveSize1` studs from Attachment1 along its −X axis.
  - `Segments` is the curve resolution (the docs example uses 10).
  - `FaceCamera = true` keeps it camera-facing.
  - `TextureSpeed` scrolls the texture (the docs' tutorials use 0.4 and 2) ([Beam reference](https://create.roblox.com/docs/reference/engine/classes/Beam), [Beams guide](https://create.roblox.com/docs/effects/beams)).
- **Crescent slash technique.** A DevForum thread on the crescent sword slash says the arc texture was made with a polar-coordinates distort in an image editor, then faded at the edges. One reply suggests a spritesheet with animated texture offset, because beams look worse at low graphics settings. Another thread says commercial games often use a mesh arc tweened for size and transparency ([Crecent Sword Slash Effect](https://devforum.roblox.com/t/crecent-sword-slash-effect/1113871), [crescent trail](https://devforum.roblox.com/t/how-would-i-go-making-this-crescent-trail/1099311), [unknown sword slash](https://devforum.roblox.com/t/creating-an-unkown-sword-slash-effect/927925)). Those threads were covered by search snippets only.

## 1. Recipes

All recipes follow one pooling pattern, which fits `src/client/Pools.luau`:

- Build the effect once per pooled rig: an anchored, non-colliding Part with `CanQuery=false`, `CanTouch=false`, `CastShadow=false`.
- On each swing, take a rig from the pool and `PivotTo` the target. Call `:Emit()` and/or tween, then return the rig to the pool after the longest Lifetime.
- Never call `Instance.new` per swing.
- Put every number below in `Config`. This rule is in CLAUDE.md.

### 1.1 Crescent slash arc

A flipbook or arc texture on one emitter. A pure-particle crescent needs an arc texture of your own (section 3).

| Property | Value |
|---|---|
| Texture | crescent arc, white on transparent |
| LightEmission | 1 |
| Lifetime | 0.18–0.25 |
| Speed | 0 |
| Rate | 0 (burst only) |
| Rotation | 0 |
| RotSpeed | 0 |
| Orientation | `FacingCamera` |
| Size | NumberSequence 3 → 5 |
| Squash | −0.4 (wide, flat) |
| Transparency | 0 → 0.15 (at 0.5) → 1 |
| Color | ColorSequence white → player's weapon tint |
| ZOffset | 0.5 |
| LockedToPart | true |

```lua
-- build once (pool init)
local function buildSlash()
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size = 1, Vector3.one
	local e = Instance.new("ParticleEmitter")
	e.Texture = Config.Vfx.SlashTexture
	e.LightEmission, e.Lifetime, e.Speed, e.Rate = 1, NumberRange.new(0.2), NumberRange.new(0), 0
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 5)})
	e.Squash = NumberSequence.new(-0.4)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1)})
	e.LockedToPart, e.ZOffset = true, 0.5
	e.Parent = p
	p.Parent = workspace.Vfx
	return p
end

-- per swing: no allocation
local function playSlash(p: Part, cf: CFrame, roll: number)
	p.CFrame = cf
	local e = p:FindFirstChildOfClass("ParticleEmitter")
	e.Rotation = NumberRange.new(roll) -- vary roll per combo step: -35, 0, 35
	e:Emit(1)
end
```

### 1.2 Thrust / stab line

A stretched streak emitted along the aim direction.

| Property | Value |
|---|---|
| Texture | soft streak (use an elongated glow) |
| LightEmission | 1 |
| Lifetime | 0.12 |
| Speed | 0 |
| Squash | 0.8 (narrow, tall, so it stretches along facing) |
| Size | 1.2 → 0.3 |
| Orientation | `VelocityParallel` with Speed 40 |
| Transparency | 0 → 1 |

Add an optional `Trail` on the weapon tip (Lifetime 0.15, `WidthScale` 1 → 0, `Transparency` 0 → 1, `LightEmission` 1, `FaceCamera=true`, Enabled only during the swing).

```lua
local function playThrust(p: Part, origin: Vector3, dir: Vector3)
	p.CFrame = CFrame.lookAt(origin, origin + dir)
	local e = p.Streak
	e.Speed = NumberRange.new(Config.Vfx.ThrustSpeed)
	e:Emit(1)
end
-- Trail on a pooled tool-tip attachment: toggle only, don't recreate
local function swingTrail(t: Trail) t.Enabled = true; task.delay(Config.Vfx.TrailOn, function() t.Enabled = false end) end
```

### 1.3 Punch impact ring

An expanding flat ring plus a spark burst.

| Property | Value |
|---|---|
| Ring texture | ring, white on transparent |
| Ring Lifetime | 0.2 |
| Ring Size | 0.5 → 6 |
| Ring Orientation | `FacingCamera` |
| Ring Transparency | 0 → 1 |
| Ring LightEmission | 1 |
| Spark texture | `rbxasset://textures/particles/sparkles_main.dds` |
| Spark Lifetime | 0.25–0.4 |
| Spark Speed | 15–30 |
| Spark SpreadAngle | 360, 360 |
| Spark Size | 0.4 → 0 |
| Spark Drag | 4 |

```lua
local function playImpact(p: Part, pos: Vector3)
	p.Position = pos
	p.Ring:Emit(1)
	p.Sparks:Emit(Config.Vfx.SparkCount) -- ~6 on mobile
end
```

Add 1–2 frames of hit-stop (see 2).

### 1.4 Elemental aura (fire / lightning / ice)

A persistent emitter attached to the character's HumanoidRootPart. Create it once per element and toggle `Enabled`. Add a `Highlight` for the outline.

| Element | Texture | Rate | Lifetime | Speed | Color |
|---|---|---|---|---|---|
| Fire | `rbxasset://textures/particles/fire_main.dds` | 10 | 0.6 | 3 | orange → red |
| Lightning | spark/bolt texture of your own | 6 | 0.2 | 0 | cyan-white |
| Ice | `rbxasset://textures/particles/sparkles_main.dds` | 8 | 1.0 | 1 | light blue |

Common values: LightEmission 1 for fire and lightning, 0.5 for ice; Acceleration `(0, 4, 0)` for fire; Size 1.5 → 0; Transparency 0.2 → 1; ZOffset −0.5 so it sits behind the body; `EmissionDirection = Top`; Shape = `Cylinder` if available.

```lua
local function setAura(char: Model, on: boolean)
	local aura = auraPool[char] -- built once when the character spawns
	for _, e in aura.Emitters do e.Enabled = on end
	aura.Highlight.Enabled = on
end
-- build once per character: Highlight FillTransparency 0.85, OutlineTransparency 0.2,
-- DepthMode = Occluded, OutlineColor = element color
```

### 1.5 Ground shockwave

Two parts, built once. The dust ring is a ParticleEmitter. The disc is a flat neon cylinder tweened outward.

| Property | Value |
|---|---|
| Disc | Cylinder mesh, Neon, Size (0.2, 1, 1) |
| Disc tween | Size to (0.2, 18, 18) |
| Disc transparency | 0.2 → 1 |
| Tween time | 0.35 s, `Quad`, `Out` |
| Dust | Lifetime 0.5, Speed 12, Size 2 → 5 |
| Dust Transparency | 0.4 → 1 |
| Dust Orientation | `FacingCamera` |
| Dust emission | `Emit(8)` |

```lua
local info = TweenInfo.new(Config.Vfx.ShockTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function playShock(rig, pos: Vector3)
	rig.Disc.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis is X
	rig.Disc.Size, rig.Disc.Transparency = Vector3.new(0.2, 1, 1), 0.2
	TweenService:Create(rig.Disc, info, {Size = Vector3.new(0.2, 18, 18), Transparency = 1}):Play()
	rig.Dust.Parent.Position = pos
	rig.Dust:Emit(8)
end
```

Create the TweenInfo once, as above. Tweens are lightweight, but keep at most 1–2 live per rig.

### Screen shake and hit-stop

- **Shake:** offset the camera with `Humanoid.CameraOffset` for 0.08 s, 0.15–0.3 studs, damped. Use fewer and smaller shakes on mobile.
- **Hit-stop:** hold the attack animation track at speed 0 for 0.04–0.06 s with `AnimationTrack:AdjustSpeed(0)`, then restore.
- **Server rule:** the server owns damage, so these are client-only and cosmetic.

## 2. Performance rules

1. **Rate is capped per emitter.** The docs cap a single emitter at 400 particles per second, or 100 on mobile. The guide recommends keeping the rate low and adjusting size and other properties instead. A source says a high rate beats a large size, because particles that are not visible aren't rendered ([Particle emitters guide](https://create.roblox.com/docs/effects/particle-emitters), [DevForum: Rate and performance](https://devforum.roblox.com/t/does-the-particleemitter-rate-have-a-significant-affect-on-performance/3006334)). I did not verify that last claim.
2. **Prefer Emit for hits and Rate for auras.** Bursts cost nothing while idle. Do not leave `Enabled=true` with a nonzero Rate on idle pooled rigs.
3. **Budget (my numbers, not Roblox's).**
   - At most 40 live particles per swing effect.
   - At most 150 across the local player's screen on mobile.
   - At most 2 simultaneous aura emitters, local player only.
   - Skip or reduce other players' VFX when more than 8 are on screen.
4. **Reports of 200–300 `Emit`ted particles dropping a test device under 10 FPS** exist ([DevForum](https://devforum.roblox.com/t/improve-the-performance-of-particleemitters/3547121)). Treat that as a sign to keep counts low on weak phones.
5. **LightEmission.**
   - The docs explain it as a blending mode, not as a cost.
   - I found no Roblox source that measures its cost. Additive blending on large overlapping quads is the usual overdraw risk, so keep large glow sprites small and short-lived.
   - Measure with the MicroProfiler (`rbx-perf-profiling` skill) on a target phone.
6. **Quality.** Roblox scales particles by graphics level, but don't rely on it. Read `UserGameSettings.SavedQualityLevel` and cut counts on low settings.
7. **Never `Instance.new` or `Destroy` per swing.** This is a CLAUDE.md rule. Pool the rigs.
8. **Cheap flags on all VFX parts.** Anchored, `CanCollide=false`, `CanQuery=false`, `CanTouch=false`, `CastShadow=false`. Use `LockedToPart` only where needed.
9. **Beams.** Segments 4–6 is enough for a short arc. Beams look worse at low graphics settings, per a DevForum reply, so prefer particle or mesh slashes for core feedback.
10. **Highlight.** Roblox limits the number of active Highlights. Use at most 1 or 2. This is an engine limit I did not confirm; check the Highlight reference.

## 3. Texture assets

**Safe without any ID: built-in engine textures.** These paths resolve to files in Roblox's own content folder, so they need no upload and carry no license risk:

- `rbxasset://textures/particles/sparkles_main.dds`: the Sparkles object's texture.
- `rbxasset://textures/particles/fire_main.dds`: the classic Fire texture.
- `rbxasset://textures/particles/smoke_main.dds`: the default smoke.

These come from DevForum posts, not an official page ([Recreating the classic Fire](https://devforum.roblox.com/t/recreating-the-classic-fire-object-in-a-particle-emitter/2885322), [textures for particle effects](https://devforum.roblox.com/t/textures-for-particle-effects/472340)). A reply warns that hard-coded paths are unlikely to change soon, but the textures could. The Roblox assets docs describe `rbxasset` as the local content folder ([Assets](https://create.roblox.com/docs/projects/assets)). I did not open the sparkle, fire or smoke files to confirm the pictures.

**Numeric `rbxassetid` IDs: none given.**

- I could not browse the Creator Store, so I cannot confirm any ID's owner or license.
- Unverified IDs that load wrong, are moderated, or are private break at runtime.
- Free flipbook packs exist on the DevForum ([2 Free Realistic Flipbook Particle Explosions](https://devforum.roblox.com/t/2-free-realistic-flipbook-particle-explosions/3035597), [Free cartoon particle effects](https://devforum.roblox.com/t/free-to-use-cartoon-particle-effects/244195)). Check each post's license text before using it. I have not.

**Recommended path.** A crescent arc, ring, streak and bolt are all simple white-on-transparent shapes. Draw each yourself (or generate it), upload to your own account via Studio's Asset Manager, and store the IDs in `Config.Vfx`. A polar-coordinates distort of a horizontal gradient bar gives the crescent, per the DevForum thread above. This removes any licensing doubt. The skill `rbx-import-asset` or the ForgeGUI image tools are options for generating them.

## Sources

- https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter
- https://create.roblox.com/docs/effects/particle-emitters
- https://create.roblox.com/docs/ui/2D-particle-emitters
- https://create.roblox.com/docs/reference/engine/classes/Beam
- https://create.roblox.com/docs/effects/beams
- https://create.roblox.com/docs/effects/trails
- https://create.roblox.com/docs/projects/assets
- https://devforum.roblox.com/t/crecent-sword-slash-effect/1113871
- https://devforum.roblox.com/t/how-would-i-go-making-this-crescent-trail/1099311
- https://devforum.roblox.com/t/creating-an-unkown-sword-slash-effect/927925
- https://devforum.roblox.com/t/recreating-the-classic-fire-object-in-a-particle-emitter/2885322
- https://devforum.roblox.com/t/textures-for-particle-effects/472340
- https://devforum.roblox.com/t/improve-the-performance-of-particleemitters/3547121
- https://devforum.roblox.com/t/does-the-particleemitter-rate-have-a-significant-affect-on-performance/3006334
- https://devforum.roblox.com/t/2-free-realistic-flipbook-particle-explosions/3035597
- https://devforum.roblox.com/t/free-to-use-cartoon-particle-effects/244195
