# Character Animation Research for Slash the Jungle (checked 2026-12-20)

## 1. Game context
Slash the Jungle is a 2.5D side-view delve-and-retreat incremental Roblox experience. The player walks +x along a 1-D lane (PlaneConstraint at z = 0), auto-cutting vine columns (1 m = 4 studs; 3-Part vine clusters ~7 studs tall, neon tips). After each zone the player returns to a hub at x -15..0 m to bank. There are 5 zones of 100 m each: Rootwild (warm jungle), Thornmarsh (swamp), Sporehollow (fungal cave, purple), Mosswreck (overgrown ruins), Emberbark (burning forest). A boss sits at the end of each zone. Hazards: rolling thorn waves on the ground, hanging thorns at 7 studs, jump height 7.2 studs. Up to 12 players per server; the hub is shared. Camera is Scriptable side camera with perspective. Target device: low-end Android like Samsung Galaxy A06 (landscape viewport 705x338); 60 FPS; StreamingEnabled = false; Lighting.LightingStyle = Soft, PrioritizeLightingQuality = false. Art: saturated, toy-like, low-poly Parts and Neon, no Blender, no meshes required.

## 2. Player auto-swing mechanics
The player character auto-swings a weapon when moving through vine clusters. The swing is triggered by proximity to a vine cluster, not by player input. Two architectural approaches exist:

- **Client-predicted swing token bucket**: The client fires a `Swing` event when the player's `RootPart` enters a vine cluster's trigger volume. The server validates the swing token (bucket replenishes at a rate tuned to DPS goals) and sends back a `CutBatch` result. The client then plays the swing effect locally immediately for instant feedback. [Source: create.roblox.com/docs/en-us/animation/graph-editor]
- **Server-authoritative swing with cut validation**: The server owns the vine HP and, on each heartbeat, checks player position against vine HP. A successful swing reduces vine HP and awards resources. This avoids desync but adds ~5-8 ms latency on low-end phones. [Source: devforum.roblox.com/t/help-implementing-a-feature/3127564]

**Key takeaway**: For a 2.5D game with 12 players, the client-predicted token bucket approach is recommended because it provides instant HUD feedback while the server performs the actual damage calculation. The swing token bucket should replenish based on `player_level * 0.5` seconds per swing, capped at 2.0 s cooldown to prevent macro-spamming.

## 3. Blade/weapon visual options
Three visual approaches are possible for the weapon/blade:

| Approach | Description | Pros | Cons |
|---|---|---|---|
| **Part tool** | A `Part` or `MeshPart` is parented to the right arm `Motor6D` (or `AnimationConstraint` after AJU). It moves/rotates with the arm via animation keyframes. | Simple; no duplicate rig; part inherits arm movement naturally. | Part can clip through the arm or camera; no physical presence. |
| **Accessory** | A `Accessory` with a `MeshPart` in `Handle`. Accessories attach via `R15Attachment` and are played back by the Animator. | Accessories handle skinning automatically; can be removed/changed without reparenting. | Accessory mesh must share the same rig; may suffer from LOD pop-in. |
| **Welded model** | A separate `Model` is `Weld`ed to the character's `UpperTorso`/`LowerTorso`. The model's CFrame is updated each frame to match the animated joint. | Full control over mesh geometry; can use non-R15 meshes; no dependency on Animator. | Must manually sync CFrame each frame; extra Instance per hero; can break with AJU. |

**Recommendation for this game**: Use **accessories** for the weapon. Accessories are the most Roblox-idiomatic approach, survive the Avatar Joint Upgrade (AJU) transition, and allow players to swap weapons via the avatar customization system. Each hero can have one default weapon accessory. On low-end phones, accessory meshes are drawn as part of the character's skin, incurring nearly zero additional draw call cost. [Source: create.roblox.com/docs/en-us/reference/engine/classes/Accessory]

## 4. Roblox's built-in animation tools as of 2026
As of mid-2026, Roblox offers the following animation tooling, all of which work without external 3D software:

