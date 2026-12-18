# Build reference: part-built characters and effects (Roblox)

Research for `docs/gdd/12-art-style.md` and `docs/gdd/03-heroes-summons.md`. Every row checked **2026-12-18**.

**Read first — one conflict.** GDD 12 says hero rigs use `welds`, "no Motor6D, no Humanoid", posed by CFrame in `Fx.luau`; this topic assumes Motor6D rigs. Both work: path A (as written) needs no Animator or animation assets; path B buys keyframed attacks for the 0.8 s squad swing at the cost of rig and asset plumbing. Also: R15 **avatars** no longer contain Motor6Ds (Avatar Joint Upgrade), so never scan player characters for one.

## 1. R6-style rigs from Parts with Motor6D

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Insert a base rig | https://create.roblox.com/docs/studio/rig-builder | official docs · 2026-12-18 | high | Avatar or Home tab → Character: "a legacy R6 rig consisting of 6 mesh objects" or R15 (15 mesh objects); only R15 takes layerable accessories. Base for `Assets.HeroRig`. |
| Joint semantics | https://create.roblox.com/docs/reference/engine/classes/Motor6D + `/JointInstance` | official docs · 2026-12-18 | high | "Motor6D joins two BaseParts (Part0 and Part1) together in an animatable way. The Transform property determines the offset." Inherited `C0`/`C1` are `CFrame`; also `Enabled`, `Part0`, `Part1`. |
| Naming rule | same Motor6D page | official docs · 2026-12-18 | high | Read-only `ChildName`/`ParentName`: "a rig's part names must line up with the names authored in its animations." Name parts once in the shared rig (`Heroes.luau`). |
| Status in 2026 | same page + https://devforum.roblox.com/t/avatar-joint-upgrade-for-physically-simulated-character-movement-is-now-live/4298561 | official docs + DevForum · 2026-12-18 | high / medium | "Superseded by AnimationConstraint for avatar/character rigs… Motor6D is no longer used by default for player characters when AvatarJointUpgrade is enabled"; "remains appropriate for non-avatar mechanical rigs". AJU post dated 2026-01-26 (author Homeomorph, no staff flag in API). Custom hero rigs: Motor6D still correct. |
| Build joints in Studio | https://create.roblox.com/store/asset/1274343708/RigEdit-Lite | Creator Store plugin · 2026-12-18 | medium | "view the joints in a rig, create new joints between parts, reset them, and also edit them." The plugin rigging threads recommend. |
| Editor rig checks | https://create.roblox.com/docs/animation/editor | official docs · 2026-12-18 | high | On a custom Motor6D rig, check `AssemblyRootPart` is the stationary part: "`PrimaryPart` does not set the assembly root." |

## 2. Animator / AnimationController

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Playback class | https://create.roblox.com/docs/reference/engine/classes/Animator | official docs · 2026-12-18 | high | "main class responsible for the playback and replication of Animations". `LoadAnimation(animation) → AnimationTrack`; also `GetTrackByAnimationId`, `GetPlayingAnimationTracks`, `StepAnimations` (command bar/plugin only). `LoadAnimation` "always creates a new AnimationTrack… may impact game performance if overused" → reuse by ID; the Animator must already be in Workspace or it errors. |
| Replication rule (critical) | same page | official docs · 2026-12-18 | high | "If the `Animator` is not a descendant of a player character, its animations must be loaded and started on the server to replicate." The Animator "must be initially created on the server"; a locally created one replicates nothing. |
| Rigs without Humanoid | https://create.roblox.com/docs/animation/using | official docs · 2026-12-18 | high | "create an `AnimationController` with a child `Animator`", then `animator:LoadAnimation(anim)` where `anim.AnimationId = "rbxassetid://…"`. |
| Deprecations | https://create.roblox.com/docs/reference/engine/classes/AnimationController + release-notes-453 | official docs · 2026-12-18 | high | On AnimationController, `LoadAnimation`, `GetPlayingAnimationTracks`, `AnimationPlayed` are Deprecated; release 453: "Deprecated Animator proxy APIs… Animator should be referenced directly instead." |
| Procedural layering | Animator `EvaluationThrottled` sample | official docs · 2026-12-18 | high | `neck.Transform = computeNeckRotation() * neck.Transform` in `RunService.PreSimulation`, guarded by `if not animator.EvaluationThrottled`. `PreferLodEnabled` defaults true (LOD for remote animators; `Workspace.ClientAnimatorThrottlingMode` is global). |

