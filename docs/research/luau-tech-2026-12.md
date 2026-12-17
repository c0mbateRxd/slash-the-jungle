# Roblox research, late 2026

## 1. Side-scrolling 2.5D camera and one-axis movement

Camera lock: set `Camera.CameraType = Enum.CameraType.Scriptable`, then bind with `RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, fn)` and write `camera.CFrame = CFrame.lookAt(...)` plus `camera.Focus` each frame. The docs say Scriptable stops the default camera scripts and that `Camera.Focus` needs manual updates ([Customize the camera](https://create.roblox.com/docs/workspace/camera)). The official tutorial [Control the user's camera](https://create.roblox.com/docs/tutorials/use-case-tutorials/input-and-camera/control-the-users-camera) keeps the default camera type and binds at `Enum.RenderPriority.Camera.Value + 1` with `CAMERA_DEPTH = 24`. Scriptable plus that binding is the safer read of the docs.

One axis: `PlaneConstraint` exists and is documented as the official way to remove the third dimension ([Use 2D physics](https://create.roblox.com/docs/physics/2d-physics), [PlaneConstraint](https://create.roblox.com/docs/reference/engine/classes/PlaneConstraint)). For a side view, a `PlaneNormal` attachment with Orientation `0, -90, 0`; objects also get an `AlignOrientation` with `AlignType = PrimaryAxisParallel`, `PrimaryAxis = 0, 0, 1` and `RigidityEnabled = true`. Avatars only need the `PlaneConstraint`, added in a server script on `CharacterAdded`, because the Humanoid controller keeps them upright. That page has the snippet. No full official 2D platformer sample was found (unverified).

Movement with the mobile thumbstick: bind your own actions with `ContextActionService:BindAction` and drive the humanoid from `RunService:BindToRenderStep(..., Enum.RenderPriority.Input.Value, ...)` using `humanoid:Move(Vector3.new(x, 0, 0), false)`, setting `humanoid.Jump = true` on jump. The community-standard variant reads the thumbstick through the ControlModule so A/D and the on-screen stick share one path ([forum thread](https://devforum.roblox.com/t/how-to-prevent-a-player-from-moving-on-the-z-axis-on-mobile/1064059)). `ContextActionService:UnbindAction("moveForwardAction")` / `"backwardMovement"` is the keyboard-only shortcut; the exact action names differ between posts and are unverified.

2025-2026 input changes: the Input Action System (IAS) went to full release on June 11, 2026 ([announcement](https://devforum.roblox.com/t/full-release-input-action-system-ias-newly-converted-player-scripts/4678416), [docs](https://create.roblox.com/docs/input/input-action-system)). New instances: `InputAction`, `InputBinding`, `InputContext` (with `Enabled`, `Priority`, `Sink`). Default player scripts are opt-in today via `Workspace.PlayerScriptsUseInputActionSystem`, default flips early 2027, property removed mid-2027. The new `PlayerModule` lives at `game.StarterPlayer.PlayerModule`, returns nothing, and `PlayerModule:GetControls()` / `GetMoveVector()` are gone: use `InputAction:GetState()` on `MoveAction` inside `PlayerModule.InputContexts`, or `require(game.StarterPlayer.PlayerModule.ControlModule)` whose `moveVector` is now a `Vector2` ([migration guide](https://devforum.roblox.com/t/new-playermodule-migration-guide-for-playerscripts-useinputactionsystem/4681909)). Code that pins the old `GetMoveVector()` will break when Phase 2 lands.

## 2. Object pooling and damage text

- Reparent vs CFrame: moving a pooled part far away with `CFrame` beats `Instance.new`/`Destroy` and beats reparenting, which triggers extra physics steps (boatbomber on [PartCache](https://devforum.roblox.com/t/partcache-for-all-your-quick-part-creation-needs/246641), 2019).
- `WorldRoot:BulkMoveTo(partList, cframeList, Enum.BulkMoveMode.FireCFrameChanged)` moves many parts from C++; community tests put the crossover around 30-50 parts ([thread](https://devforum.roblox.com/t/bulkmoveto-vs-normal-cframe-ing/1278502)). [Pyseph/ObjectCache](https://github.com/Pyseph/ObjectCache) is a maintained pool built on it.
- Parallel Luau cannot touch Instances, so pooling stays on the main thread; only math moves to parallel (unverified from docs).
- `StreamingEnabled`: pooled parts under a server-created container can stream out; instances created by client scripts are exempt unless parented under a server instance, and a `BillboardGui` whose adornee streams out simply stops rendering ([streaming docs](https://create.roblox.com/docs/workspace/streaming/techniques)). Keep pools near the player or in a persistent model.
- No hard part cap. Staff budgets: under 1.3 GB client memory, 500 draw calls, 500k triangles in scene; roughly 1 KB of client memory per part ([Real world building and scripting optimization](https://devforum.roblox.com/t/real-world-building-and-scripting-optimization-for-roblox/3127146)). Community guidance puts ~75k parts as mobile-manageable. Each `BillboardGui` costs about one draw call ([2025 thread](https://devforum.roblox.com/t/how-to-render-hundreds-of-billboards-without-lag/4025769)), so pool a small fixed set of damage labels and set `MaxDistance`.

## 3. ProfileStore

Version 1.0.3 upstream (`wally.toml` in [MadStudioRoblox/ProfileStore](https://github.com/MadStudioRoblox/ProfileStore), single `ProfileStore.luau` ModuleScript). Install: `profilestore = "lm-loleris/profilestore@1.0.3"` on [Wally](https://wally.run/package/lm-loleris/profilestore); `pesde add tazmondo/profilestore` (mirror at 1.0.5, sync unverified); or raw ModuleScript copy.

Session API: `PlayerStore:StartSessionAsync(key, {Cancel = fn, Steal = bool})` returns a `Profile` or `nil`; `Profile:EndSession()`, `Profile:IsActive()`, `Profile.OnSessionEnd`, `Profile.OnLastSave(reason)`, `Profile.LastSavedData`, `Profile:Save()`, `Reconcile()`, `AddUserId()`. Never load normally with `Steal = true`.

`MarketplaceService.ProcessReceipt`: two documented patterns ([Developer Products](https://madstudioroblox.github.io/ProfileStore/devproducts/)). The official one runs the product handler, calls `profile:Save()`, returns `Enum.ProductPurchaseDecision.PurchaseGranted`, and returns `NotProcessedYet` if the profile is inactive or the handler errors. The stronger one keeps a `PurchaseId` cache in `Profile.Data`, grants, then yields until that ID appears in `Profile.LastSavedData.PurchaseIdCache` before returning `PurchaseGranted`, so a crash cannot eat a purchase.

Roblox-side changes: experience-level DataStore limits went live April 9, 2026 (base 250 + CCU, 100 MB + 1 MB per lifetime player); on July 29, 2026 the base rose to 300 across functions, Open Cloud and in-game budgets merged, and storage went to 500 MB + 1 MB x lifetime users ([announcement](https://devforum.roblox.com/t/unifying-data-stores-open-cloud-and-game-apis-and-increasing-storage-limits/4739240), [limits docs](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)). Overages bill as Robux deductions or Extended Services. No 2025-2026 change to `ProcessReceipt` semantics was found (unverified).

## 4. Roblox Studio MCP server

Yes, built in ([docs](https://create.roblox.com/docs/studio/mcp), [announcement March 5, 2026](https://devforum.roblox.com/t/assistant-updates-studio-built-in-mcp-server-and-playtest-automation/4474643)). Enable: Assistant -> ... -> Manage MCP Servers -> "Enable Studio as MCP server". It runs over stdio. Quick connect covers Claude Code, Claude Desktop, VS Code, Cursor, Gemini CLI, Codex CLI, Antigravity; otherwise Windows config is `"command": "cmd.exe", "args": ["/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"]`.

Tools: `script_read`, `multi_edit`, `script_search`, `script_grep`, `execute_luau` (needs `datamodel_type`), `get_studio_state`, `start_stop_play`, `get_console_output`, `screen_capture`, `search_game_tree`, `inspect_instance`, `subagent`, `character_navigation`, `user_keyboard_input`, `user_mouse_input`, `http_get`, `skill`, `search_asset`, `insert_asset`, `upload_image`, `generate_mesh`, `generate_material`, `generate_procedural_model`, `generate_animation`, `generate_avatar`, `list_place`, `open_place`, `save_place`, `close_place`, `list_roblox_studios`. Every call takes a `studio_id` from `list_roblox_studios`. For Claude Code there is also the official [roblox-studio-agent-plugin](https://github.com/Roblox/roblox-studio-agent-plugin): run `/plugin`, search "Roblox Studio".

## 5. Rokit

Windows install ([rojo-rbx/rokit](https://github.com/rojo-rbx/rokit)):

```powershell
Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression
```

or download `rokit.exe` and run `rokit.exe self-install` from a shell; restart the terminal so `rokit` lands in PATH.

```powershell
rokit init
rokit add rojo
rokit add JohnnyMorganz/StyLua
rokit add Kampfkarren/selene
```

`rokit.toml` looks like:

```toml
[tools]
rojo = "rojo-rbx/rojo@7.8.0"
stylua = "JohnnyMorganz/StyLua@2.7.0"
selene = "Kampfkarren/selene@0.33.0"
```

Versions read from GitHub releases on 2026-12-18: rokit 1.2.0 (2025-09-30), rojo 7.8.0, StyLua 2.7.0, selene 0.33.0. `rokit add rojo` and `selene` are recognized shortcuts; StyLua needs the full repo path.