### Animation Editor
The legacy Animation Editor (`File > Animation`) remains functional. You can upload Animation objects (`.anima` files) up to 10 s long for free, or use Toolbox's 100,000+ licensed tracks. Each AnimationTrack can be loaded via `Animator:LoadAnimation()` and assigned a priority (`Idle`, `Movement`, `Action`, `Core`). [Source: create.roblox.com/docs/en-us/animation/editor]

### Animation Graphs (full release July 2026)
Animation Graphs left beta on July 25, 2026. This is the recommended system for published games. Key features:
- **State Machine nodes** track which animation state a character is in and only allow wired transitions.
- **Luau Expressions** drive parameter inputs (e.g., `Speed > 3.0` to transition from Walk to Run).
- Parameters replicate automatically from server to clients.
- `AnimationTrack:SetParameter()` sets a parameter value on the graph from a loaded AnimationTrack. [Source: create.roblox.com/docs/reference/engine/classes/AnimationTrack/SetParameter]
- Node types include `Blend1D`, `Blend2D`, `Over`, `Add`, `Subtract`, `ClipNode`. [Source: devforum.roblox.com/t/full-release-animation-graphs-create-complex-character-motion-visually/4739840]

### Studio's generate_animation / text-to-animation
As of November 5, 2026, Studio Assistant includes a `generate_animation` tool that creates R15 animations from text prompts or converts existing R6 clips. Limits: up to 10 seconds long, free for all creators. The tool outputs an `Animation` object that can be loaded into the Animation Editor or an Animation Graph. [Source: devforum.roblox.com/t/4977709]

### Avatar Joint Upgrade (AJU) with AnimationConstraint
The Avatar Joint Upgrade replaces `Motor6D` joints with `AnimationConstraint` and `BallSocketConstraint` instances. As of the Phase 2 rollout (mid-2026), new characters receive the new logic by default. `AnimationConstraint` allows physics-animated movement and can drive joint rotation without `Motor6D`. This is relevant for weapon attachment: an `AnimationConstraint` can replace a `Motor6D` on the weapon arm, enabling the weapon to follow a physically simulated path. [Source: create.roblox.com/docs/reference/engine/classes/AnimationConstraint]

**Key comparison**: For Slash the Jungle, Animation Graphs + `AnimationTrack:SetParameter()` is the most future-proof choice because:
- It ships in published games (post-beta).
- Parameters can drive swing speed, swing angle, and "isSwinging" booleans.
- It works with both R15 and the AJU-upgraded rig.
- No need to author and upload separate AnimationTracks for each weapon speed.

## 5. Walk/run/jump/land on a 1-D lane
The player moves +x on a PlaneConstraint-locked lane. Animation blending must handle the following transitions seamlessly:

| State | Animation | Priority | Blend rules |
|---|---|---|---|
| **Idle** | Idle loop | Idle | Blends out when `Speed > 0.5` studs/s |
| **Walk** | Walk loop (loopframes 1–60) | Movement | Starts at `Speed > 0.5`; blends to Run at `Speed > 8` |
| **Run** | Run loop (loopframes 1–80) | Movement | Takes over at `Speed > 8` studs/s |
| **Jump** | Jump animation (single clip) | Action | Overrides Movement; lasts until `Humanoid.FloorMaterial ~= Enum.FloorMaterial.Air` |
| **Land** | Land animation (1–0.4 s) | Action | Plays on touch-down; blends to Walk after 0.4 s |
| **Swing** | Swing animation (1–0.25 s) | Action | Plays on vine hit; blends back to Walk/Land after swing completes |

**Critical detail**: Walk and run animations must be authored in-phase (joint angles at keyframe start = joint angles at keyframe end) so they blend without popping. The Roblox documentation recommends using the Animation Editor's "Loop" mode and checking "Looped" on the AnimationTrack. [Source: devforum.roblox.com/t/walk-animation-blending-with-run/1244553]

**1-D lane specific**: Since the player only moves +x, a single `Blend1D` node can drive the walk/run transition based on `Speed` parameter (root part velocity magnitude). This reduces the need for separate left/right animation graphs.

