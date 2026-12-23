# Studio ops runbook (do these, don't rediscover them)

Studio and Rojo housekeeping that cost time once. Follow the steps as written.

## Setup facts
- Studio: `%LOCALAPPDATA%\Roblox\Versions\<ver>\RobloxStudioBeta.exe`. Rojo plugin: `%LOCALAPPDATA%\Roblox\Plugins\Rojo.rbxm`. `rojo plugin install` fails before Studio writes its registry keys: copy `Rojo.rbxm` from the matching GitHub release instead (`gh release download vX -R rojo-rbx/rojo -p Rojo.rbxm`).
- Claude Code's Studio MCP: `claude mcp add -s local Roblox_Studio -- cmd.exe /c '%LOCALAPPDATA%\Roblox\mcp.bat'` (already added). The tools load only after Claude Code restarts. agy can use the same command.
- `studio_id` changes after every close or open: call `list_roblox_studios` again.

## Live sync (never reopen the place to load code)
1. Start `rojo serve` in the background (port 34872). It dies when Claude Code exits, so restart it at the start of each session.
2. Connect the plugin without the user:
   - `execute_luau` (Edit): `game:GetService("PluginGuiService")["Rojo <version>"].Enabled = true`.
   - `list_plugin_guis` gives the id `edit_user_Rojo.rbxm_Rojo <version>`.
   - Read the `Connect` ImageButton's AbsolutePosition and AbsoluteSize, then `user_mouse_input` click its centre with that `plugin_gui_id`. Last time the click was at (33, 182).
   - On a place Rojo hasn't synced before, it shows a "Sync changes" preview: find the visible GuiButton whose TextLabel says "Accept" and click its centre (last time (51, 247)).
   - Confirm with `capture_plugin_gui`: it shows "Rootbound · localhost" and a Disconnect button.
3. If `rojo serve` ever reads a file mid-merge (conflict markers in a .json), it logs "malformed JSON" and stops syncing that folder: new modules never reach Studio and the server hangs on `WaitForChild`. Fix the file, then `touch` every file in the folder; Rojo re-snapshots it (2026-12-23).
4. If you change `default.project.json`, `rojo serve` picks it up. If it doesn't, run `rojo build -o build.rbxlx` and reopen once.

## Save prompt
- Closing an edited place shows "Save changes?" and `close_place` hangs for 60 s. Call `save_place` first, then `close_place`.
- `save_place` writes Studio's copy over `build.rbxlx`: run `rojo build -o build.rbxlx` again before you reopen it.
- With live sync you never need to close the place, so avoid closing it.

## Testing in a playtest
- Run code through MCP to get its own copy of each ModuleScript. To read live state, connect to RemoteEvents (`OnServerEvent` / `OnClientEvent`) or read instances, not module tables.
- Drive the player with real keys (`user_keyboard_input`: keyDown, then wait, then keyUp; one wait step can be at most 10000 ms). `Humanoid:Move` and `Humanoid.Jump` from a script are overwritten by the game's input each frame.
- Spore runs out about 25 s after entering the lane at level 0. The player is then sent to the hub at x = −5 m, so keep test walks under 20 s.
- Level-0 pace is about 0.5 column/s by design, because vine HP grows 9.1% per metre. Slow cutting is not a bug.
- Recall works only below 30% Spore, by design.
- "ProfileStore: Roblox API services unavailable" is expected until the place is published and Studio API access is on.
- `PlayerScriptsUseInputActionSystem` can't be read from MCP scripts (missing capability): set it in `default.project.json` and trust it.

## Phone testing (Device Simulator)
- `execute_luau` (Edit): `StudioDeviceSimulatorService:GetDeviceListAsync()`/`GetDeviceInfoAsync(id).Name` → `SetDeviceAsync(id)`, wait 0.2 s, `SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft)`; then play and `screen_capture` (Client). Low-end target: **Samsung Galaxy A06** (viewport 705×338). Turn off after: `StopSimulationAsync()`. Full guide: Roblox skill `rbx-device-simulator-lua`.
- The simulator checks layout, touch controls and framing only; it does not reproduce phone CPU/GPU, so frame time still needs a real phone (or the MicroProfiler on one).
- Publishing can't be done through MCP (no publish tool; Studio menus are unreadable from scripts): the user publishes (File → Publish to Roblox, Private) and turns on Game Settings → Security → Studio API access.

## Published place
- "Slash the Jungle (dev)": placeId 137457406243108, universeId 10790876453, private (public API returns [TITLE UNAVAILABLE]). Studio opens it as a cloud place: `studio_id` changes; reconnect Rojo per the steps above.
- DataStores in Studio need Game Settings → Security → Enable Studio Access to API Services (user toggle; not an Open Cloud permission). Until then the console shows `StudioAccessToApisNotAllowed`.

## Clicking game UI in a playtest
- Screenshot pixels are not GUI coordinates (the capture is scaled). Click with `instance_path` (e.g. `LocalPlayer.PlayerGui.Hud.UpgradesToggle`), never x/y read off a screenshot.
- Clicks on game UI DO work: `moveTo` instance_path, wait 200 ms, `mouseButtonClick`. Best inside the Device Simulator (A06), which also emulates touch. The 2026-12-20 miss was x/y from a scaled screenshot. Remote args are positional (BuyUpgrade `card, mode`).

## Reading live game state through MCP (2026-12-23)
`execute_luau` runs in the plugin VM: `require(module)` there returns a SEPARATE module instance with empty tables. `PlayerData.get`, `Lane.getServerX` etc. read nothing real, and calling `PlayerData.start` from there opens a second ProfileStore session that can steal the real one. Read live state only through shared objects: Instances, Attributes, remote events (`OnServerEvent` probes work), `workspace`, `LogService`. Never call game module functions that write data from MCP.
