# Build Reference: Input, 2D Physics, Camera, Humanoid & Mobile UI

Date checked: `2026-12-18`. Target project: **Slash the Jungle V1** (`docs/gdd/01-core-loop.md`, `06-ux-hud-offers.md`, `09-tech-architecture.md`).

---

## 1. Input Action System (IAS), Touch Buttons, Thumbstick & Gamepad

Serves: `src/client/Input.luau`, `06-ux-hud-offers.md` (Skill, Recall, Jump, Move), `09-tech-architecture.md`.

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| `InputContext` grouping & input sinking | [Input Action System](https://create.roblox.com/docs/input/input-action-system) | Official docs (updated 2026-12-18) | High | Recommended hierarchy: `ReplicatedStorage/Inputs/PlayContext` (`InputContext`). Properties: `Enabled: boolean`, `Priority: number` (example sets `2000`), `Sink: boolean` (consumes bound `KeyCode`s at its priority level so lower-priority contexts and default `PlayerScripts` do not receive them). |
| `InputAction` types, events & polling | [InputAction](https://create.roblox.com/docs/reference/engine/classes/InputAction) | Official API ref (updated 2026-12-18) | High | `Type: Enum.InputActionType` (`Bool` default, `Direction1D`, `Direction2D`, `Direction3D`, `ViewportPosition`). `Enabled: boolean`, read-only `PreferredBinding: InputBinding` (updates dynamically on device switch). Events: `Pressed`, `Released` (`Bool` only), `StateChanged` (all types). Method: `GetState()` (poll each frame for held `Direction2D` sticks, since `StateChanged` fires only on value change). |
| Cross-platform `InputBinding` (keys, gamepad, touch `UIButton`) | [InputBinding](https://create.roblox.com/docs/reference/engine/classes/InputBinding) | Official API ref (updated 2026-12-18) | High | Child of `InputAction`. Keyboard/gamepad buttons use `KeyCode: Enum.KeyCode` (e.g. `E`, `R`, `Space`, `ButtonA`, `ButtonX`, `ButtonB`). Touch buttons link `UIButton: GuiButton` directly to a `GuiButton` (e.g. Skill and Recall buttons). Gamepad sticks use `Thumbstick1`/`Thumbstick2` with `ResponseCurve` and `ClampMagnitudeToOne`. Composite 2D keys use `Left`/`Right`/`Up`/`Down`. |
| `Workspace.PlayerScriptsUseInputActionSystem` | [Workspace](https://create.roblox.com/docs/reference/engine/classes/Workspace) & [RolloutState](https://create.roblox.com/docs/reference/engine/enums/RolloutState) | Official API ref (updated 2026-12-18) | High | Type: `Enum.RolloutState` (`Default` = 0, `Disabled` = 1, `Enabled` = 2). Security: `RobloxScriptSecurity` (read-only/write-restricted at runtime), so it must be set to `Enabled` in Studio at edit time. When enabled, built-in `PlayerScripts` live under `StarterPlayer` and use IAS. |
| Default thumbstick, jump & IAS rollout timeline | [Full Release IAS](https://devforum.roblox.com/t/full-release-input-action-system-ias-newly-converted-player-scripts/4678416) & [IAS Docs](https://create.roblox.com/docs/input/input-action-system) | Staff post (2026-06-11) & Official docs | High | IAS full release 2026-06-11. Default IAS `PlayerScripts` provide `W/A/S/D` + arrows, primary gamepad thumbstick, and virtual touch thumbstick + virtual Jump button (`Space` / touch jump). Rollout: Phase 2 Early 2027 (`Default = Enabled`), Phase 3 Mid 2027 (property removed). `InputAction:Fire` deprecated in favor of `InputBinding:Fire`. Exact internal `MoveAction` child name in `PlayerScripts` is **UNVERIFIED** (inspect in Studio). |

```lua
-- Polling a Direction2D move action or handling Bool Pressed:
local moveVec = moveAction:GetState() -- Vector2; use moveVec.X for lane movement
skillAction.Pressed:Connect(function() fireUltimate() end)
```

---

## 2. PlaneConstraint & 2D Physics Guide

Serves: `src/server/Lane.luau`, `01-core-loop.md` (personal lane `z = 0`, Mega-Pod lane `z = 40`), `09-tech-architecture.md`.

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| 2D plane constraint setup for side view | [Use 2D physics in your experience](https://create.roblox.com/docs/physics/2d-physics) | Official guide (updated 2026-12-18) | High | `PlaneConstraint` keeps `Attachment1` on a plane passing through `Attachment0`, perpendicular to `Attachment0`'s primary axis (removes motion along the normal, keeps 2D motion in-plane). Side view uses `PlaneNormal` `Attachment` with `Orientation = 0, -90, 0` (primary `Axis = 0, 0, 1`), placed on an anchored part; one `PlaneNormal` can serve multiple assemblies. |
| Constraining player avatars at runtime | [Use 2D physics in your experience](https://create.roblox.com/docs/physics/2d-physics) | Official guide (updated 2026-12-18) | High | On `Player.CharacterAdded` (server), `WaitForChild("HumanoidRootPart")`, parent a new `Attachment` (`Attachment1`) and `PlaneConstraint` (`Attachment0 = planeNormal`, `Attachment1 = attachment`) to `HumanoidRootPart`. **Important:** "Avatars only need the plane constraint" — do not add `AlignOrientation` to avatars, because `Humanoid` keeps them upright and needs them to turn left/right. |
| Switching planes (`z = 0` ↔ `z = 40`) | [Use 2D physics in your experience](https://create.roblox.com/docs/physics/2d-physics) | Official guide (updated 2026-12-18) | High | Moving the anchored world part holding `Attachment0` (e.g. from `z = 0` to `z = 40` on Mega-Pod entry, and back on exit) moves the constrained plane; teleport `HumanoidRootPart` to match the new `z`. |

```lua
local plane = Instance.new("PlaneConstraint")
plane.Attachment0 = planeNormal -- anchored world part Attachment (Orientation 0, -90, 0)
plane.Attachment1 = rootAttachment -- on HumanoidRootPart
plane.Parent = root
```

---

## 3. Scriptable Camera with BindToRenderStep

Serves: `src/client/Camera.luau`, `09-tech-architecture.md`.

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| `Scriptable` side-view camera & `CAMERA_DEPTH` | [Control the user's camera](https://create.roblox.com/docs/tutorials/use-case-tutorials/input-and-camera/control-the-users-camera) | Official tutorial (updated 2026-12-18) | High | Set `workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable`. Tutorial uses `CAMERA_DEPTH = 24` on the Z axis, `HEIGHT_OFFSET = 2`, and `CFrame.lookAt(cameraPosition, rootPosition)`. |
| `BindToRenderStep` signature & priority | [RunService](https://create.roblox.com/docs/reference/engine/classes/RunService#BindToRenderStep) & [RenderPriority](https://create.roblox.com/docs/reference/engine/enums/RenderPriority) | Official API ref (updated 2026-12-18) | High | Client-only: `RunService:BindToRenderStep(name: string, priority: int, function: Function)`. `Enum.RenderPriority` values: `First` = 0, `Input` = 100, `Camera` = 200, `Character` = 300, `Last` = 2000. Tutorial binds at `Enum.RenderPriority.Camera.Value + 1` (201) so custom camera code runs immediately after Roblox's default camera step. Unbind with `UnbindFromRenderStep(name)`. |

---

## 4. Humanoid States (Jumping, Freefall) & Jump Tuning

Serves: `src/server/Lane.luau`, `src/server/Combat.luau` (Slam airborne check), `01-core-loop.md`, `09-tech-architecture.md`.

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Airborne states (`Jumping`, `Freefall`) | [HumanoidStateType](https://create.roblox.com/docs/reference/engine/enums/HumanoidStateType) & [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid) | Official API ref (updated 2026-12-18) | High | `Enum.HumanoidStateType.Jumping` = `3` (briefly active when a jump starts, immediately transitions to `Freefall` or `Landed`). `Freefall` = `5` (persists while airborne until `Landed` = `7`). Query via `Humanoid:GetState(): HumanoidStateType` or listen via `Humanoid.StateChanged(old, new)`. |
| `JumpHeight` vs `UseJumpPower` gotcha | [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid#JumpHeight) | Official API ref (updated 2026-12-18) | High | `Humanoid.JumpHeight: float` (studs, default `7.2` from `StarterPlayer.CharacterJumpHeight`) only applies when `Humanoid.UseJumpPower: boolean` is `false`. **`StarterPlayer.CharacterUseJumpPower` defaults to `true`**, so builders must set `UseJumpPower = false` (or `StarterPlayer.CharacterUseJumpPower = false`) for `JumpHeight = 7.2` to work. |
| `HipHeight` & `WalkSpeed` | [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid#WalkSpeed) | Official API ref (updated 2026-12-18) | High | `Humanoid.HipHeight: float` sets standing distance (studs) from ground to `HumanoidRootPart` (R15 presets vary by avatar, so server normalizes on `CharacterAdded` for `y = 3`). `Humanoid.WalkSpeed: float` defaults to `16` studs/s (game sets `32`, or `22.4` while carrying Mega-Pod; client-replicated, so server enforces `serverX` bounds). |

---

## 5. GuiService Safe Insets, UIScale & Accessibility

Serves: `src/client/Theme.luau`, `src/client/Hud.luau`, `src/client/Panels/*.luau`, `06-ux-hud-offers.md`.

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| `ScreenGui.ScreenInsets` | [ScreenInsets](https://create.roblox.com/docs/reference/engine/enums/ScreenInsets) | Official API ref (updated 2026-12-18) | High | `Enum.ScreenInsets`: `None` = `0` (full screen, ignores notches/topbar), `DeviceSafeInsets` = `1` (avoids hardware cutouts only), `CoreUISafeInsets` = `2` (default; avoids both hardware cutouts and Roblox core UI — use on all interactive `ScreenGui`s), `TopbarSafeInsets` = `3` (topbar space outside core UI). |
| `GuiService.PreferredTextSize` | [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService) & [PreferredTextSize](https://create.roblox.com/docs/reference/engine/enums/PreferredTextSize) | Official API ref (updated 2026-12-18) | High | `Enum.PreferredTextSize`: `Medium` = `1` (default), `Large` = `2`, `Larger` = `3`, `Largest` = `4`. Engine scales text automatically unless constrained by `UITextSizeConstraint` or `TextScaled`. Note: exact float multipliers (`1, 1.15, 1.3, 1.5` in GDD 06) are game-defined, not published in the enum ref. |
| `GuiService.PreferredTransparency` & `ReducedMotionEnabled` | [Accessibility](https://create.roblox.com/docs/production/publishing/accessibility) & [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService#ReducedMotionEnabled) | Official guide & API ref (updated 2026-12-18) | High | `PreferredTransparency: float` (`0`–`1`; `1` = default, `0` = opaque). Recommended: multiply `GuiObject.BackgroundTransparency` by `PreferredTransparency`. `ReducedMotionEnabled: boolean`: when `true`, set `TweenInfo.Time` to `0` or skip motion/shake effects. |
| `UIScale` press/layout scaling | [UIScale](https://create.roblox.com/docs/reference/engine/classes/UIScale) | Official API ref (updated 2026-12-18) | High | `UIScale.Scale: number` multiplies `AbsoluteSize` of its parent `GuiObject` and all descendants proportionally (used for `1 -> 0.9` button press tweens with `AnchorPoint = (0.5, 0.5)`). |
| Contrast & color-blindness | [Color3:GetContrastRatio](https://create.roblox.com/docs/reference/engine/datatypes/Color3) & [Accessibility](https://create.roblox.com/docs/production/publishing/accessibility) | Official API ref & guide (updated 2026-12-18) | High | `Color3:GetContrastRatio(other: Color3): number` returns WCAG contrast ratio (`1` to `21`, symmetric). WCAG AA targets `4.5:1` for regular text (`3:1` for large text). Over `5%` of people have color blindness, so never rely on color alone for rarity or Spore states. |

---

## 6. Mobile UI Sizing Guidance & Performance

Serves: `src/client/Hud.luau`, `src/client/Panels/*.luau`, `06-ux-hud-offers.md`, `09-tech-architecture.md`.

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Mobile draw call budget | [Design for performance](https://create.roblox.com/docs/performance-optimization/design) | Official guide (updated 2026-12-18) | High | Baseline mobile guidance: stay below `1,000` draw calls (`Draw (scene)` in `Shift+F2` Render stats) and `1,000,000` triangles. Device emulator checks aspect ratio and controls, not accurate memory usage. |
| `TextScaled` vs fixed `TextSize` + `AutomaticSize` | [TextLabel](https://create.roblox.com/docs/reference/engine/classes/TextLabel) | Official API ref (updated 2026-12-18) | High | `TextScaled` forces `TextWrapped = true`. Official docs warn against combining `TextScaled` and `AutomaticSize` on the same `GuiObject` (competing layout loops); for dynamic/damage text, use fixed `TextSize` + `AutomaticSize` as specified in GDD 06. |
| Landscape orientation lock | [Mobile input](https://create.roblox.com/docs/input/mobile) | Official guide (updated 2026-12-18) | High | `StarterGui.ScreenOrientation` supports `Enum.ScreenOrientation.LandscapeSensor` (default Roblox setting: landscape only, rotates upright with device). |
| `44 × 44 px` touch targets & `44 px` top bar | [Experience Controls Beta](https://devforum.roblox.com/t/studio-beta-for-experience-controls-available-now/2567355?page=29) | DevForum community/beta thread (2023–2024) | Medium | Roblox's updated top bar controls use a `44 px` height standard; `44 × 44 px` minimum touch target and `8 px` spacing align with mobile HIG/WCAG practice. Exact `44 × 44 px` / `8 px` figures were not found in `create.roblox.com/docs` (**UNVERIFIED** in official docs). |

---

## Gaps

- **Internal IAS `PlayerScripts` action names:** `MoveAction.X` in `09-tech-architecture.md` could not be verified from public docs alone; inspect `StarterPlayerScripts` in Studio with `Workspace.PlayerScriptsUseInputActionSystem = Enum.RolloutState.Enabled`.
- **Official Roblox doc numbers for touch target size (`44 × 44 px`) and spacing (`8 px`):** Confirmed in mobile HIG/WCAG and DevForum top-bar discussions, not in `create.roblox.com/docs/input/mobile` or `ui-ux-design`.
- **Exact `PreferredTextSize` scale factors (`1, 1.15, 1.3, 1.5`):** `Enum.PreferredTextSize` documents `Medium/Large/Larger/Largest` (`1–4`) without publishing engine float multipliers.