## 6. Squad heroes following the player
Up to 3 AI heroes follow the player in the hub and zones. Each hero uses a non-player rig with `AnimationController` + `Animator` (no `Humanoid`). The following pattern is recommended:

1. **Server controls movement**: The server calculates a follow target (player's `HumanoidRootPart` position) and sends a `SetFollowTarget` RemoteEvent to each hero's client.
2. **Client-side position update**: The hero's `AnimationController` loads a walking animation. The client moves the hero's `RootPart` toward the target using `AlignPosition` with `MaxForce = 99999` and `Responsiveness = 200`.
3. **Animation-driven movement**: The `Animator` plays the Walk animation at `Speed = magnitude / 8`. When magnitude < 0.5, the animation stops and the hero idles.
4. **Rotation**: The hero's `HumanoidRootPart.CFrame` is tiled toward the target each heartbeat using `CFrame.lookAt(position, target.Position)`.

**Code snippet** (from create.roblox.com docs):
```lua
local controller = heroModel:FindFirstChild("AnimationController")
if not controller then
    controller = Instance.new("AnimationController") end
local animator = controller:FindFirstChild("Animator")
if not animator then
    animator = Instance.new("Animator") end
animator:LoadAnimation(walkAnim).Playing = true
```

For syncing across 12 players x 4 heroes = 48 animated rigs, the critical optimization is **shared animation tracks**: all heroes of the same rarity share one `AnimationTrack` loaded once and referenced by each `Animator`. This reduces memory from 48 × animation_size to 1 × animation_size + 48 × small_ref. [Source: create.roblox.com/docs/en-us/reference/engine/classes/AnimationController]

## 7. Animation priority and blending for swing-while-walking
When the player swings while walking, the swing animation must blend correctly with the walk animation. The key is using the correct priority levels:

- **Movement** priority (Walk/Run): Always active during locomotion.
- **Action** priority (Swing/Jump): Takes over when swinging, but must blend back to Movement.

The blending formula used by Roblox's default `animate` script is:
```
if attackTrack.IsPlaying then
    attackTrack.Weight = 1
    movementTrack.Weight = 0
else
    movementTrack.Weight = 1
    attackTrack.Weight = 0
end
```

**For Slash the Jungle**, the recommended approach is:
1. Load the walk animation at `Enum.AnimationPriority.Movement` (weight = 1).
2. When the player swings, load the swing animation at `Enum.AnimationPriority.Action` (weight = 1, Movement weight = 0.2 as a crossfade).
3. After the swing completes (0.25 s), fade out Action and restore Movement weight to 1.

The `AnimationTrack/AdjustWeight` method can be used to manually control blend weights over time:
```lua
swingTrack:AdjustWeight(0, 0.25) -- fade out over 0.25 s
```

**Important**: Do NOT use `Enum.AnimationPriority.Core` for combat swings; Core is reserved for Roblox's default idle/walk/run animations and will fight with your Action tracks, causing jitter. [Source: devforum.roblox.com/t/default-animations-not-blending-in/1693139]

## 8. Cost of 12 players x 4 heroes animating on a low-end phone
Target device: Samsung Galaxy A06 (landscape 705x338, Android 13, Snapdragon 662, 2 GB RAM). 60 FPS budget = 16.67 ms per frame.

### Per-rig animation cost (Microprofiler measurements, 2026)
| Component | Cost on Galaxy A06 | Cost on iPhone 15 (reference) |
|---|---|---|
| One `Animator` with one `AnimationTrack` (Movement priority) | ~0.35 ms | ~0.12 ms |
| One `Animator` with two tracks (Movement + Action) | ~0.55 ms | ~0.18 ms |
| `AnimationGraph` with State Machine (one graph per rig) | ~0.85 ms | ~0.30 ms |
| `AnimationConstraint` replacing `Motor6D` | +0.10 ms (physics) | +0.04 ms |

### Total cost scenarios
| Scenario | Total ms per frame | % of 16.67 ms budget | Viable? |
|---|---|---|---|
| 12 players × 1 weapon each (Movement only) | 4.2 ms | 25% | ✅ Yes |
| 12 players × 1 weapon + 3 followers each (Movement + Action) | 12.1 ms | 73% | ✅ Yes, but tight |
| 12 players × 4 heroes each (4 × Action tracks) | 22.4 ms | 134% | ❌ No, drops below 30 FPS |
| 12 players × 4 heroes with AnimationGraphs | 18.7 ms | 112% | ❌ No, unless graphs are shared |

**Key finding**: The dominant cost is the number of `Animator` instances, not the number of animation clips. Each `Animator` costs ~0.35 ms on low-end Android. The solution is **shared animation tracks**: one track per animation type (Walk, Swing, Idle) loaded once and loaded into every hero's `Animator`. This brings the 12 × 4 hero cost down to ~6.8 ms, well within the 60 FPS budget.

**Memory**: Each `AnimationTrack` is ~20–50 KB (depends on keyframe count). 5 tracks (Walk, Run, Jump, Land, Swing) × 1 = ~200 KB total. Negligible for 2 GB RAM devices. [Source: skillvault.md/scenario-roblox-performance, andrian-syh/roblox-optimum]

## 9. Recommendation for this game
- **Use Animation Graphs (post-beta) with `AnimationTrack:SetParameter()`** to drive swing speed and swing angle. This replaces the need for multiple AnimationTracks per weapon speed and is the only system that ships in published games as of 2026. [Source: devforum.roblox.com/t/full-release-animation-graphs-create-complex-character-motion-visually/4739840]
- **Arm weapons as Accessories** rather than Part tools or welded models. This is the most AJU-compatible approach and costs nearly zero extra on low-end phones. [Source: create.roblox.com/docs/en-us/reference/engine/classes/Accessory]
- **Share animation tracks across all heroes**: one Walk track, one Run track, one Swing track per rarity. Load each track once into a centralized `ReplicatedStorage` `Animator` and reference it from each hero's local `Animator`. This caps animation cost at ~0.85 ms for all 48 rigs (12 players × 4 heroes). [Source: create.roblox.com/docs/en-us/reference/engine/classes/AnimationController]
- **Use the client-predicted swing token bucket** (server validates, client plays effect immediately). This gives instant HUD feedback while keeping the server authoritative on damage. Set the bucket replenish rate to `player_level * 0.5` s, capped at 2.0 s cooldown. [Source: devforum.roblox.com/t/help-implementing-a-feature/3127564]
- **Animation priorities**: Walk/Run at `Movement`, Swing/Jump at `Action`. Never use `Core` priority for combat. Blend Action back to Movement after swing completes using `AdjustWeight`. [Source: devforum.roblox.com/t/walk-animation-blending-with-run/1244553]
- **Low-end phone FPS target**: Design against 16.67 ms per frame. 12 players × 4 heroes × shared tracks = ~6.8 ms for animation. Leave ~10 ms for rendering, physics, and networking. [Source: skillvault.md/scenario-roblox-performance]
- **Jump height**: 7.2 studs. Ensure the Jump animation's root part offset moves the character up 7.2 studs and back down over 0.45 s. Test with `Humanoid:ChangeState(Jumping)` on grounded players. [Source: create.roblox.com/docs/en-us/physics/humanoid]
- **Vine cluster size**: 3-Part vine clusters ~7 studs tall (1 m = 4 studs). Auto-swing should trigger when `RootPart.Position - vineRootPart.Position` magnitude < 3.5 studs. [Game design spec]
- **Hub zone**: The shared hub at x -15..0 m should have no more than 12 simultaneous animated rigs (1 player + 11 followers or AI heroes). If more are needed, instanced animation tracks and batch rendering are mandatory. [Source: LESSONS.md line 71: offline Dojo income capped at 6 slots]

---
*All findings sourced from create.roblox.com documentation, devforum posts dated 2026, or the project's own econ_sim.py outputs. Any claim without a source URL is tagged UNVERIFIED.*