## 3. Studio Animation Editor and publishing

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Editor workflow | https://create.roblox.com/docs/animation/editor | official docs · 2026-12-18 | high | Timeline default 30 fps, seconds:frames ("0:15 indicates ½ second"); easing styles `Linear, Constant, CubicV2, Elastic, Bounce` × `In, Out, InOut`; 7 priorities `Core, Idle, Movement, Action, Action2, Action3, Action4` (`Enum.AnimationPriority`); Looping skips the last→first blend, so duplicate first keys. |
| Save vs publish | same page | official docs · 2026-12-18 | high | Save → `KeyframeSequence` in ServerStorage + `AnimSaves` ObjectValue (doesn't replicate). Publish to Roblox → Asset Configuration → "If the animation will be used in any group-owned game, select the group from the Creator field" → copy the asset ID from the Toolbox. Replacing a default character animation also needs the final keyframe renamed `End` (case-sensitive) — not needed for our rigs. |
| Pose-to-publish tutorial | https://create.roblox.com/docs/tutorials/use-case-tutorials/animation/create-an-animation | official tutorial · 2026-12-18 | high | "Until you publish an animation, it is stored locally to your place file and cannot be used in other games." Optional 24 fps; published assets are reused via Creator Dashboard → Development Items → Animations; walk cycle = Contact/Low/Passing/High. |
| Ownership / permissions | https://devforum.roblox.com/t/improving-animation-asset-permissions/3852101 | staff DevForum (Roblox_Staff, 2025-07-31) · 2026-12-18 | high | Animations are "Restricted" like Audio & Video and "cannot be changed to Open Use"; grant an experience permission in Creator Hub → Permissions → Assets (comma-separated IDs); "no need for transferring Animations between accounts anymore"; game grants are permanent. |
| Re-upload tool | https://github.com/evaera/roblox-animation-transfer | repo · MIT · 54★ · 2023-07 · 2026-12-18 | medium | "Transfers Roblox animations from one owner to another." Pre-dates the 2025 permission change; likely unnecessary now. |
| Transfer doc | URL UNVERIFIED (search snippet `create.roblox.com/docs/en-us/projects/transfer-animations`; every path I fetched 404'd) | official docs · 2026-12-18 | low | Snippet: "animations are locked to experiences owned by users who also own those animations." Rule confirmed by the staff post above; re-check the URL before citing. |

## 4. Procedural posing with TweenService / Motor6D C0

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| What can be tweened | https://create.roblox.com/docs/reference/engine/classes/TweenService | official docs · 2026-12-18 | high | `TweenService:Create(instance, tweenInfo, propertyTable)`; tweenable types: `number, boolean, CFrame, Rect, Color3, UDim, UDim2, Vector2, Vector2int16, Vector3, EnumItem` → `Motor6D.C0` tweens directly: `TweenService:Create(motor, ti, {C0 = base * offset})`. Also `GetValue`, `SmoothDamp`. |
| Transform vs C0 | https://create.roblox.com/docs/reference/engine/classes/Motor6D | official docs · 2026-12-18 | high | "It is recommended to use this property [`Transform`] for custom animations rather than `C0` and `C1`." But Transform writes are batched "after `RunService.PreSimulation`" and an Animator "will usually be overwritten every frame" — playing animations fight `Transform`; `C0`/`C1` apply immediately and coexist with tracks. |
| Coexisting with tracks | https://devforum.roblox.com/t/procedural-animation-what-it-is-and-how-to-do-it/564782 | community (Tasama, 2020-05-08, ~23k inbound links) · 2026-12-18 | medium | "By using the `C0` of a motor6D, we can allow for regular animations to play at the same time as procedural ones." Keep `savedBaseCFrame` and multiply offsets off it (`goal = savedBase * CFrame.Angles(math.rad(x), …)`). Its `CFrameValue` bridge is legacy — docs now list CFrame as tweenable. Replication caveat: "as long as you aren't tweening on the server, everything should be fine." |
| CFrame maths | https://devforum.roblox.com/t/basics-of-cframe-multiplication-and-weldsmotor6dsjoint-instances/1682079 | community (dthecoolest, 2022-02-26, ~4.3k inbound links) · 2026-12-18 | medium | Joint-space vs world CFrame for `C0`/`C1`, radians (`math.rad`), `CFrame.fromOrientation`. Serves `Fx.luau` CFrame posing. |

## 5. Beams and Trails for blade swings

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Beam API | https://create.roblox.com/docs/reference/engine/classes/Beam | official docs · 2026-12-18 | high | `Attachment0`/`Attachment1`, `Width0`/`Width1`, `CurveSize0`/`CurveSize1`, `Segments` (sample sets 10, "default curve resolution"), `FaceCamera`, `Color` (ColorSequence), `Transparency` (NumberSequence), `LightEmission` 1 = additive with `LightInfluence` 0, `TextureMode` `Enum.TextureMode.Wrap` + `TextureLength`, `ZOffset` layering (0 / 0.01 / 0.02), method `SetTextureOffset`. |
| Trail API | https://create.roblox.com/docs/effects/trails + `/classes/Trail` | official docs · 2026-12-18 | high | "creates a trail between and behind two Attachment objects as they move through space… such as a sword slashing through the air." Needs both attachments or it stops rendering; attachment spacing = trail width. `Lifetime` (seconds), `MaxLength`/`MinLength`, `WidthScale` (NumberSequence), `TextureMode` `Wrap`/`Static`/`Stretch`, `FaceCamera`, `Trail:Clear()`. |
| Serves | GDD 12 blade glow (8 levels), GDD 03 Shiny sparkle trail | local | — | One pooled Trail on the blade part, `Color`/`TextureLength` per hero from the palette: 11 looks, one model. |

## 6. Highlight

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| API | https://create.roblox.com/docs/reference/engine/classes/Highlight | official docs · 2026-12-18 | high | `Adornee` (Instance), `FillColor`/`OutlineColor` (Color3), `FillTransparency`/`OutlineTransparency` (0–1), `DepthMode` = `Enum.HighlightDepthMode.AlwaysOnTop` (0) or `Occluded` (1), `Enabled`. |
| Limits and cost | https://create.roblox.com/docs/effects/highlighting | official docs · 2026-12-18 | high | "Studio only displays 255 simultaneous Highlight instances on the client-side… additional Highlight instances are silently ignored." A disabled Highlight still takes a slot → delete it. Add/remove "can cause a geometry rebuilding step" → change properties instead. First visible highlight costs "up to 1 millisecond of GPU time on mobile"; off-screen or fully transparent = no cost. Serves the `weakStartUtc` weak-point window (GDD 09/12): one Highlight, toggled, never created per window. |

## 7. ParticleEmitter flipbooks

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Flipbook setup | https://create.roblox.com/docs/effects/particle-emitters | official docs · 2026-12-18 | high | `Enum.ParticleFlipbookLayout`: `None`, `Grid2x2` (4 frames), `Grid4x4` (16), `Grid8x8` (64), `Custom` (`FlipbookSizeX`/`FlipbookSizeY`). `FlipbookFramerate` is a NumberRange "with a maximum of 30 frames per second"; plus `FlipbookMode`, `FlipbookStartRandom`. Leave transparent spacing between frames. |
| Budgets | same page | official docs · 2026-12-18 | high | `Rate`: "up to 400 particles per second (100 per second on mobile)". `Lifetime` caps at 20 s. `LightEmission` 0 = normal blend, 1 = additive. "clients automatically deactivate flipbooks when they are low on memory… Reusing textures costs less memory than using unique textures." Serves the 4 Ultimate templates (GDD 12) with emitters kept in `Pools.luau` (GDD 09: no `Instance.new` in hot loops). |

## 8. Creator Store licensing (images and sounds)

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Using store assets | https://create.roblox.com/docs/production/creator-store | official docs · 2026-12-18 | high | Saved assets are reusable "in any of your projects." Distribute freely any "Model, Plugin, MeshPart, Decal, or audio asset that you have created and uploaded"; first-time audio distribution needs all legal agreements enabled. Caps per 30 days: verified 200 image / 100 audio, unverified 10 / 10. |
| Permission model | https://create.roblox.com/docs/projects/assets/privacy | official docs · 2026-12-18 | high | `Restricted` = grant required; `Open Use` = anyone. "Restricted assets must be explicitly granted permission before they are visible or audible at runtime." Asset Privacy only changes defaults for Images, Decals, Meshes (Open Use); Audio and Animations "have their own creation defaults". Game grants permanent; Open Use irreversible; your own assets always work in your own games. |
| Sound import rules | https://create.roblox.com/docs/audio/assets | official docs · 2026-12-18 | high | Creator Store holds "more than 100,000 professionally-produced sound effects and music tracks" free to use. Import needs legal rights; `.mp3/.ogg/.wav/.flac`, "less than 20 MB in size and 7 minutes in duration", ≤48 kHz, mono/stereo. Free imports per 30 days: 2,000 ID-verified, 100 unverified; after moderation "you can reuse them in any project on the platform." |
| Serves | `Config/Sounds.luau`, `darknessMaskId` in `Config/Zones.luau`, decal faces (GDD 12) | local | — | Safest: upload our own faces/textures/sounds (own assets always work), or take Creator Store audio and add the experience's universe ID on the asset's Permissions page if a sound silently fails. |

## 9. Part-built character tutorials

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| End-to-end | https://create.roblox.com/docs/tutorials/use-case-tutorials/animation/create-an-animation | official · 2026-12-18 | high | Rig → 4 key poses per step → loop test (0.25×/0.5×, camera views) → Publish. Best onboarding for whoever animates the squad swing. |
| Rigging parts | https://devforum.roblox.com/t/basics-of-cframe-multiplication-and-weldsmotor6dsjoint-instances/1682079 | community · 2026-12-18 | medium | Clearest Motor6D/weld CFrame reference; `C0` as the joint rest pose. |
| Procedural animation | https://devforum.roblox.com/t/procedural-animation-what-it-is-and-how-to-do-it/564782 | community · 2026-12-18 | medium | Tween-based pose machines, blending caveats, replication warning. |
| Tooling | https://create.roblox.com/store/asset/1274343708/RigEdit-Lite + https://create.roblox.com/docs/studio/rig-builder | plugin + official · 2026-12-18 | medium / high | RigEdit Lite to create Motor6Ds by hand; Rig Generator for the sanctioned starting rig before we swap in chibi Parts. |

## Gaps (could not confirm)

- No official "build a character from Parts only" tutorial: the official rig-authoring page (`/docs/art/modeling/rig-a-humanoid-model`) is Blender-based, excluded by the no-Blender rule; official tutorials start from pre-built R15 rigs.
- `docs/projects/transfer-animations` URL UNVERIFIED — 404 on every path tried; the ownership rule itself is confirmed by the 2025 staff post.
- No suitable open-source rig repo: GitHub searches (Roblox + rig/Motor6D/animation, stars desc) returned AI toolkits; nearest was `evaera/roblox-animation-transfer` (MIT, 54★, 2023).
- Tweening `Motor6D.C0` specifically is inferred from the official tweenable-type list plus community usage; no official page shows `TweenService:Create(motor, …, {C0 = …})`.
- Avatar Joint Upgrade "mandatory by Feb 2026" claims come only from third-party news (low trust); the one dated primary source verified here is the 2026-01-26 DevForum post.
- SurfaceAppearance (task: not needed) and the animation Open Cloud upload API were not researched.
